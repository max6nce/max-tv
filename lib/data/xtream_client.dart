import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../domain/channel.dart';
import 'm3u.dart';

const _timeout = Duration(seconds: 18);
const _denied = PlaylistException(
  'Connexion refusée. Vérifiez le nom d’utilisateur et le mot de passe.',
);
const _invalid = PlaylistException(
  'Réponse Xtream Codes invalide. Vérifiez l’adresse du serveur.',
);

/// Credentials are used only for the configured origin. Never forward a
/// credential-bearing request to a server supplied by a redirect or API field.
class XtreamClient {
  XtreamClient(String address, this.username, this.password) : server = _base(address) {
    if (username.trim().isEmpty ||
        password.isEmpty ||
        [
          username,
          password,
        ].any((s) => s == '.' || s == '..' || s.contains(RegExp(r'[\x00-\x1f]')))) {
      throw const PlaylistException('Renseignez le nom d’utilisateur et le mot de passe.');
    }
  }

  final Uri server;
  final String username;
  final String password;
  final _client = HttpClient()..connectionTimeout = _timeout;

  static Uri _base(String address) {
    final uri = webAddress(address.trim());
    if (uri == null || uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) {
      throw const PlaylistException(
        'Entrez une URL de serveur HTTP(S) sans identifiants ni paramètres.',
      );
    }
    final path = [...uri.pathSegments.where((p) => p.isNotEmpty)];
    if (path.lastOrNull == 'player_api.php') path.removeLast();
    return uri.replace(pathSegments: [...path, '']);
  }

  void close() => _client.close(force: true);

  String streamUrl(String reference) {
    final match = RegExp(r'^xtream:(live|movie|series):(\d+\.[a-zA-Z0-9]{1,8})$')
        .firstMatch(reference);
    if (match == null) throw _invalid;
    return server
        .replace(
          pathSegments: [
            ...server.pathSegments.where((s) => s.isNotEmpty),
            match[1]!,
            username,
            password,
            match[2]!,
          ],
        )
        .toString();
  }

  String? logo(Object? input) {
    final safe = publicArtwork(input?.toString(), base: server);
    if (safe == null) return null;
    final uri = Uri.parse(safe);
    final parts = [...uri.pathSegments, ...uri.queryParameters.values];
    if (parts.contains(username) || parts.contains(password)) return null;
    return safe;
  }

  Stream<List<int>> _download(String path, Map<String, String> params, int limit) async* {
    final url = server
        .resolve(path)
        .replace(queryParameters: {'username': username, 'password': password, ...params});
    final watchdog = Timer(const Duration(minutes: 3), close);
    try {
      final request = await _client.getUrl(url).timeout(_timeout);
      request.followRedirects = false;
      final response = await request.close().timeout(_timeout);
      final code = response.statusCode;
      if (code == 401 || code == 403) throw _denied;
      if (code >= 300 && code < 400) {
        throw const PlaylistException(
          'Redirection refusée. Saisissez l’adresse finale du serveur.',
        );
      }
      if (code != 200) throw PlaylistException('Serveur indisponible (HTTP $code).');
      var received = 0;
      await for (final chunk in response.timeout(_timeout)) {
        received += chunk.length;
        if (received > limit) {
          throw const PlaylistException('Réponse du serveur trop volumineuse.');
        }
        yield chunk;
      }
    } on TimeoutException {
      throw const PlaylistException('Le serveur ne répond pas dans le délai prévu.');
    } on HandshakeException {
      throw const PlaylistException('Certificat du serveur non vérifiable.');
    } on IOException {
      throw const PlaylistException('Serveur inaccessible. Vérifiez l’adresse et le réseau.');
    } on PlaylistException {
      rethrow;
    } catch (_) {
      throw _invalid;
    } finally {
      watchdog.cancel();
    }
  }

  Stream<List<int>> guide() => _download('xmltv.php', const {}, 128 * 1024 * 1024);

  Future<dynamic> _json([String? action, String? series]) async {
    final data = _download('player_api.php', {
      'action': ?action,
      'series_id': ?series,
    }, maxPlaylistBytes);
    try {
      final value = await data.transform(utf8.decoder).transform(json.decoder).single;
      if (value is Map && value['user_info'] is Map) {
        final info = value['user_info'] as Map;
        if (info['auth'].toString() != '1' && info['auth'] != true) throw _denied;
      }
      return value;
    } on PlaylistException {
      rethrow;
    } catch (_) {
      throw _invalid;
    }
  }

  Future<String> authenticate() async {
    final result = await _json();
    if (result is! Map || result['user_info'] is! Map) throw _invalid;
    final info = result['user_info'] as Map;
    final status = info['status']?.toString().toLowerCase();
    final expiration = int.tryParse(info['exp_date'].toString()) ?? 0;
    if (status == 'expired' ||
        (expiration > 0 && expiration * 1000 <= DateTime.now().millisecondsSinceEpoch)) {
      throw const PlaylistException('Ce profil Xtream Codes a expiré.');
    }
    if (status != null && status != 'active') {
      throw const PlaylistException('Ce profil est désactivé ou suspendu.');
    }
    final formats = info['allowed_output_formats'];
    return formats is List && !formats.contains('ts') && formats.contains('m3u8')
        ? 'm3u8'
        : 'ts';
  }

  Future<List<dynamic>> list(String action) async {
    final value = await _json(action);
    if (value is! List) throw _invalid;
    if (value.length > maxEntries) throw const PlaylistException('Catalogue trop volumineux.');
    return value;
  }

  Future<Map<String, dynamic>> series(String seriesId) async {
    final value = await _json('get_series_info', seriesId);
    if (value is! Map<String, dynamic> ||
        (value['episodes'] is! Map && value['episodes'] is! List)) {
      throw _invalid;
    }
    return value;
  }
}
