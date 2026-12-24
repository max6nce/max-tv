import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../domain/channel.dart';
import 'm3u.dart';

const _timeout = Duration(seconds: 15);

Future<ImportResult> _remote(Uri url, String name, bool Function(Entry) insert) async {
  final client = HttpClient()..connectionTimeout = _timeout;
  final deadline = Timer(const Duration(minutes: 3), () => client.close(force: true));
  try {
    var base = url;
    late HttpClientResponse response;
    for (var redirects = 0; ; redirects++) {
      final request = await client.getUrl(base).timeout(_timeout);
      request.followRedirects = false;
      response = await request.close().timeout(_timeout);
      if (!const {301, 302, 303, 307, 308}.contains(response.statusCode)) break;
      final next = webAddress(
        response.headers.value(HttpHeaders.locationHeader) ?? '',
        base: base,
      );
      if (redirects >= 5 ||
          next == null ||
          next.userInfo.isNotEmpty ||
          (base.scheme == 'https' && next.scheme != 'https') ||
          (base.origin != next.origin &&
              (hasPrivateFields(url) || hasPrivateFields(base) || hasPrivateFields(next)))) {
        throw const PlaylistException(
          'Redirection refusée. Utilisez le lien final du fournisseur.',
        );
      }
      await response.drain<void>().timeout(_timeout);
      base = next;
    }
    if (response.statusCode != 200) {
      throw PlaylistException(
        'Erreur HTTP ${response.statusCode}. Vérifiez la source et les droits d’accès.',
      );
    }
    if (response.contentLength > maxPlaylistBytes) {
      throw const PlaylistException('La liste dépasse 64 Mio.');
    }
    final content = response.headers.contentType;
    if (content?.mimeType == 'text/html') {
      throw const PlaylistException(
        'Cette URL renvoie une page web. Utilisez le lien direct de la playlist.',
      );
    }
    return await parseM3u(
      response.timeout(_timeout),
      insert,
      name: name,
      base: base,
      original: url,
      latin: content?.charset?.toLowerCase() == 'iso-8859-1',
    );
  } on TimeoutException {
    throw const PlaylistException('Délai de connexion dépassé. Réessayez.');
  } on HandshakeException {
    throw const PlaylistException('Impossible de vérifier le certificat de la source.');
  } on IOException {
    throw const PlaylistException('Connexion interrompue. Vérifiez le réseau et l’adresse.');
  } finally {
    deadline.cancel();
    client.close(force: true);
  }
}

/// Parse into a temporary table before taking a write lock. Readers see either
/// the old playlist or the complete new one, even if a download fails mid-way.
Future<ImportResult> importPlaylist(
  Database db,
  String name, {
  String? address,
  String? filePath,
  Uint8List? bytes,
}) async {
  final url = address == null ? null : webAddress(address);
  if (address != null && url == null) {
    throw const PlaylistException('Entrez une URL HTTP ou HTTPS valide.');
  }
  if (name.isEmpty) name = url?.host ?? 'Playlist';
  db.execute('''CREATE TEMP TABLE incoming(
    url TEXT UNIQUE, title TEXT, section TEXT, kind TEXT, logo TEXT, tags TEXT, search TEXT
  )''');
  final statement = db.prepare('INSERT OR IGNORE INTO incoming VALUES(?,?,?,?,?,?,?)');
  bool insert(Entry e) {
    final search = [
      e.title,
      e.group,
      e.tags['tvg-id'],
      e.tags['tvg-name'],
      e.tags['tvg-country'],
      e.tags['tvg-language'],
    ].whereType<String>().join(' ').toLowerCase();
    statement.execute([
      e.url,
      e.title,
      e.group,
      e.category.name,
      e.logo,
      jsonEncode(e.tags),
      search,
    ]);
    return db.updatedRows == 1;
  }

  late final ImportResult result;
  try {
    if (url != null) {
      result = await _remote(url, name, insert);
    } else {
      Stream<List<int>> stream() =>
          bytes == null ? File(filePath!).openRead() : Stream.value(bytes);
      try {
        result = await parseM3u(stream(), insert, name: name);
      } on FormatException {
        db.execute('DELETE FROM incoming');
        result = await parseM3u(stream(), insert, name: name, latin: true);
      }
    }
  } on FormatException {
    throw const PlaylistException('Le format ou l’encodage de cette liste est invalide.');
  } on FileSystemException {
    throw const PlaylistException('Impossible de lire le fichier sélectionné.');
  } finally {
    statement.close();
  }
  db.execute('BEGIN IMMEDIATE');
  try {
    final identity = url?.toString() ?? 'local:$name';
    db.execute(
      '''INSERT INTO playlists(name,source,identity,size) VALUES(?,?,?,?)
      ON CONFLICT(identity) DO UPDATE SET name=excluded.name,size=excluded.size''',
      [name, url?.toString(), identity, result.count],
    );
    final id =
        db.select('SELECT id FROM playlists WHERE identity=?', [identity]).single['id'] as int;
    // Retain stable IDs, favourites and playback positions. Unchanged rows
    // require neither a catalogue write nor a full-text index update.
    db.execute(
      'DELETE FROM channels WHERE playlist=? AND url NOT IN (SELECT url FROM incoming)',
      [id],
    );
    db.execute(
      '''INSERT INTO channels(playlist,url,title,section,kind,logo,tags,search)
      SELECT ?,url,title,section,kind,logo,tags,search FROM incoming WHERE true ORDER BY rowid
      ON CONFLICT(playlist,url) DO UPDATE SET title=excluded.title,section=excluded.section,
        kind=excluded.kind,logo=excluded.logo,tags=excluded.tags,search=excluded.search
      WHERE (title,section,kind,logo,tags,search) IS NOT
        (excluded.title,excluded.section,excluded.kind,excluded.logo,excluded.tags,excluded.search)''',
      [id],
    );
    db.execute('COMMIT');
    return result;
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
}
