import 'dart:convert';

import '../domain/channel.dart';

const maxPlaylistBytes = 64 * 1024 * 1024;
const maxEntries = 250000;

Uri? webAddress(String value, {Uri? base}) {
  if (value.isEmpty || value.contains(_control)) return null;
  if (base != null && !value.contains('/') && !value.contains('.') && value.contains(' ')) {
    return null;
  }
  try {
    final uri = base?.resolve(value) ?? Uri.parse(value);
    if ((uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty &&
        !uri.host.contains('%') &&
        uri.port > 0 &&
        uri.port <= 65535) {
      return uri;
    }
  } on FormatException {
    return null;
  }
  return null;
}

const _privateFields = {
  'username',
  'user',
  'password',
  'pass',
  'pwd',
  'key',
  'api_key',
  'apikey',
  'token',
  'auth',
  'access_token',
  'signature',
  'sig',
  'authorization',
};

bool hasPrivateFields(Uri uri) =>
    uri.userInfo.isNotEmpty ||
    uri.queryParameters.keys.any((key) => _privateFields.contains(key.toLowerCase()));

/// A network image URL may be used in framework diagnostics and cache keys.
String? publicArtwork(String? value, {Uri? base}) {
  if (value == null) return null;
  final uri = webAddress(value, base: base);
  if (uri == null || hasPrivateFields(uri) || uri.hasFragment) return null;
  if (uri.pathSegments.any((s) => const {'live', 'movie', 'series'}.contains(s)) &&
      uri.pathSegments.length >= 4) {
    return null;
  }
  return uri.toString();
}

class Entry {
  const Entry(this.title, this.url, this.group, this.category, this.logo, this.tags);
  final String title;
  final String url;
  final String group;
  final Category category;
  final String? logo;
  final Map<String, String> tags;
}

final _control = RegExp(r'[\x00-\x1f\\]');
final _duration = RegExp(r'^[+-]?\d+(?:\.\d+)?');
final _videoFile = RegExp(r'\.(?:mp4|mkv|avi|mov|webm|m4v)$', caseSensitive: false);
final _attribute = RegExp(r'''([\w-]{1,100})\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s,]+))''');
final _series = RegExp(r'\b(s[ée]ries?|shows?|s\d{1,3}\s*e\d{1,4})\b', caseSensitive: false);
final _movie = RegExp(r'\b(films?|cin[ée]ma|movies?|vod)\b', caseSensitive: false);
final _hlsTag = RegExp(
  r'^#EXT-X-(STREAM-INF|TARGETDURATION|MEDIA-SEQUENCE|I-FRAME-STREAM-INF|PART|ENDLIST|MAP)\b',
);

Category _classify(String group, String title, Map<String, String> tags, Uri url) {
  final type = tags['tvg-type'] ?? tags['type'] ?? '';
  if (type.toLowerCase() == 'live') return Category.live;
  final hint = '$type $group';
  if (_series.hasMatch(hint) || _series.hasMatch(title) || url.path.contains('/series/')) {
    return Category.series;
  }
  if (_movie.hasMatch(hint) || url.path.contains('/movie/') || _videoFile.hasMatch(url.path)) {
    return Category.film;
  }
  return Category.live;
}

// A comma inside a quoted attribute is not the title separator.
String _readInfo(String info, Map<String, String> tags) {
  var offset = 0;
  final duration = _duration.firstMatch(info);
  if (duration != null) {
    tags['duration'] = duration[0]!;
    offset = duration.end;
  }
  for (final match in _attribute.allMatches(info, offset)) {
    if (info.substring(offset, match.start).contains(',')) break;
    final value = (match[2] ?? match[3] ?? match[4]!).trim();
    if (value.isNotEmpty) tags[match[1]!.toLowerCase()] = value;
    offset = match.end;
  }
  final comma = info.indexOf(',', offset);
  return comma == -1 ? '' : info.substring(comma + 1).trim();
}

Stream<List<int>> _bounded(Stream<List<int>> input) async* {
  var bytes = 0;
  var line = 0;
  await for (final chunk in input) {
    bytes += chunk.length;
    if (bytes > maxPlaylistBytes) throw const PlaylistException('La liste dépasse 64 Mio.');
    for (final byte in chunk) {
      if (byte == 10 || byte == 13) {
        line = 0;
      } else if (++line > 65536) {
        throw const PlaylistException('Ligne trop longue. Vérifiez le format du fichier.');
      }
    }
    yield chunk;
  }
}

/// Reads a playlist incrementally. HLS variants and segments form one stream.
Future<ImportResult> parseM3u(
  Stream<List<int>> input,
  bool Function(Entry) insert, {
  Uri? base,
  Uri? original,
  required String name,
  bool latin = false,
}) async {
  final decoder = latin ? latin1.decoder : utf8.decoder;
  final lines = _bounded(input).transform(decoder).transform(const LineSplitter());
  var tags = <String, String>{};
  var title = '';
  var count = 0;
  var skipped = 0;
  var pending = false;
  var header = false;
  var first = true;
  await for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    if (first) {
      first = false;
      if (line.startsWith('<') || line.startsWith('{') || line.startsWith('[')) {
        throw const PlaylistException('La source ne contient pas de playlist M3U.');
      }
    }
    if (line.startsWith('#')) {
      final colon = line.indexOf(':');
      final tag = (colon < 0 ? line : line.substring(0, colon)).toUpperCase();
      if (tag.startsWith('#EXTM3U')) {
        header = true;
      } else if (_hlsTag.hasMatch(tag)) {
        if (base == null) {
          throw const PlaylistException(
            'Manifeste HLS local. Importez son URL ou une liste de chaînes HTTP(S).',
          );
        }
        if (count != 0 || !header) throw const PlaylistException('Manifeste HLS incorrect.');
        insert(
          Entry(name, (original ?? base).toString(), 'HLS', Category.live, null, const {}),
        );
        return const ImportResult(1, 0);
      } else if (tag == '#EXTINF' && line.contains(':')) {
        if (pending) skipped++;
        tags = {};
        title = _readInfo(line.substring(tag.length + 1).trimLeft(), tags);
        pending = true;
      } else if (tag == '#EXTGRP' && line.contains(':')) {
        tags['group-title'] = line.substring(8).trim();
      } else if (tag == '#EXTVLCOPT' && line.contains('=')) {
        final split = line.indexOf('=');
        if (split > 11) {
          final key = line.substring(11, split).trim().toLowerCase();
          if (key == 'http-user-agent' || key == 'http-referrer') {
            tags[key] = line.substring(split + 1).trim();
          }
        }
      }
      continue;
    }
    final uri = webAddress(line, base: header || pending ? base : null);
    if (uri == null) {
      skipped++;
    } else {
      final group = tags['group-title'];
      final number = count + 1;
      final label = title.isNotEmpty ? title : tags['tvg-name'] ?? 'Chaîne $number';
      final entry = Entry(
        label,
        uri.toString(),
        group == null || group.isEmpty ? 'Sans catégorie' : group,
        _classify(group ?? '', label, tags, uri),
        publicArtwork(tags['tvg-logo'], base: base),
        tags,
      );
      if (insert(entry)) {
        if (++count > maxEntries) {
          throw const PlaylistException('Maximum de 250 000 chaînes par liste.');
        }
      } else {
        skipped++;
      }
    }
    pending = false;
    tags = {};
    title = '';
  }
  if (pending) skipped++;
  if (count == 0) {
    throw const PlaylistException('Aucune chaîne HTTP ou HTTPS valide dans cette liste.');
  }
  return ImportResult(count, skipped);
}
