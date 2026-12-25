part of 'catalog.dart';

String? _text(Object? value) {
  if (value is! String && value is! num) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

String? _number(Object? raw) {
  final id = int.tryParse(raw.toString());
  return id == null || id < 0 ? null : id.toString();
}

String _extension(Map<String, dynamic> item) {
  final ext = _text(item['container_extension']) ?? '';
  return RegExp(r'^[a-zA-Z0-9]{1,8}$').hasMatch(ext) ? ext : 'mp4';
}

XtreamClient _client(Database db, int id) {
  final row = db.select('SELECT * FROM profiles WHERE playlist=?', [id]).firstOrNull;
  if (row == null) throw const PlaylistException('Profil introuvable.');
  return XtreamClient(
    row['server'] as String,
    row['username'] as String,
    row['password'] as String,
  );
}

extension XtreamCatalog on Catalog {
  Future<ImportResult> connect({
    required String server,
    required String username,
    required String password,
    String name = '',
  }) => _run((db) {
    if (_key == null) throw const PlaylistException('Le stockage sécurisé est requis.');
    final client = XtreamClient(server, username.trim(), password);
    return _sync(db, client, name.trim().isEmpty ? client.server.host : name.trim());
  });

  Future<ImportResult> refreshProfile(Playlist profile) =>
      _run((db) => _sync(db, _client(db, profile.id), profile.name));

  Future<String> streamUrl(Channel item) async {
    if (!item.url.startsWith('xtream:')) return item.url;
    return _run((db) {
      final client = _client(db, item.playlistId);
      try {
        return client.streamUrl(item.url);
      } finally {
        client.close();
      }
    });
  }

  /// Series details are fetched when opened. Existing episodes remain
  /// accessible when the server cannot be reached.
  Future<({List<Channel> items, bool cached})> episodes(Channel show) => _run((db) async {
    if (!show.isShow) throw const PlaylistException('Série introuvable.');
    final client = _client(db, show.playlistId);
    final showId = show.url.split(':').last;
    List<Channel> read() {
      final rows = db.select(
        '''SELECT c.*, $_favorite, p.name AS list_name
        FROM channels c JOIN playlists p ON c.playlist=p.id WHERE playlist=?
        AND c.url LIKE 'xtream:series:%' AND json_extract(tags,'\$.show')=?
        ORDER BY CAST(json_extract(tags,'\$.season') AS INTEGER),
          CAST(json_extract(tags,'\$.episode') AS INTEGER)''',
        [show.playlistId, showId],
      );
      return [for (final row in rows) Catalog._channel(row)];
    }

    try {
      final result = await client.series(showId);
      _saveEpisodes(db, show, showId, result);
      return (items: read(), cached: false);
    } on PlaylistException {
      final items = read();
      if (items.isEmpty) rethrow;
      return (items: items, cached: true);
    } finally {
      client.close();
    }
  });
}

Future<ImportResult> _sync(Database db, XtreamClient client, String name) async {
  try {
    final liveExt = await client.authenticate();
    final ids = <String>{};
    var count = 0;
    var skipped = 0;
    db.execute('''CREATE TEMP TABLE incoming(
      url TEXT PRIMARY KEY, title TEXT, section TEXT, kind TEXT, logo TEXT, tags TEXT, search TEXT
    )''');
    final insert = db.prepare('INSERT OR IGNORE INTO incoming VALUES(?,?,?,?,?,?,?)');
    try {
      for (final (category, key, action) in const [
        (Category.live, 'live', 'get_live_streams'),
        (Category.film, 'vod', 'get_vod_streams'),
        (Category.series, 'series', 'get_series'),
      ]) {
        final groups = <String, String>{};
        for (final group in await client.list('get_${key}_categories')) {
          if (group is! Map) continue;
          final id = _text(group['category_id']);
          final label = _text(group['category_name']);
          if (id != null && label != null) groups[id] = label;
        }
        final entries = await client.list(action);
        var accepted = 0;
        for (final item in entries.whereType<Map<String, dynamic>>()) {
          final id = _number(
            category == Category.series ? item['series_id'] : item['stream_id'],
          );
          final title = _text(item['name']);
          if (id == null || title == null) continue;
          final section = groups[_text(item['category_id'])] ?? 'Sans catégorie';
          final url = switch (category) {
            Category.live => 'xtream:live:$id.$liveExt',
            Category.film => 'xtream:movie:$id.${_extension(item)}',
            Category.series => 'xtream:show:$id',
          };
          final epg = category == Category.live ? _text(item['epg_channel_id']) : null;
          if (epg != null) ids.add(epg);
          final logo = client.logo(_text(item['stream_icon']) ?? item['cover']);
          final tags = <String, String>{
            'tvg-id': ?epg,
            for (final field in [
              'year',
              'genre',
              'rating',
              'plot',
              'cast',
              'director',
              'releaseDate',
            ])
              field: ?_text(item[field]),
          };
          final search = [title, section, ...tags.values].join(' ').toLowerCase();
          insert.execute([url, title, section, category.name, logo, jsonEncode(tags), search]);
          accepted += db.updatedRows;
        }
        if (entries.isNotEmpty && accepted == 0) {
          throw const PlaylistException('Catalogue Xtream illisible.');
        }
        count += accepted;
        skipped += entries.length - accepted;
      }
    } finally {
      insert.close();
    }
    if (count == 0) throw const PlaylistException('Aucun contenu disponible pour ce profil.');
    var guide = false;
    if (ids.isNotEmpty) {
      try {
        guide = await stageGuide(db, client.guide(), ids);
      } catch (_) {
        // Keep the previous schedule on an unavailable or malformed guide.
      }
    }
    // No network access while holding the write lock.
    db.execute('BEGIN IMMEDIATE');
    try {
      final server = client.server.toString();
      final existing = db.select(
        'SELECT playlist FROM profiles WHERE server=? AND username=?',
        [server, client.username],
      ).firstOrNull;
      final int id;
      if (existing == null) {
        db.execute(
          "INSERT INTO playlists(name,identity,size) VALUES(?, 'xtream:' || hex(randomblob(16)), ?)",
          [name, count],
        );
        id = db.lastInsertRowId;
        db.execute('INSERT INTO profiles VALUES(?,?,?,?)', [
          id,
          server,
          client.username,
          client.password,
        ]);
      } else {
        id = existing['playlist'] as int;
        db.execute('UPDATE playlists SET name=?,size=? WHERE id=?', [name, count, id]);
        db.execute('UPDATE profiles SET password=? WHERE playlist=?', [client.password, id]);
      }
      db.execute(
        '''DELETE FROM channels WHERE playlist=? AND
        (CASE WHEN url LIKE 'xtream:series:%' THEN 'xtream:show:' || json_extract(tags,'\$.show')
        ELSE url END) NOT IN (SELECT url FROM incoming)''',
        [id],
      );
      db.execute(
        '''INSERT INTO channels(playlist,url,title,section,kind,logo,tags,search)
        SELECT ?,url,title,section,kind,logo,tags,search FROM incoming WHERE true ORDER BY rowid
        ON CONFLICT(playlist,url) DO UPDATE SET title=excluded.title,section=excluded.section,
          logo=excluded.logo,tags=excluded.tags,search=excluded.search''',
        [id],
      );
      if (guide) saveGuide(db, id);
      db.execute('COMMIT');
      return ImportResult(count, skipped, guideUnavailable: !guide);
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  } on PlaylistException {
    rethrow;
  } on SqliteException {
    rethrow;
  } catch (_) {
    throw const PlaylistException('Impossible de synchroniser ce profil Xtream Codes.');
  } finally {
    client.close();
  }
}

void _saveEpisodes(Database db, Channel show, String showId, Map<String, dynamic> result) {
  final raw = result['episodes'];
  final seasons = <String, String>{};
  if (result['seasons'] case final List<dynamic> data) {
    for (final item in data.whereType<Map<String, dynamic>>()) {
      final number = _number(item['season_number']);
      final name = _text(item['name']);
      if (number != null && name != null) seasons[number] = name;
    }
  }
  final groups = raw is Map ? raw.entries : (raw as List).asMap().entries;
  db.execute('BEGIN IMMEDIATE');
  try {
    db.execute('CREATE TEMP TABLE received(url TEXT PRIMARY KEY)');
    final put = db.prepare(
      '''INSERT INTO channels(playlist,url,title,section,kind,logo,tags,search)
      VALUES(?,?,?,?,'series',?,?,?) ON CONFLICT(playlist,url) DO UPDATE SET
      title=excluded.title,section=excluded.section,tags=excluded.tags,search=excluded.search,logo=excluded.logo''',
    );
    var count = 0;
    try {
      for (final group in groups) {
        final entries = group.value is List ? group.value as List : [group.value];
        for (final item in entries.whereType<Map<String, dynamic>>()) {
          final id = _number(item['id']);
          if (id == null) continue;
          final season = _number(item['season']) ?? _number(group.key) ?? '1';
          final number = _number(item['episode_num']) ?? '${count + 1}';
          final url = 'xtream:series:$id.${_extension(item)}';
          final name = _text(item['title']) ?? 'Épisode $number';
          final title = '${show.title} · S${season}E$number · $name';
          final info = item['info'];
          final tags = <String, String>{
            'show': showId,
            'season': season,
            'seasonName': seasons[season] ?? 'Saison $season',
            'episode': number,
            'episodeName': name,
            if (info is Map) 'plot': ?_text(info['plot']),
          };
          db.execute('INSERT OR IGNORE INTO received VALUES(?)', [url]);
          put.execute([
            show.playlistId,
            url,
            title,
            show.group,
            (info is Map ? publicArtwork(_text(info['movie_image'])) : null) ?? show.logo,
            jsonEncode(tags),
            '$title ${show.group}'.toLowerCase(),
          ]);
          count++;
        }
      }
    } finally {
      put.close();
    }
    if (count == 0) throw const PlaylistException('Aucun épisode disponible pour cette série.');
    db.execute(
      '''DELETE FROM channels WHERE playlist=? AND url LIKE 'xtream:series:%'
      AND json_extract(tags,'\$.show')=? AND url NOT IN (SELECT url FROM received)''',
      [show.playlistId, showId],
    );
    db.execute('COMMIT');
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
}
