import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:max_tv/data/catalog.dart';
import 'package:max_tv/data/m3u.dart';
import 'package:max_tv/domain/channel.dart';
import 'package:max_tv/ui/library_model.dart';

const ChannelFilter all = (
  playlist: null,
  group: null,
  category: null,
  favorites: false,
  query: '',
);

void main() {
  late Directory dir;
  late Catalog db;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('maxtv-test-');
    db = Catalog('${dir.path}/test.db');
    await db.initialize();
  });
  tearDown(() async => dir.delete(recursive: true));

  test('Le modèle importe un fichier sélectionné et garde son nom', () async {
    final model = LibraryModel(db, () async => db);
    addTearDown(model.dispose);
    await model.load();
    final file = XFile('test/fixtures/local.m3u');
    await model.importFile(file, '');
    expect(model.lists.single.name, 'local.m3u');
    await model.remove(model.lists.single);
    expect(model.lists, isEmpty);
    expect(File(file.path).existsSync(), isTrue);
  });

  test('Encodage Latin-1 local, schémas non pris en charge et logo de repli', () async {
    final input = latin1.encode(
      '#EXTM3U\n#EXTINF:-1 tvg-logo="file:///art.png",Été\nhttps://test.invalid/a\nftp://test.invalid/b',
    );
    final result = await db.importFile('latin', bytes: input);
    expect(result.skipped, 1);
    final channel = (await db.page(all)).single;
    expect(channel.title, 'Été');
    expect(channel.logo, isNull);
  });

  test('Une ligne excessive ou un échec réseau laisse les données intactes', () async {
    await db.importFile('locale', filePath: 'test/fixtures/local.m3u');
    final input = utf8.encode('#EXTM3U\nhttps://test.invalid/ok\n${'x' * 65537}');
    await expectLater(db.importFile('locale', bytes: input), throwsA(isA<PlaylistException>()));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final url = 'http://127.0.0.1:${server.port}/offline';
    await server.close(force: true);
    await expectLater(db.importUrl(url), throwsA(isA<PlaylistException>()));
    expect((await db.playlists()).single.size, 3);
    expect((await db.page(all)).first.title, 'Le journal, en direct');
  });

  test('Import local, métadonnées, doublons, favoris et rafraîchissement atomique', () async {
    expect(await db.playlists(), isEmpty);
    Future<ImportResult> load() => db.importFile('locale', filePath: 'test/fixtures/local.m3u');
    final result = await load();
    expect(result.count, 3);
    expect(result.skipped, 3);
    final entries = await db.page(all);
    expect(entries.map((c) => c.category), Category.values);
    final channel = entries.first;
    expect(channel.group, 'Info, région');
    expect(channel.title, 'Le journal, en direct');
    expect(channel.logo, 'https://logos.invalid/a.png');
    expect(channel.attributes['tvg-id'], 'A.fr');
    expect(channel.headers['User-Agent'], 'MaxTV');
    expect(entries[1].title, 'Long métrage');
    expect(await db.groups(all), contains('Films'));
    await db.setFavorite(channel.id, true);
    await load();
    await expectLater(
      db.importFile('locale', bytes: utf8.encode('<html>404</html>')),
      throwsA(isA<PlaylistException>()),
    );
    final reopened = Catalog(db.path);
    expect((await reopened.page(all)).first.favorite, isTrue);
    final list = (await reopened.playlists()).single;
    expect(list.size, 3);
    await db.remove(list.id);
    expect(await db.page(all), isEmpty);
  });

  test('URL redirigée, chemin relatif, BOM UTF-8 et erreur HTTP', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final prefix = 'http://127.0.0.1:${server.port}';
    server.listen((request) async {
      final res = request.response;
      if (request.uri.path == '/redirect') {
        await res.redirect(Uri.parse('$prefix/group/list.m3u8'));
        return;
      }
      if (request.uri.path == '/group/list.m3u8') {
        res.add(
          utf8.encode('\uFEFF#EXTM3U\r\n#EXTINF:-1 tvg-logo="../a.png",Été\r\nlive/index.m3u8'),
        );
      } else {
        res.statusCode = 404;
      }
      await res.close();
    });
    await db.importUrl('$prefix/redirect');
    final item = (await db.page(all)).single;
    expect(item.title, 'Été');
    expect(item.url, '$prefix/group/live/index.m3u8');
    expect(item.logo, '$prefix/a.png');
    await expectLater(
      db.importUrl('$prefix/error?token=private'),
      throwsA(
        isA<PlaylistException>().having(
          (e) => e.message,
          'message',
          allOf(contains('404'), isNot(contains('private'))),
        ),
      ),
    );
    await expectLater(db.importUrl('file:///etc/list'), throwsA(isA<PlaylistException>()));
  });

  test('Une liste HLS reste un seul flux', () async {
    final url = Uri.parse('https://test.invalid/hls.m3u8');
    for (final manifest in [
      '#EXT-X-TARGETDURATION:5\n#EXTINF:4,\npart.ts',
      '#EXT-X-STREAM-INF:BANDWIDTH=20000\nlow.m3u8',
    ]) {
      final entries = <Entry>[];
      await parseM3u(
        Stream.value(utf8.encode('#EXTM3U\n$manifest')),
        (item) {
          entries.add(item);
          return true;
        },
        name: 'HLS',
        base: url,
      );
      expect(entries.single.url, url.toString());
    }
  });

  test('20 000 entrées, pagination et recherche filtrée', () async {
    final file = File('${dir.path}/large.m3u8');
    final writer = file.openWrite()..writeln('#EXTM3U');
    for (var i = 1; i <= 20000; i++) {
      writer.writeln('#EXTINF:-1 group-title="G${i % 5}",Chaîne $i\nhttps://test.invalid/$i');
    }
    await writer.close();
    db = Catalog(db.path, key: 'a1' * 32);
    await db.initialize();
    final clock = Stopwatch()..start();
    final result = await db.importFile('large', filePath: file.path);
    final importTime = clock.elapsedMilliseconds;
    expect(result.count, 20000);
    final first = await db.page(all);
    expect(first, hasLength(pageSize));
    expect((await db.page(all, after: first.last.id)).first.title, 'Chaîne ${pageSize + 1}');
    final filter = (
      playlist: (await db.playlists()).single.id,
      group: 'G0',
      category: Category.live,
      favorites: false,
      query: 'CHAINE 20000',
    );
    clock.reset();
    expect((await db.page(filter)).single.title, 'Chaîne 20000');
    final searchTime = clock.elapsedMilliseconds;
    clock.reset();
    expect((await db.importFile('large', filePath: file.path)).count, 20000);
    debugPrint(
      '20 000 entrées chiffrées · import $importTime ms · recherche $searchTime ms · actualisation ${clock.elapsedMilliseconds} ms',
    );
    expect((await db.page(all)).first.id, first.first.id);
  });
}
