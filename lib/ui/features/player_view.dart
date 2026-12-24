import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../../domain/channel.dart';
import '../../data/catalog.dart';
import '../core/theme.dart';
import '../../domain/playback.dart';
import 'player_options.dart';
import 'player_controls.dart';

// On Android emulators the GLES output can stay black even when mpv reports
// decoded frames. Use the Android decoder surface directly in that case.
// https://github.com/media-kit/media-kit/issues/1343
Future<VideoControllerConfiguration> _videoOutput() async {
  if (Platform.isAndroid) {
    const channel = MethodChannel('com.alexmercerind/media_kit_video');
    try {
      if (await channel.invokeMethod<bool>('Utils.IsEmulator') == true) {
        return const VideoControllerConfiguration(vo: 'mediacodec_embed', hwdec: 'mediacodec');
      }
    } on MissingPluginException {
      // Fall back to the public default if the native plugin changes.
    } on PlatformException {
      // Detection is optional on devices without the emulator helper.
    }
  }
  return const VideoControllerConfiguration();
}

class PlayerView extends StatefulWidget {
  const PlayerView({super.key, required this.channel, this.catalog, this.onSaved});
  final VoidCallback? onSaved;
  final Catalog? catalog;
  final Channel channel;
  @override
  State<PlayerView> createState() => _PlayerViewState();
}

class _PlayerViewState extends State<PlayerView> with WidgetsBindingObserver {
  Player? _player;
  VideoController? _controller;
  final _events = <StreamSubscription<dynamic>>[];
  final _recovery = Recovery();
  final _theme = maxTheme(Brightness.dark);
  Timer? _timeout, _retry, _hide, _watchError, _stable, _checkpoint;
  bool _ready = false,
      _failed = false,
      _controls = true,
      _cover = false,
      _full = false,
      _menu = false;
  bool _paused = false;
  Duration _last = Duration.zero;
  Duration _resume = Duration.zero;
  Duration _duration = Duration.zero;
  Future<void> _writes = Future.value();
  bool get _vod => widget.channel.category != Category.live;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  Future<void> _load() async {
    if (_vod && widget.catalog != null) {
      try {
        _resume = await widget.catalog!.resumePoint(widget.channel.id);
      } catch (_) {
        // Playback is still possible if history is temporarily unavailable.
      }
    }
    if (mounted) _start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _save();
  }

