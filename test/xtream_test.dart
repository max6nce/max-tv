import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:max_tv/data/catalog.dart';
import 'package:max_tv/data/xmltv.dart';
import 'package:max_tv/domain/channel.dart';

import 'fixtures/xtream_server.dart';

ChannelFilter filter({int? profile, String query = '', bool saved = false}) =>
    (category: null, group: null, playlist: profile, favorites: saved, query: query);

void main() {
  late Directory folder;
  late Catalog db;
  late TestServer server;
  setUp(() async {
    folder = await Directory.systemTemp.createTemp('xtream');
    db = Catalog('${folder.path}/tv.sqlite', key: 'ab' * 32);
    await db.initialize();
    server = TestServer();
    await server.start();
  });
  tearDown(() async {
    await server.close();
    await folder.delete(recursive: true);
  });
  Future<ImportResult> connect([String user = TestServer.username]) => db.connect(
    server: server.address,
    username: user,
    password: TestServer.password,
    name: user == 'fixture2' ? 'Second' : 'Maison',
  );

  test('Connexion, rubriques, EPG, lecture et recherche Unicode', () async {
    final result = await connect();
    expect(result.count, 3);
    expect(result.guideUnavailable, isFalse);
    expect(server.validLogin, isTrue);
    final list = (await db.playlists()).single;
    expect(list.xtream, isTrue);
    expect(list.source, isNull);
    expect(await db.groups(filter()), unorderedEquals(['Actualités', 'Cinéma', 'Fiction']));
    final items = await db.page(filter());
    expect(items.map((e) => e.category), Category.values);
    expect(items.first.logo, isNull);
    expect(items.first.programmes.map((p) => p.title), ['Actu & météo', 'La suite']);
    expect(items.first.programmes.first.description, 'Journal');
    expect(items.first.programmes.first.start.isBefore(DateTime.now()), isTrue);
    expect((await db.page(filter(query: 'CINÉMA'))).single.title, 'Mon film');
    expect(items[1].attributes['rating'], '8');
    for (final (item, type, file) in [
      (items.first, 'live', '3.m3u8'),
      (items[1], 'movie', '3.mkv'),
    ]) {
      expect(item.url, isNot(contains(TestServer.password)));
      final url = Uri.parse(await db.streamUrl(item));
      expect(url.pathSegments, ['iptv', type, TestServer.username, TestServer.password, file]);
    }
    for (final f in folder.listSync().whereType<File>()) {
      final bytes = latin1.decode(f.readAsBytesSync());
      expect(
        bytes.contains(TestServer.password) || bytes.contains(TestServer.username),
        isFalse,
      );
    }
  });

  test('Saisons à la demande, cache, favoris et lecture des épisodes', () async {
    await connect();
    final list = (await db.playlists()).single;
    final show = (await db.page(filter())).last;
    expect(show.isShow, isTrue);
    final season = await db.episodes(show);
    expect(season.cached, isFalse);
    expect(season.items.map((item) => item.attributes['seasonName']), [
      'Saison initiale',
      'Saison finale',
    ]);
    final pilot = season.items.first;
    expect((await db.nextEpisode(pilot))?.id, season.items.last.id);
    expect(await db.nextEpisode(season.items.last), isNull);
    expect((await db.streamUrl(pilot)).endsWith('/70.mkv'), isTrue);
    await db.setFavorite(pilot.id, true);
    await db.refreshProfile(list);
    expect(await db.page(filter()), hasLength(3));
    expect((await db.page(filter(query: 'pilote'))).single.favorite, isTrue);
    server.failure = 'episodes';
    expect((await db.episodes(show)).cached, isTrue);
    expect((await db.page(filter(saved: true))).single.id, pilot.id);
  });

  test('Deux comptes sur le même serveur, M3U et favoris cloisonnés', () async {
    await connect();
    final first = (await db.playlists()).single;
    await db.setFavorite((await db.page(filter())).first.id, true);
    await connect('fixture2');
    await connect();
    await db.importFile(
      'Local',
      bytes: utf8.encode('#EXTM3U\n#EXTINF:-1,Autre\nhttps://test.invalid/live'),
    );
    expect(await db.playlists(), hasLength(3));
    expect(await db.page(filter()), hasLength(7));
    expect(await db.page(filter(profile: first.id)), hasLength(3));
    expect((await db.page(filter(saved: true))).single.playlist, 'Maison');
    await db.remove(first.id);
    expect(await db.page(filter(saved: true)), isEmpty);
    expect(await db.page(filter()), hasLength(4));
  });

  test('Aucune connexion Xtream en l’absence de chiffrement', () async {
    final plain = Catalog('${folder.path}/plain.sqlite');
    await plain.initialize();
    await expectLater(
      plain.connect(server: server.address, username: 'test', password: 'test'),
      throwsA(
        isA<PlaylistException>().having((e) => e.message, 'coffre', contains('sécurisé')),
      ),
    );
    expect(await plain.playlists(), isEmpty);
    expect(server.validLogin, isTrue);
  });

  test('Authentification, HTTP, redirections et réponses invalides sans secrets', () async {
    for (final failure in ['denied', 'expired', '401', '403', 'invalid', 'redirect']) {
      server.failure = failure;
      await expectLater(
        connect(),
        throwsA(
          isA<PlaylistException>().having(
            (e) => e.message,
            'message',
            allOf(isNot(contains(TestServer.username)), isNot(contains(TestServer.password))),
          ),
        ),
      );
    }
    expect(server.redirects, 0);
    expect(await db.playlists(), isEmpty);
    for (final address in [
      'file:///tmp',
      'https://name:pass@test.invalid',
      'https://test.invalid?password=x',
    ]) {
      await expectLater(
        db.connect(server: address, username: 'test', password: 'test'),
        throwsA(isA<PlaylistException>()),
      );
    }
    final address = server.address;
    await server.close();
    await expectLater(
      db.connect(server: address, username: 'test', password: 'test'),
      throwsA(
        isA<PlaylistException>().having((e) => e.message, 'réseau', contains('inaccessible')),
      ),
    );
  });

  test(
    'Les pannes partielles conservent le catalogue, les favoris et le dernier guide',
    () async {
      await connect();
      final profile = (await db.playlists()).single;
      final item = (await db.page(filter())).first;
      await db.setFavorite(item.id, true);
      server.failure = 'partial';
      await expectLater(db.refreshProfile(profile), throwsA(isA<PlaylistException>()));
      expect(await db.page(filter()), hasLength(3));
      server.failure = 'guide';
      expect((await db.refreshProfile(profile)).guideUnavailable, isTrue);
      expect((await db.page(filter(saved: true))).single.programmes, hasLength(2));
    },
  );

  test('XMLTV UTC, décalages et dates erronées', () {
    expect(xmltvTime('20260101120000 -0330'), DateTime.utc(2026, 1, 1, 15, 30));
    expect(xmltvTime('202601011200 +0200'), DateTime.utc(2026, 1, 1, 10));
    expect(xmltvTime('20260101120000'), DateTime.utc(2026, 1, 1, 12));
    expect(xmltvTime('20260231120000'), isNull);
  });
}
