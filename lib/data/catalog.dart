import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:io';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../domain/channel.dart';
import 'importer.dart';
import 'm3u.dart';
import 'search.dart';
import 'xtream_client.dart';
import 'xmltv.dart';

part 'xtream.dart';
part 'playback.dart';

const pageSize = 60;

/// Only immutable data crosses the isolate boundary.
class Catalog {
  const Catalog(this.path, {this._key, this.viewer = 1});
  final int viewer;
  Catalog forViewer(int id) => Catalog(path, key: _key, viewer: id);
  String get _favorite =>
      'EXISTS(SELECT 1 FROM viewer_favorites f WHERE f.viewer=$viewer AND f.channel=c.id) AS is_favorite';
  final String? _key;

  static bool mayCreateKey(String path) {
    final file = File(path);
    return !file.existsSync() || file.lengthSync() == 0 || _isPlaintext(path);
  }

  static bool _isPlaintext(String path) {
    final file = File(path);
    if (!file.existsSync() || file.lengthSync() < 16) return false;
    final reader = file.openSync();
    try {
      return String.fromCharCodes(reader.readSync(16)) == 'SQLite format 3\x00';
    } finally {
      reader.closeSync();
    }
  }

  final String path;

  Future<T> _run<T>(FutureOr<T> Function(Database) task, {bool migrate = false}) => Isolate.run(
    () async {
      final key = _key;
      final plain = key != null && migrate && _isPlaintext(path);
      final db = sqlite3.open(path);
      try {
        db.execute('PRAGMA busy_timeout=5000; PRAGMA temp_store=MEMORY;');
        if (key != null) {
          if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(key) || db.select('PRAGMA cipher').isEmpty) {
            throw const PlaylistException('Chiffrement indisponible.');
          }
          db.execute("PRAGMA cipher='chacha20'");
          if (plain) {
            // A legacy WAL must be checkpointed before an in-place rekey.
            if (db.select('PRAGMA journal_mode=DELETE').single.values.first != 'delete') {
              throw const PlaylistException('Catalogue occupé.');
            }
            db.execute("PRAGMA rekey='raw:$key'");
          } else {
            db.execute("PRAGMA key='raw:$key'");
          }
        }
        db.execute('PRAGMA foreign_keys=ON; PRAGMA secure_delete=ON;');
        return await task(db);
      } on SqliteException {
        throw const PlaylistException('Impossible d’accéder au catalogue local.');
      } finally {
        db.close();
      }
    },
  );

  Future<void> initialize() => _run((db) {
    db.execute('''
      PRAGMA journal_mode=WAL;
      CREATE TABLE IF NOT EXISTS preferences(key TEXT PRIMARY KEY, value TEXT NOT NULL);
      CREATE TABLE IF NOT EXISTS playlists(
        id INTEGER PRIMARY KEY, name TEXT NOT NULL, source TEXT,
        identity TEXT NOT NULL UNIQUE, size INTEGER NOT NULL
      );
      CREATE TABLE IF NOT EXISTS profiles(
        playlist INTEGER PRIMARY KEY REFERENCES playlists(id) ON DELETE CASCADE,
        server TEXT NOT NULL, username TEXT NOT NULL, password TEXT NOT NULL,
        UNIQUE(server,username)
      );
      CREATE TABLE IF NOT EXISTS guide(
        playlist INTEGER REFERENCES playlists(id) ON DELETE CASCADE,
        epg TEXT, start INTEGER, stop INTEGER, title TEXT, description TEXT,
        PRIMARY KEY(playlist,epg,start)
      ) WITHOUT ROWID;
      CREATE TABLE IF NOT EXISTS channels(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        playlist INTEGER NOT NULL REFERENCES playlists(id) ON DELETE CASCADE,
        title TEXT NOT NULL, url TEXT NOT NULL, section TEXT NOT NULL,
        kind TEXT NOT NULL, logo TEXT, tags TEXT NOT NULL, search TEXT NOT NULL,
        favorite INTEGER NOT NULL DEFAULT 0, UNIQUE(playlist,url)
      );
      CREATE TABLE IF NOT EXISTS playback(
        channel INTEGER PRIMARY KEY REFERENCES channels(id) ON DELETE CASCADE,
        elapsed INTEGER NOT NULL,total INTEGER NOT NULL,updated INTEGER NOT NULL
      );
      CREATE INDEX IF NOT EXISTS by_watched ON playback(updated DESC);
      CREATE INDEX IF NOT EXISTS by_list_kind ON channels(playlist,kind,id);
      CREATE INDEX IF NOT EXISTS by_section ON channels(section,id);
      CREATE INDEX IF NOT EXISTS by_kind ON channels(kind,id);
      CREATE INDEX IF NOT EXISTS by_list ON channels(playlist,id);
      CREATE INDEX IF NOT EXISTS saved ON channels(id) WHERE favorite=1;
    ''');
    // Serialize the one-time transfer, including when two windows start together.
    db.execute('''
      BEGIN IMMEDIATE;
      CREATE TABLE IF NOT EXISTS viewers(id INTEGER PRIMARY KEY, name TEXT NOT NULL);
      INSERT OR IGNORE INTO viewers VALUES(1,'');
      CREATE TABLE IF NOT EXISTS viewer_favorites(
        viewer INTEGER REFERENCES viewers(id) ON DELETE CASCADE,
        channel INTEGER REFERENCES channels(id) ON DELETE CASCADE,
        PRIMARY KEY(viewer,channel)
      ) WITHOUT ROWID;
      CREATE TABLE IF NOT EXISTS viewer_playback(
        viewer INTEGER REFERENCES viewers(id) ON DELETE CASCADE,
        channel INTEGER REFERENCES channels(id) ON DELETE CASCADE,
        elapsed INTEGER NOT NULL,total INTEGER NOT NULL,updated INTEGER NOT NULL,
        PRIMARY KEY(viewer,channel)
      ) WITHOUT ROWID;
      CREATE INDEX IF NOT EXISTS viewer_recent ON viewer_playback(viewer,updated DESC);
    ''');
    if (db.select("SELECT 1 FROM preferences WHERE key='viewer_migration'").isEmpty) {
      db.execute('''
        INSERT INTO viewer_favorites SELECT 1,id FROM channels WHERE favorite=1;
        INSERT INTO viewer_playback SELECT 1,channel,elapsed,total,updated FROM playback;
        UPDATE channels SET favorite=0 WHERE favorite=1;
        DELETE FROM playback;
        INSERT INTO preferences VALUES('viewer_migration','1');
      ''');
    }
    db.execute('COMMIT');
    installSearch(db);
  }, migrate: true);

  Future<Map<String, String>> preferences() => _run(
    (db) => {
      for (final r in db.select('SELECT key,value FROM preferences'))
        r['key'] as String: r['value'] as String,
    },
  );
  Future<void> preference(String key, String value) =>
      _run((db) => db.execute('INSERT OR REPLACE INTO preferences VALUES(?,?)', [key, value]));
  Future<Map<int, String>> viewers() => _run(
    (db) => {
      for (final r in db.select('SELECT id,name FROM viewers ORDER BY id'))
        r['id'] as int: r['name'] as String,
    },
  );
  Future<int> addViewer(String name) => _run((db) {
    if (name.trim().isEmpty || name.trim().runes.length > 80) throw ArgumentError();
    db.execute('INSERT INTO viewers(name) VALUES(?)', [name.trim()]);
    return db.lastInsertRowId;
  });

  Future<String?> appearance() => _run(
    (db) =>
        db.select("SELECT value FROM preferences WHERE key='theme'").firstOrNull?['value']
            as String?,
  );

  Future<void> saveAppearance(String theme) =>
      _run((db) => db.execute("INSERT OR REPLACE INTO preferences VALUES('theme',?)", [theme]));

  Future<ImportResult> refreshUrl(int id) => _run((db) {
    final list = db.select(
      'SELECT name,source FROM playlists WHERE id=? AND source IS NOT NULL',
      [id],
    ).firstOrNull;
    if (list == null) throw const PlaylistException('Playlist distante introuvable.');
    return importPlaylist(db, list['name'] as String, address: list['source'] as String);
  });

  Future<List<Playlist>> playlists() => _run(
    (db) => [
      for (final row in db.select(
        'SELECT id,name,size,source,substr(identity,1,7) AS identity FROM playlists ORDER BY id DESC',
      ))
        Playlist(
          row['id'] as int,
          row['name'] as String,
          row['source'] == null ? null : Uri.tryParse(row['source'] as String)?.host,
          row['size'] as int,
          xtream: (row['identity'] as String).startsWith('xtream:'),
        ),
    ],
  );

  Future<void> remove(int id) =>
      _run((db) => db.execute('DELETE FROM playlists WHERE id=?', [id]));

  Future<void> setFavorite(int id, bool value) => _run(
    (db) => db.execute(
      value
          ? 'INSERT OR IGNORE INTO viewer_favorites SELECT ?,id FROM channels WHERE id=?'
          : 'DELETE FROM viewer_favorites WHERE viewer=? AND channel=?',
      [viewer, id],
    ),
  );

  Future<List<String>> groups(ChannelFilter filter) => _run((db) {
    final conditions = _where(filter, viewer, groups: true);
    return db
        .select(
          'SELECT DISTINCT section FROM channels c WHERE ${conditions.sql} ORDER BY section COLLATE NOCASE',
          conditions.args,
        )
        .map((row) => row['section'] as String)
        .toList();
  });

  Future<List<Channel>> page(ChannelFilter filter, {int after = 0}) => _run((db) {
    final indexed = useSearchIndex(db, filter.query);
    final conditions = _where(filter, viewer, indexed: indexed);
    final source = indexed
        ? 'channel_search JOIN channels c ON channel_search.rowid=c.id'
        : 'channels c';
    final cursor = indexed ? 'channel_search.rowid' : 'c.id';
    final rows = db.select(
      '''
      SELECT c.*,$_favorite,p.name AS list_name FROM $source JOIN playlists p ON c.playlist=p.id
      WHERE $cursor>? AND ${conditions.sql} ORDER BY $cursor LIMIT ?
    ''',
      [after, ...conditions.args, pageSize],
    );
    return _withGuide(db, rows);
  });

  // Refresh only the visible rows, even after a long scroll through a large playlist.
  Future<List<Channel>> refreshGuide(List<int> ids) => _run((db) {
    final rows = db.select(
      '''SELECT c.*,$_favorite,p.name AS list_name FROM channels c
        JOIN playlists p ON c.playlist=p.id WHERE c.id IN (SELECT value FROM json_each(?))''',
      [jsonEncode(ids)],
    );
    return _withGuide(db, rows);
  });

  static List<Channel> _withGuide(Database db, ResultSet rows) {
    final now = DateTime.now();
    final requests = <int, (int, String)>{};
    final tags = <int, Map<String, String>>{};
    for (final row in rows) {
      final id = row['id'] as int;
      final data = (jsonDecode(row['tags'] as String) as Map<String, dynamic>)
          .cast<String, String>();
      tags[id] = data;
      final epg = data['tvg-id'];
      if (epg != null && epg.isNotEmpty && (row['url'] as String).startsWith('xtream:live:')) {
        requests[id] = (row['playlist'] as int, epg);
      }
    }
    final programmes = guideBatch(db, requests, now);
    return [
      for (final row in rows)
        _channel(row, tags: tags[row['id']], programmes: programmes[row['id']] ?? const []),
    ];
  }

  static Channel _channel(
    Row row, {
    Map<String, String>? tags,
    List<Programme> programmes = const [],
  }) {
    final playlist = row['playlist'] as int;
    final attributes =
        tags ??
        (jsonDecode(row['tags'] as String) as Map<String, dynamic>).cast<String, String>();
    return Channel(
      id: row['id'] as int,
      title: row['title'] as String,
      url: row['url'] as String,
      group: row['section'] as String,
      category: Category.values.byName(row['kind'] as String),
      logo: publicArtwork(row['logo'] as String?),
      playlist: row['list_name'] as String,
      playlistId: playlist,
      favorite: row['is_favorite'] == 1,
      attributes: attributes,
      programmes: programmes,
    );
  }

  Future<ImportResult> importUrl(String address, {String name = ''}) =>
      _run((db) => importPlaylist(db, name.trim(), address: address.trim()));

  Future<ImportResult> importFile(String name, {String? filePath, Uint8List? bytes}) =>
      _run((db) => importPlaylist(db, name, filePath: filePath, bytes: bytes));
}

({String sql, List<Object> args}) _where(
  ChannelFilter filter,
  int viewer, {
  bool groups = false,
  bool indexed = false,
}) {
  final terms = ['1=1'];
  final args = <Object>[];
  void add(String condition, Object? value) {
    if (value == null) return;
    terms.add(condition);
    args.add(value);
  }

  if (filter.favorites) {
    add('c.id IN (SELECT channel FROM viewer_favorites WHERE viewer=?)', viewer);
  }
  if (!filter.favorites && filter.query.isEmpty) terms.add("c.url NOT LIKE 'xtream:series:%'");
  add('c.kind=?', filter.category?.name);
  add('c.playlist=?', filter.playlist);
  if (!groups) {
    add('c.section=?', filter.group);
    if (indexed) {
      add('channel_search MATCH ?', searchPhrase(filter.query));
    } else if (filter.query.isNotEmpty) {
      add('instr(c.search,?)>0', filter.query.trim().toLowerCase());
    }
  }
  return (sql: terms.join(' AND '), args: args);
}
