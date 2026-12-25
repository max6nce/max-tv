import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:max_tv/data/catalog.dart';
import 'package:max_tv/data/m3u.dart';
import 'package:max_tv/data/search.dart';
import 'package:max_tv/data/xmltv.dart';
import 'package:max_tv/domain/channel.dart';
import 'package:max_tv/domain/playback.dart';
import 'package:sqlite3/sqlite3.dart';

ChannelFilter filter([String query = '']) =>
    (playlist: null, group: null, category: null, favorites: false, query: query);

void main() {
  late Directory folder;
  late Catalog db;
  setUp(() async {
    folder = await Directory.systemTemp.createTemp('maxtv-beta-');
    db = Catalog('${folder.path}/tv.sqlite');
    await db.initialize();
  });
  tearDown(() => folder.delete(recursive: true));

  test('Migration v0.1, historique précis et favoris isolés', () async {
    await db.importFile(
      'demo',
      bytes: utf8.encode('#EXTM3U\n#EXTINF:-1,Film A\nhttps://test.invalid/a.mp4'),
    );
    final id = (await db.page(filter())).single.id;
    final old = sqlite3.open(db.path);
    old.execute('''DROP TABLE viewer_playback; DROP TABLE viewer_favorites; DROP TABLE viewers;
      DELETE FROM preferences WHERE key='viewer_migration';
      UPDATE channels SET favorite=1;
      INSERT INTO playback VALUES($id,12345,60000,1);''');
    old.close();
    await db.initialize();
    expect((await db.recentlyWatched()).single.position.inMilliseconds, 12345);
    expect((await db.page(filter())).single.favorite, isTrue);
    final second = db.forViewer(await db.addViewer('B'));
    expect(await second.recentlyWatched(), isEmpty);
    expect((await second.refreshGuide([id])).single.favorite, isFalse);
    await second.savePosition(
      id,
      const Duration(milliseconds: 423),
      const Duration(minutes: 1),
    );
    await second.setFavorite(id, true);
    await db.clearHistory();
    await db.setFavorite(id, false);
    await db.initialize();
    expect((await db.page(filter())).single.favorite, isFalse);
    expect(await db.recentlyWatched(), isEmpty);
    expect((await second.recentlyWatched()).single.item.favorite, isTrue);
    expect((await second.resumePoint(id)).inMilliseconds, 423);
  });
  test('Recherche globale et ordre M3U multi-saison', () async {
    await db.importFile(
      'demo',
      bytes: utf8.encode(
        '#EXTM3U\n#EXTINF:-1,Max S02E01\nhttps://test.invalid/a.mp4\n#EXTINF:-1,Max S01E02\nhttps://test.invalid/b.mp4\n#EXTINF:-1,Max pro S01E03\nhttps://test.invalid/c.mp4\n#EXTINF:-1,Max Movie\nhttps://test.invalid/d.mp4\n#EXTINF:-1 tvg-type="live",Max Live\nhttps://test.invalid/e',
      ),
    );
    final rows = await db.page(filter('max'));
    expect(rows.map((c) => c.category).toSet(), Category.values.toSet());
    expect((await db.nextEpisode(rows[1]))?.id, rows.first.id);
    expect(await db.nextEpisode(rows.first), isNull);
    await db.preference('autoplay', 'false');
    expect(await db.nextEpisode(rows[1]), isNull);
  });

  test('Reprises par source, actualisation, fin du film et suppression', () async {
    final data = utf8.encode(
      '#EXTM3U\n#EXTINF:-1,Film A\nhttps://test.invalid/a.mp4\n#EXTINF:-1 tvg-type="live",Chaîne\nhttps://test.invalid/live',
    );
    for (final profile in ['A', 'B']) {
      await db.importFile(profile, bytes: data);
    }
    final rows = await db.page(filter());
    const time = Duration(minutes: 2);
    const total = Duration(minutes: 60);
    await db.savePosition(rows.first.id, time, total);
    await db.savePosition(rows[1].id, time, total);
    expect(await db.resumePoint(rows[1].id), Duration.zero);
    expect(await db.resumePoint(rows[2].id), Duration.zero);
    await db.importFile('A', bytes: data);
    final recent = await db.recentlyWatched();
    expect(recent.single.item.playlist, 'A');
    expect(recent.single.position, time);
    expect(await db.recentlyWatched(playlist: rows[2].playlistId), isEmpty);
    await db.savePosition(rows.first.id, const Duration(minutes: 58), total);
    expect(await db.resumePoint(rows.first.id), const Duration(minutes: 58));
    await db.savePosition(rows.first.id, total, total);
    expect(await db.recentlyWatched(), isEmpty);
    await db.savePosition(rows.first.id, time, total);
    await db.remove(rows.first.playlistId);
    expect(await db.resumePoint(rows.first.id), Duration.zero);
    await db.savePosition(rows[2].id, time, total);
    await db.clearHistory();
    expect(await db.recentlyWatched(), isEmpty);
  });

  test('Recherche indexée, accents, guillemets, actualisation et suppression', () async {
    final sql = sqlite3.open(db.path);
    addTearDown(sql.close);
    expect(useSearchIndex(sql, 'cinema'), isTrue);
    Future<void> put(String title) => db
        .importFile(
          'Local',
          bytes: utf8.encode('#EXTM3U\n#EXTINF:-1,$title\nhttps://test.invalid/stream'),
        )
        .then((_) {});
    await put('CINÉMA "Test"');
    expect((await db.page(filter('inema'))).single.title, contains('CIN'));
    expect(await db.page(filter('"test"')), hasLength(1));
    expect(await db.page(filter('ab" OR stream')), isEmpty);
    expect(await db.page(filter('CI')), hasLength(1));
    await put('Autre chaîne');
    expect(await db.page(filter('cinema')), isEmpty);
    expect(await db.page(filter('chaine')), hasLength(1));
    await db.remove((await db.playlists()).single.id);
    expect(await db.page(filter('chaine')), isEmpty);
    sql.execute("INSERT INTO channel_search(channel_search,rank) VALUES('integrity-check',1)");
  });

  test('Guide groupé par profil, limites d’horaire et chaînes sans programme', () {
    final sql = sqlite3.open(db.path);
    addTearDown(sql.close);
    sql.execute('''INSERT INTO guide VALUES(1,'info',0,1000,'Terminé',''),
      (1,'info',1000,2000,'Maintenant',''),(1,'info',2000,3000,'Ensuite',''),
      (2,'info',4000,5000,'Plus tard','')''');
    final items = guideBatch(sql, {
      12: (1, 'info'),
      13: (2, 'info'),
      14: (1, 'vide'),
      15: (1, 'info'),
    }, DateTime.fromMillisecondsSinceEpoch(1000));
    expect(items[12]!.map((p) => p.title), ['Maintenant', 'Ensuite']);
    expect(items[15]!.first.title, 'Maintenant');
    expect(items[13]!.single.title, 'Plus tard');
    expect(items[14], isNull);
  });

  test('Politique de reconnexion bornée et durées longues', () {
    final recovery = Recovery();
    expect(recovery.next(), const Duration(seconds: 1));
    expect(recovery.next(), const Duration(seconds: 2));
    expect(recovery.next(), isNull);
    recovery.reset();
    expect(recovery.attempts, 0);
    expect(timecode(const Duration(seconds: 65)), '01:05');
    expect(timecode(const Duration(hours: 12, seconds: 9)), '12:00:09');
  });

  test('M3U refuse une redirection de lien privé vers une autre origine', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final other = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    addTearDown(() => other.close(force: true));
    var contacted = false;
    other.listen((r) {
      contacted = true;
      r.response.close();
    });
    server.listen((r) => r.response.redirect(Uri.parse('http://127.0.0.1:${other.port}/list')));
    await expectLater(
      db.importUrl('http://127.0.0.1:${server.port}/list?token=simule'),
      throwsA(
        isA<PlaylistException>().having((e) => e.message, 'redirection', contains('refusée')),
      ),
    );
    expect(contacted, isFalse);
    expect(publicArtwork('https://test.invalid/a.png?PASSWORD=test'), isNull);
    expect(publicArtwork('https://test:fake@test.invalid/a.png'), isNull);
    expect(publicArtwork('https://test.invalid/a.png?size=64'), isNotNull);
  });

  test('Préférence de thème enregistrée dans le catalogue', () async {
    await db.saveAppearance('light');
    expect(await Catalog(db.path).appearance(), 'light');
  });

  test('Pas de SDK de télémétrie ni de journalisation directe dans le client', () async {
    final lock = await File('pubspec.lock').readAsString();
    expect(
      lock,
      isNot(
        matches(
          RegExp(
            r'^\s{2}(firebase_analytics|firebase_crashlytics|sentry|sentry_flutter|posthog_flutter|mixpanel_flutter|amplitude_flutter|appcenter):',
            multiLine: true,
          ),
        ),
      ),
    );
    await for (final f in Directory('lib').list(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final content = await f.readAsString();
      expect(
        content,
        isNot(matches(RegExp(r'\b(print|debugPrint|developer\.log)\s*\('))),
        reason: f.path,
      );
    }
  });
}
