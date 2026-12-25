import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:max_tv/data/vault.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:max_tv/data/catalog.dart';
import 'package:max_tv/main.dart';

import '../test/fixtures/xtream_server.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('M3U et Xtream Codes, coffre, guide, épisodes, favoris et suppression', (
    tester,
  ) async {
    final folder = await Directory.systemTemp.createTemp('maxtv-ui');
    addTearDown(() => folder.delete(recursive: true));
    final slot = 'maxtv.test.${DateTime.now().microsecondsSinceEpoch}';
    addTearDown(() => const FlutterSecureStorage().delete(key: slot));
    final secret = await catalogKey(slot: slot);
    expect(await catalogKey(slot: slot) == secret, isTrue);
    final db = Catalog('${folder.path}/tv.sqlite', key: secret);
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) {
      request.response.write(
        '#EXTM3U\n#EXTINF:-1 tvg-id="epg-1" group-title="Sport",Exemple A\nhttps://test.invalid/a\n#EXTINF:-1 group-title="Films",Exemple B\nhttps://test.invalid/b\n',
      );
      request.response.close();
    });
    Finder key(String id) => find.byKey(ValueKey(id));
    Future<void> waitFor(Finder finder) async {
      final timer = Stopwatch()..start();
      while (finder.evaluate().isEmpty && timer.elapsed.inSeconds < 18) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(finder, findsWidgets);
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.first);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(finder.first);
      await tester.pump(const Duration(milliseconds: 450));
    }

    await db.initialize();
    await db.preference('language', 'fr');
    await tester.pumpWidget(MaxTvApp(catalog: db));
    await tap(key('import-url'));
    await tester.enterText(
      key('playlist-url'),
      'http://127.0.0.1:${server.port}/playlist.m3u8',
    );
    await tap(key('submit-import'));
    await waitFor(find.text('Exemple B'));
    await tap(key('groups'));
    await tap(find.text('Sport').last);
    await waitFor(find.text('Exemple A'));
    expect(find.text('Exemple B'), findsNothing);
    await tap(find.byTooltip('Informations'));
    await waitFor(find.textContaining('epg-1', findRichText: true));
    await tap(find.text('Fermer'));
    await tap(find.byTooltip('Ajouter aux favoris'));
    await waitFor(find.byTooltip('Retirer des favoris'));
    await tap(key('nav-favorites'));
    await waitFor(find.text('Exemple A'));
    await tap(key('nav-settings'));
    await tap(find.byTooltip('Supprimer'));
    await tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(await db.playlists(), isEmpty);
    final xc = TestServer();
    await xc.start();
    addTearDown(xc.close);
    if (find.byType(BackButton).evaluate().isNotEmpty) {
      await tap(find.byType(BackButton));
    }
    await tap(key('nav-home'));
    await tap(key('import-xtream'));
    await tester.enterText(key('xtream-server'), xc.address);
    await tester.enterText(key('xtream-username'), TestServer.username);
    await tester.enterText(key('xtream-password'), TestServer.password);
    expect(tester.widget<TextField>(key('xtream-password')).obscureText, isTrue);
    xc.failure = 'denied';
    await tap(key('submit-import'));
    await waitFor(find.textContaining('Connexion refusée'));
    xc.failure = '';
    await tap(key('submit-import'));
    await waitFor(find.text('Journal TV'));
    await waitFor(find.textContaining('Actu & météo'));
    await waitFor(find.textContaining('La suite'));
    await tester.enterText(key('channel-search'), 'cinema');
    await tester.pump(const Duration(milliseconds: 450));
    await waitFor(find.text('Mon film'));
    expect(find.text('Journal TV'), findsNothing);
    await tap(find.byTooltip('Effacer'));
    await tap(find.text('La série'));
    await waitFor(find.text('Saison initiale'));
    await waitFor(find.textContaining('Pilote'));
    final pilot = find.ancestor(
      of: find.textContaining('Pilote'),
      matching: find.byType(ListTile),
    );
    await tap(find.descendant(of: pilot, matching: find.byTooltip('Ajouter aux favoris')));
    await waitFor(find.descendant(of: pilot, matching: find.byTooltip('Retirer des favoris')));
    await tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tap(key('nav-favorites'));
    await waitFor(find.textContaining('Pilote'));
    final pilotItem = (await db.page((
      category: null,
      group: null,
      playlist: null,
      favorites: true,
      query: 'pilote',
    ))).single;
    await db.savePosition(
      pilotItem.id,
      const Duration(minutes: 4),
      const Duration(minutes: 50),
    );
    await tap(key('nav-home'));
    await waitFor(find.text('Reprendre la lecture'));
    await waitFor(find.textContaining('04:00'));
    await tap(key('nav-settings'));
    await tap(find.text('Effacer les reprises de lecture'));
    await tap(find.widgetWithText(FilledButton, 'Effacer'));
    await waitFor(find.text('Reprises effacées.'));
    expect(await db.recentlyWatched(), isEmpty);
    await tap(find.byTooltip('Supprimer'));
    await tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(await db.playlists(), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