  void _save({bool complete = false}) {
    final player = _player;
    final db = widget.catalog;
    if (!_vod || db == null || !_ready || player == null) return;
    if (player.state.duration > Duration.zero) _duration = player.state.duration;
    if (_duration <= Duration.zero) return;
    final pos = complete ? Duration.zero : player.state.position;
    if (!complete && pos == Duration.zero && !player.state.completed) return;
    _resume = pos;
    final id = widget.channel.id;
    final duration = _duration;
    _writes = _writes.then((_) => db.savePosition(id, pos, duration)).catchError((Object _) {
      if (mounted) _notice('La position de lecture n’a pas pu être enregistrée.');
    });
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _armTimeout(Player player) {
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 20), () => _fail(player));
  }

  void _show() {
    if (!mounted) return;
    if (!_controls) setState(() => _controls = true);
    _hide?.cancel();
    if (_ready && !_menu && !_paused) {
      _hide = Timer(const Duration(seconds: 5), () {
        if (mounted && _player?.state.playing == true) setState(() => _controls = false);
      });
    }
  }

  Future<void> _fullscreen() async {
    _show();
    final enter = !_full;
    setState(() => _full = enter);
    if (enter) {
      await defaultEnterNativeFullscreen();
      if (!mounted || !_full) await defaultExitNativeFullscreen();
    } else {
      await defaultExitNativeFullscreen();
    }
  }

  void _toggle() {
    final player = _player;
    if (player == null || !_ready) return;
    _paused = player.state.playing;
    if (_paused) {
      _timeout?.cancel();
      _watchError?.cancel();
      _save();
    } else {
      _armTimeout(player);
    }
    _show();
    player.playOrPause();
  }

  Future<void> _options() async {
    final current = _player;
    if (current == null || _menu) return;
    _menu = true;
    _show();
    try {
      final select = await showModalBottomSheet<Future<void> Function()>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        showDragHandle: true,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .83,
          maxWidth: 560,
        ),
        builder: (_) => PlayerOptions(
          player: current,
          cover: _cover,
          onFit: () => setState(() => _cover = !_cover),
        ),
      );
      if (mounted && current == _player && select != null) await select();
    } catch (_) {
      if (mounted) _notice('Cette option ou ce fichier est indisponible.');
    } finally {
      _menu = false;
      _show();
    }
  }

  // Native diagnostics can contain playback URLs. Suppress Dart backend
  // prints in this operation and its asynchronous callbacks.
  Future<void> _start() =>
      runZoned(_open, zoneSpecification: ZoneSpecification(print: (_, _, _, _) {}));

  Future<void> _open() async {
    Player? attempt;
    try {
      final output = await _videoOutput();
      if (!mounted) return;
      final player = Player(
        configuration: const PlayerConfiguration(
          title: 'Max TV',
          logLevel: MPVLogLevel.error,
          protocolWhitelist: ['http', 'https', 'tcp', 'tls', 'crypto'],
        ),
      );
      attempt = _player = player;
      final controller = VideoController(player, configuration: output);
      setState(() => _controller = controller);
      void suspect() {
        if (!mounted || _paused || player != _player || _watchError?.isActive == true) return;
        // A rendition can fail while another one continues normally.
        _watchError = Timer(const Duration(seconds: 3), () => _fail(player));
      }

      _events.add(player.stream.error.listen((_) => suspect()));
      _events.add(
        player.stream.buffering.listen((_) {
          if (mounted && _ready && player == _player) setState(() {});
        }),
      );
      _events.add(
        player.stream.completed.listen((done) {
          if (!done || player != _player) return;
          if (!_ready || (!_vod && player.state.duration == Duration.zero)) {
            suspect();
            return;
          }
          _timeout?.cancel();
          _watchError?.cancel();
          _save(complete: true);
          _show();
        }),
      );
      _events.add(
        player.stream.position.listen((position) {
          if (!_ready ||
              player != _player ||
              _paused ||
              player.state.buffering ||
              !player.state.playing) {
            return;
          }
          if (position == _last) return;
          _last = position;
          _watchError?.cancel();
          _armTimeout(player);
        }),
      );
      _armTimeout(player);
      final item = widget.channel;
      final url = item.url.startsWith('xtream:')
          ? await widget.catalog!.streamUrl(item)
          : item.url;
      if (!mounted || _player != player) return;
      // Start at the saved timestamp during demuxing. Seeking immediately
      // after the first frame can discard the initial Android decoder surface.
      final start = _vod && _resume >= const Duration(seconds: 1) ? _resume : null;
      await player.open(Media(url, httpHeaders: item.headers, start: start));
      await controller.waitUntilFirstFrameRendered;
      if (!mounted || _player != player) return;
      _watchError?.cancel();
      _armTimeout(player);
      _stable = Timer(const Duration(seconds: 30), _recovery.reset);
      if (_vod) {
        _checkpoint = Timer.periodic(const Duration(seconds: 10), (_) {
          if (player.state.playing && !player.state.buffering) _save();
        });
      }
      setState(() => _ready = true);
      _show();
    } catch (_) {
      if (mounted && attempt == _player) _fail(attempt);
    }
  }

  void _fail(Player? player) {
    if (!mounted || player != _player || _failed || _retry?.isActive == true) return;
    _save();
    _release();
    final delay = _recovery.next();
    setState(() {
      _controls = true;
      _ready = false;
      _failed = delay == null;
      _paused = false;
    });
    if (delay != null) {
      _retry = Timer(delay, () {
        if (mounted) _start();
      });
    }
  }

  void _release() {
    for (final timer in [_timeout, _watchError, _hide, _retry, _stable, _checkpoint]) {
      timer?.cancel();
    }
    for (final sub in _events) {
      unawaited(sub.cancel());
    }
    _events.clear();
    final player = _player;
    _player = null;
    _controller = null;
    if (player != null) unawaited(player.dispose());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _save();
    _release();
    final notify = widget.onSaved;
    if (_vod && notify != null) unawaited(_writes.whenComplete(notify));
    if (_full) unawaited(defaultExitNativeFullscreen());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    final retrying = !_failed && !_ready && _recovery.attempts > 0;
    return PopScope(
      canPop: !_full,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _full) _fullscreen();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.space): _toggle,
          const SingleActivator(LogicalKeyboardKey.keyF): _fullscreen,
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (_full) {
              _fullscreen();
            } else {
              Navigator.maybePop(context);
            }
          },
        },
        child: Focus(
          autofocus: true,
          child: Theme(
            data: _theme,
            child: Scaffold(
              backgroundColor: Colors.black,
              body: MouseRegion(
                onHover: (_) => _show(),
                child: Listener(
                  onPointerDown: (_) {
                    if (_controls) _show();
                  },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_controller != null)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (_controls) {
                              setState(() => _controls = false);
                            } else {
                              _show();
                            }
                          },
                          onDoubleTap: _fullscreen,
                          child: Video(
                            controller: _controller!,
                            controls: null,
                            fit: _cover ? BoxFit.cover : BoxFit.contain,
                            subtitleViewConfiguration: SubtitleViewConfiguration(
                              padding: EdgeInsets.fromLTRB(16, 0, 16, _controls ? 116 : 22),
                            ),
                          ),
                        ),
                      if (!_failed && (!_ready || player?.state.buffering == true))
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(color: coral),
                              if (retrying) ...[
                                const SizedBox(height: 16),
                                Text(
                                  'Reconnexion · ${_recovery.attempts}/${Recovery.delays.length}',
                                ),
                              ],
                            ],
                          ),
                        ),
                      if (_failed)
                        Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 66, 20, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.tv_off_rounded, size: 46, color: coral),
                                const SizedBox(height: 12),
                                const Text(
                                  'Flux indisponible',
                                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                ),
                                const Text(
                                  'Vérifiez votre connexion ou essayez une autre chaîne.',
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 20),
                                FilledButton.icon(
                                  onPressed: () {
                                    _recovery.reset();
                                    setState(() => _failed = false);
                                    _start();
                                  },
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Réessayer'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (_controls || !_ready || _failed)
                        Align(
                          alignment: Alignment.topCenter,
                          child: ColoredBox(
                            color: Colors.black54,
                            child: SafeArea(
                              bottom: false,
                              child: Row(
                                children: [
                                  BackButton(
                                    color: Colors.white,
                                    onPressed: () {
                                      if (_full) {
                                        _fullscreen();
                                      } else {
                                        Navigator.maybePop(context);
                                      }
                                    },
                                  ),
                                  Expanded(
                                    child: Text(
                                      widget.channel.title,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 18,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                  if (player != null && _ready)
                                    StreamBuilder<int?>(
                                      stream: player.stream.height,
                                      initialData: player.state.height,
                                      builder: (context, snapshot) => snapshot.data == null
                                          ? const SizedBox.shrink()
                                          : Text(
                                              '${snapshot.data}p',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.white70,
                                              ),
                                            ),
                                    ),
                                  const SizedBox(width: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      if (_controls && player != null && _ready)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: SafeArea(
                            top: false,
                            child: PlayerControls(
                              player: player,
                              fullscreen: _full,
                              onFullscreen: _fullscreen,
                              onOptions: _options,
                              onPlay: _toggle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
