import 'dart:convert';
import 'dart:io';

/// Loopback only. These deliberately synthetic values exercise URI encoding.
class TestServer {
  static const username = 'fixture +/&';
  static const password = 'faux &/=?+#';
  late final HttpServer _server;
  String get address => 'http://127.0.0.1:${_server.port}/iptv';
  String failure = '';
  int redirects = 0;
  bool validLogin = true;

  Future<void> start() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen(_handle);
  }

  Future<void> close() async => _server.close(force: true);

  void _handle(HttpRequest request) {
    final response = request.response;
    final params = request.uri.queryParameters;
    final action = params['action'];
    final guide = request.uri.path == '/iptv/xmltv.php';
    final user = params['username'];
    if (request.uri.path == '/outside') redirects++;
    if (user != username && user != 'fixture2' || params['password'] != password) {
      validLogin = false;
    }
    if (failure == 'redirect' && request.uri.path != '/outside') {
      response.statusCode = 302;
      response.headers.set('location', '/outside');
    } else if (failure == '401' || failure == '403') {
      response.statusCode = int.parse(failure);
      response.write('$username $password');
    } else if (failure == 'invalid') {
      response.write('<html>$username $password</html>');
    } else if (failure == 'partial' && action == 'get_series' ||
        (guide && failure == 'guide') ||
        (action == 'get_series_info' && failure == 'episodes')) {
      response.statusCode = 503;
    } else if (guide) {
      final now = DateTime.now().toUtc();
      String time(int minutes) => now
          .add(Duration(minutes: minutes + 120))
          .toIso8601String()
          .substring(0, 19)
          .replaceAll(RegExp('[T:-]'), '');
      response.headers.contentType = ContentType('application', 'xml', charset: 'utf-8');
      response.write('''<?xml version="1.0" encoding="UTF-8"?><tv>
        <programme channel="news" start="${time(30)} +0200" stop="${time(90)} +0200"><title>La suite</title></programme>
        <programme channel="news" start="${time(-10)} +0200" stop="${time(30)} +0200"><title>Actu &amp; météo</title><desc>Journal</desc></programme>
        <programme channel="other" start="${time(-30)} +0200" stop="${time(30)} +0200"><title>Autre</title></programme>
        <programme channel="news" start="invalide"><title>Ignoré</title></programme>
      </tv>''');
    } else if (request.uri.path != '/iptv/player_api.php') {
      response.statusCode = 404;
    } else {
      final Object data = switch (action) {
        null => {
          'user_info': {
            'auth': failure == 'denied' ? 0 : '1',
            'status': failure == 'expired' ? 'Expired' : 'Active',
            'allowed_output_formats': ['m3u8'],
          },
        },
        'get_live_categories' => [
          {'category_id': '1', 'category_name': 'Actualités'},
        ],
        'get_vod_categories' => [
          {'category_id': 1, 'category_name': 'Cinéma'},
        ],
        'get_series_categories' => [
          {'category_id': 1, 'category_name': 'Fiction'},
        ],
        'get_live_streams' => [
          {
            'stream_id': 3,
            'name': 'Journal TV',
            'category_id': 1,
            'epg_channel_id': 'news',
            'stream_icon': 'https://test.invalid/image?password=secret',
          },
        ],
        'get_vod_streams' => [
          {
            'stream_id': '3',
            'name': 'Mon film',
            'category_id': '1',
            'container_extension': 'mkv',
            'rating': 8,
          },
        ],
        'get_series' => [
          {'series_id': '9', 'name': 'La série', 'category_id': 1, 'plot': 'Une aventure'},
        ],
        'get_series_info' when params['series_id'] == '9' => {
          'seasons': [
            {'season_number': 1, 'name': 'Saison initiale'},
            {'season_number': 2, 'name': 'Saison finale'},
          ],
          'episodes': {
            '2': [
              {'id': '71', 'title': 'Épilogue', 'episode_num': 1, 'container_extension': 'mp4'},
            ],
            '1': [
              {
                'id': 70,
                'title': 'Pilote',
                'episode_num': 1,
                'container_extension': 'mkv',
                'info': {'plot': 'Le début'},
              },
            ],
          },
        },
        _ => {'error': 'unknown'},
      };
      response.headers.contentType = ContentType.json;
      response.write(jsonEncode(data));
    }
    response.close();
  }
}
