import 'dart:io';

import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:max_tv/data/catalog.dart';
import 'package:max_tv/domain/channel.dart';
import 'package:max_tv/main.dart';
import 'package:max_tv/ui/core/navigation.dart';

class EmptyCatalog extends Catalog {
  const EmptyCatalog() : super(':memory:');
  @override
  Future<void> initialize() async {}
  @override
  Future<Map<String, String>> preferences() async => {'language': 'fr'};
  @override
  Future<Map<int, String>> viewers() async => {1: ''};
  @override
  Future<void> preference(String key, String value) async {}
  @override
  Future<String?> appearance() async => null;
  @override
  Future<void> saveAppearance(String theme) async {}
  @override
  Future<List<Playlist>> playlists() async => [];
  @override
  Future<List<Channel>> page(ChannelFilter filter, {int after = 0}) async => [];
  @override
  Future<ImportResult> importUrl(String address, {String name = ''}) async {
    throw const PlaylistException('URL invalide');
  }
}

void main() {
  Future<void> launch(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(const MaxTvApp(catalog: EmptyCatalog()));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Key key) async {
    final target = find.byKey(key);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('Navigation directionnelle, langue et retour en mode système', (tester) async {
    await launch(tester, const Size(1280, 720));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text('Aucune playlist importée'), findsOneWidget);
    await tap(tester, Section.settings.key);
    await tap(tester, const ValueKey('language-en'));
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Continue watching'), findsOneWidget);
    tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tap(tester, const ValueKey('language-system'));
    expect(find.text('Apparence'), findsOneWidget);
  });

  testWidgets('Accueil vide et réglages sans création de client HTTP Dart', (tester) async {
    var count = 0;
    await HttpOverrides.runZoned(
      () async {
        await launch(tester, const Size(1280, 800));
        await tap(tester, Section.settings.key);
        await tap(tester, const ValueKey('theme-light'));
      },
      createHttpClient: (context) {
        count++;
        throw StateError('Client HTTP inattendu');
      },
    );
    expect(count, 0);
  });

  for (final size in const [
    Size(320, 620),
    Size(412, 850),
    Size(740, 360),
    Size(960, 720),
    Size(1280, 800),
  ]) {
    testWidgets('État vide et rubriques accessibles sur $size', (tester) async {
      await launch(tester, size);
      expect(find.byType(size.width < 680 ? MobileMenu : SideMenu), findsOneWidget);
      for (final section in [Section.live, Section.films, Section.series, Section.favorites]) {
        await tap(tester, section.key);
        expect(find.text('Aucune playlist importée'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tap(tester, Section.home.key);
      expect(find.byKey(const ValueKey('import-file')), findsOneWidget);
      await tap(tester, Section.settings.key);
      expect(find.text('Mes playlists'), findsOneWidget);
    });
  }

  testWidgets('Import fichier, annulation et erreur URL récupérable', (tester) async {
    await launch(tester, const Size(360, 780));
    await tap(tester, const ValueKey('import-file'));
    expect(find.byKey(const ValueKey('pick-file')), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    await tap(tester, const ValueKey('import-url'));
    await tester.enterText(find.byKey(const ValueKey('playlist-url')), 'incorrect');
    await tap(tester, const ValueKey('submit-import'));
    expect(find.text('URL invalide'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('import-url')), findsOneWidget);
  });

  testWidgets('Connexion Xtream compacte avec mot de passe masqué', (tester) async {
    await launch(tester, const Size(320, 620));
    await tap(tester, const ValueKey('import-xtream'));
    final password = find.byKey(const ValueKey('xtream-password'));
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    expect(tester.widget<TextField>(password).enableSuggestions, isFalse);
    expect(find.text('Se connecter'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(password, findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Le thème système suit la luminosité avec un texte agrandi', (tester) async {
    final platform = tester.platformDispatcher;
    platform.textScaleFactorTestValue = 1.6;
    platform.platformBrightnessTestValue = Brightness.light;
    addTearDown(platform.clearTextScaleFactorTestValue);
    addTearDown(platform.clearPlatformBrightnessTestValue);
    await launch(tester, const Size(360, 800));
    await tap(tester, Section.settings.key);
    await tap(tester, const ValueKey('theme-system'));
    Brightness brightness() => Theme.of(tester.element(find.text('Apparence'))).brightness;
    expect(brightness(), Brightness.light);
    platform.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.dark);
  });
}
