import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import '../../domain/playback.dart';
import '../core/theme.dart';

class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
    required this.player,
    required this.fullscreen,
    required this.onFullscreen,
    required this.onOptions,
    required this.onPlay,
  });
  final Player player;
  final bool fullscreen;
  final VoidCallback onFullscreen, onOptions, onPlay;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 500;
        final tiny = box.maxWidth < 290;
        final timeline = StreamBuilder<Duration>(
          stream: player.stream.position,
          builder: (context, snapshot) {
            final total = player.state.duration;
            if (total <= Duration.zero) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 9, color: coral),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      context.t.liveBadge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            }
            final now = player.state.position.inMilliseconds.clamp(0, total.inMilliseconds);
            return Row(
              children: [
                if (!tiny)
                  Text(timecode(player.state.position), textScaler: TextScaler.noScaling),
                Expanded(
                  child: Slider(
                    value: now.toDouble(),
                    max: total.inMilliseconds.toDouble(),
                    onChanged: (v) => player.seek(Duration(milliseconds: v.round())),
                  ),
                ),
                Text(timecode(total), textScaler: TextScaler.noScaling),
              ],
            );
          },
        );
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.transparent, Color(0xD9000000), Colors.black],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(tiny ? 0 : 12, 16, tiny ? 0 : 12, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (compact) SizedBox(height: 32, child: timeline),
                SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      StreamBuilder<bool>(
                        stream: player.stream.playing,
                        initialData: player.state.playing,
                        builder: (context, snapshot) => IconButton(
                          key: const ValueKey('play-pause'),
                          autofocus: true,
                          tooltip: snapshot.data == true ? 'Pause' : context.t.playback,
                          icon: Icon(
                            snapshot.data == true
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 30,
                          ),
                          onPressed: onPlay,
                        ),
                      ),
                      if (!compact) Expanded(child: timeline) else const Spacer(),
                      if (!tiny)
                        StreamBuilder<double>(
                          stream: player.stream.volume,
                          initialData: player.state.volume,
                          builder: (context, snapshot) {
                            final mute = snapshot.data == 0;
                            return IconButton(
                              tooltip: mute ? context.t.unmute : context.t.mute,
                              onPressed: () => player.setVolume(mute ? 100 : 0),
                              icon: Icon(
                                mute ? Icons.volume_off_outlined : Icons.volume_up_outlined,
                              ),
                            );
                          },
                        ),
                      IconButton(
                        key: const ValueKey('player-options'),
                        tooltip: context.t.options,
                        onPressed: onOptions,
                        icon: const Icon(Icons.tune_rounded),
                      ),
                      IconButton(
                        key: const ValueKey('fullscreen'),
                        tooltip: fullscreen ? context.t.exitFullscreen : context.t.fullscreen,
                        onPressed: onFullscreen,
                        icon: Icon(
                          fullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
                          size: 30,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
