import 'dart:io';

import 'package:max_tv/l10n/app_localizations.dart';

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show MediaKit, SubtitleTrack;
import 'package:media_kit_video/media_kit_video.dart';
import 'package:max_tv/data/catalog.dart';
import 'package:max_tv/ui/features/player_view.dart';
import 'package:max_tv/ui/features/player_options.dart';

const multi = String.fromEnvironment('MAX_TV_MULTI');
const hls = String.fromEnvironment('MAX_TV_HLS');
const mp4 = String.fromEnvironment('MAX_TV_MP4');

// Size and timestamps can advance while a native texture is still black.
// Check the central video area, outside the title, controls and letterbox.
Future<bool> _hasPicture(
  WidgetTester tester,
  IntegrationTestWidgetsFlutterBinding binding,
  String label,
) async {
  final ui.Image image;
  if (Platform.isAndroid) {
    final png = await binding.takeScreenshot(label);
    final codec = await ui.instantiateImageCodec(Uint8List.fromList(png));
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  } else {
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('frame')),
    );
    image = await boundary.toImage();
  }
  try {
    final data = (await image.toByteData())!;
    var low = 765;
    var high = 0;
    for (var y = image.height * 45 ~/ 100; y < image.height * .55; y += 6) {
      for (var x = image.width ~/ 6; x < image.width * .83; x += 6) {
        final i = 4 * (y * image.width + x);
        final rgb = data.getUint8(i) + data.getUint8(i + 1) + data.getUint8(i + 2);
        if (rgb > high) high = rgb;
        if (rgb < low) low = rgb;
      }
    }
    debugPrint('Max TV: $label pixels $low–$high');
    return high - low > 45;
  } finally {
    image.dispose();
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  // The Android binding restores the screenshot surface in each test's
  // tearDown. Keep fullscreen transitions isolated from later captures.
  for (final title in ['HLS', 'MP4', 'Variantes', 'Indisponible']) {
    final skip = switch (title) {
      'HLS' => hls.isEmpty,
      'MP4' => mp4.isEmpty,
      'Variantes' => multi.isEmpty,
      _ => false,
    };
    testWidgets('Lecture native · $title', (tester) async {
      final folder = await Directory.systemTemp.createTemp('maxtv-player');
      addTearDown(() => folder.delete(recursive: true));
      final db = Catalog('${folder.path}/tv.sqlite');
      await db.initialize();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      var unavailable = 0;
      var retries = 0;
      server.listen((request) {
        if (request.uri.path == '/retry.m3u8') {
          retries++;
          if (retries == 1) {
            request.response.statusCode = 503;
            request.response.close();
          } else {
            request.response.redirect(Uri.parse(multi));
          }
          return;
        }
        unavailable++;
        request.response.statusCode = 404;
        request.response.close();
      });
      final variants = title == 'Variantes';
      if (title == 'HLS') {
        await db.importUrl(hls, name: title);
      } else {
        final file = File('${folder.path}/test.m3u');
        final base = 'http://127.0.0.1:${server.port}';
        final url = variants
            ? '$base/retry.m3u8'
            : title == 'MP4'
            ? mp4
            : '$base/missing';
        final type = title == 'Indisponible' ? 'live' : 'movie';
        await file.writeAsString('#EXTM3U\n#EXTINF:-1 tvg-type="$type",$title\n$url\n');
        await db.importFile('Local', filePath: file.path);
      }
      final items = await db.page((
        category: null,
        group: null,
        playlist: null,
        favorites: false,
        query: '',
      ));
      final item = items.single;
      expect(item.title, title);
      if (variants) {
        await db.savePosition(
          item.id,
          const Duration(seconds: 15),
          const Duration(minutes: 10),
        );
      }
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: RepaintBoundary(
            key: const ValueKey('frame'),
            child: PlayerView(key: ValueKey(item.id), channel: item, catalog: db),
          ),
        ),
      );
      final watch = Stopwatch()..start();
      var reconnecting = false;
      // Some Android decoders report no error for HTTP 404. Allow all
      // three 20-second watchdog intervals plus backoff and UI startup.
      while (watch.elapsed.inSeconds < 75) {
        await tester.pump(const Duration(milliseconds: 200));
        if (find.textContaining('Reconnexion').evaluate().isNotEmpty) reconnecting = true;
        if (find.text('Flux indisponible').evaluate().isNotEmpty) break;
        if (find.byKey(const ValueKey('play-pause')).evaluate().isNotEmpty) {
          final video = tester.widget<Video>(find.byType(Video));
          final state = video.controller.player.state;
          if (state.position.inMilliseconds > (variants ? 14000 : 450) &&
              (state.width ?? 0) > 0 &&
              (state.height ?? 0) > 0) {
            debugPrint(
              'Max TV: ${item.title} ${state.width}x${state.height} @${state.position.inMilliseconds} ms',
            );
            break;
          }
        }
      }
      if (item.title == 'Indisponible') {
        expect(find.text('Flux indisponible'), findsOneWidget);
        expect(find.text('Réessayer'), findsOneWidget);
        expect(reconnecting, isTrue);
        expect(unavailable, greaterThanOrEqualTo(3));
      } else {
        expect(find.byKey(const ValueKey('play-pause')), findsOneWidget, reason: item.title);
        final player = tester.widget<Video>(find.byType(Video)).controller.player;
        expect(player.state.width, greaterThan(0));
        expect(player.state.height, greaterThan(0));
        expect(player.state.position.inMilliseconds, greaterThan(450));
        final controls = tester.getCenter(find.byKey(const ValueKey('play-pause')));
        final frame = tester.getRect(find.byKey(const ValueKey('frame')));
        expect(controls.dy, greaterThan(frame.top + frame.height * .7));
        var rendered = false;
        if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
        for (var attempt = 0; attempt < 10 && !rendered; attempt++) {
          await tester.pump(const Duration(milliseconds: 850));
          if (player.state.buffering) continue;
          rendered = await _hasPicture(tester, binding, '${item.title}-$attempt');
          debugPrint(
            'Position ${player.state.position.inMilliseconds} ms · '
            'lecture ${player.state.playing} · fin ${player.state.completed}',
          );
        }
        expect(rendered, isTrue, reason: 'Aucune image contrastée pour ${item.title}');
        if (find.byKey(const ValueKey('play-pause')).evaluate().isEmpty) {
          await tester.tap(find.byType(Video));
          await tester.pump(const Duration(milliseconds: 400));
        }
        await tester.tap(find.byKey(const ValueKey('play-pause')));
        await tester.pump(const Duration(milliseconds: 600));
        expect(player.state.playing, isFalse);
        Future<void> tapKey(String key) async {
          final finder = find.byKey(ValueKey(key));
          if (finder.evaluate().isEmpty && find.byType(PlayerOptions).evaluate().isNotEmpty) {
            await tester.scrollUntilVisible(
              finder,
              220,
              scrollable: find
                  .descendant(of: find.byType(PlayerOptions), matching: find.byType(Scrollable))
                  .first,
              maxScrolls: 12,
            );
          }
          expect(finder, findsOneWidget, reason: key);
          await tester.ensureVisible(finder);
          await tester.pump(const Duration(milliseconds: 250));
          await tester.tap(finder);
          await tester.pump(const Duration(milliseconds: 650));
        }

        if (item.title == 'MP4') {
          expect((await db.resumePoint(item.id)).inMilliseconds, greaterThanOrEqualTo(1000));
          await tapKey('fullscreen');
          await tester.pump(const Duration(seconds: 1));
          expect(find.byTooltip('Quitter le plein écran'), findsOneWidget);
          await tapKey('fullscreen');
          await tester.pump(const Duration(seconds: 1));
          expect(find.byTooltip('Plein écran'), findsOneWidget);
        }
        if (variants) {
          expect(retries, greaterThanOrEqualTo(2));
          expect(player.state.position.inSeconds, greaterThanOrEqualTo(14));
          final videos = player.state.tracks.video
              .where((v) => int.tryParse(v.id) != null)
              .toList();
          final audio = player.state.tracks.audio
              .where((t) => int.tryParse(t.id) != null)
              .toList();
          debugPrint('Max TV · ${videos.length} pistes vidéo, ${audio.length} audio');
          expect(videos.length, greaterThan(1));
          expect(audio, isNotEmpty);
          await tapKey('player-options');
          await tapKey('video-track-0');
          expect(player.state.track.video.id, videos.first.id);
          await tapKey('player-options');
          await tapKey('audio-track-0');
          expect(player.state.track.audio.id, audio.first.id);
          await player.setSubtitleTrack(
            SubtitleTrack.data(
              '1\n00:00:00,000 --> 00:01:00,000\nMax TV test\n',
              title: 'Test local',
            ),
          );
          await tester.pump(const Duration(milliseconds: 500));
          expect(player.state.track.subtitle.id, isNot('no'));
          await tapKey('player-options');
          await tapKey('subtitle-off');
          expect(player.state.track.subtitle.id, 'no');
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 500));
    }, skip: skip);
  }
}
