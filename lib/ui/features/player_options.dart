import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import '../core/theme.dart';

String videoLabel(VideoTrack video, int index, AppLocalizations t) {
  final height = video.h;
  final bitrate = video.bitrate;
  return [
    if (height != null && height > 0) '${height}p' else '${t.video} $index',
    if (bitrate != null && bitrate > 0) '${(bitrate / 1000).round()} kbit/s',
    if (video.codec != null) video.codec!.toUpperCase(),
  ].join('  ·  ');
}

String _name(AppLocalizations t, String? language, String? title, int index) {
  final labels = [
    language,
    title,
  ].whereType<String>().where((s) => s.isNotEmpty && !s.contains('://') && !s.contains('='));
  return labels.isEmpty ? '${t.track} $index' : labels.join('  ·  ');
}

Future<void> _externalSubtitle(Player player, AppLocalizations t) async {
  final file = await openFile(
    acceptedTypeGroups: Platform.isAndroid
        ? const []
        : [
            XTypeGroup(label: t.subtitles, extensions: ['srt', 'vtt']),
          ],
  );
  if (file == null) return;
  if (!RegExp(r'\.(srt|vtt)$', caseSensitive: false).hasMatch(file.name) ||
      await file.length() > 2 * 1024 * 1024) {
    throw const FormatException();
  }
  final text = utf8.decode(await file.readAsBytes());
  if (!text.contains('-->')) throw const FormatException();
  await player.setSubtitleTrack(SubtitleTrack.data(text, title: t.localFile));
}

class PlayerOptions extends StatelessWidget {
  const PlayerOptions({
    super.key,
    required this.player,
    required this.cover,
    required this.onFit,
  });
  final Player player;
  final bool cover;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) {
    final state = player.state;
    final videos = state.tracks.video.where(
      (v) => v.id != 'auto' && v.id != 'no' && v.albumart != true,
    );
    final audios = state.tracks.audio.where((t) => t.id != 'auto' && t.id != 'no');
    final subtitles = state.tracks.subtitle.where((t) => t.id != 'auto' && t.id != 'no');
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 16, 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          color: context.colors.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    Widget choice(String key, String label, bool active, Future<void> Function() select) {
      return ListTile(
        key: ValueKey(key),
        selected: active,
        title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: active
            ? Icon(Icons.check_circle_rounded, color: context.colors.primary)
            : null,
        onTap: () => Navigator.pop(context, select),
      );
    }

    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          ListTile(
            title: Text(
              context.t.options,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            trailing: IconButton(
              tooltip: context.t.close,
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ),
          ListTile(
            leading: Icon(cover ? Icons.fit_screen_rounded : Icons.crop_free_rounded),
            title: Text(cover ? context.t.fit : context.t.cover),
            onTap: () {
              Navigator.pop(context);
              onFit();
            },
          ),
          if (state.duration > Duration.zero)
            ListTile(
              leading: const Icon(Icons.replay_rounded),
              title: Text(context.t.restart),
              onTap: () => Navigator.pop(context, () => player.seek(Duration.zero)),
            ),
          heading(context.t.quality),
          choice(
            'video-auto',
            context.t.auto,
            state.track.video.id == 'auto',
            () => player.setVideoTrack(VideoTrack.auto()),
          ),
          for (final (i, video) in videos.indexed)
            choice(
              'video-track-$i',
              videoLabel(video, i + 1, context.t),
              state.track.video.id == video.id,
              () => player.setVideoTrack(video),
            ),
          if (videos.isEmpty && state.height != null)
            ListTile(title: Text('${context.t.resolution} · ${state.height}p')),
          heading(context.t.audio),
          choice(
            'audio-auto',
            context.t.auto,
            state.track.audio.id == 'auto',
            () => player.setAudioTrack(AudioTrack.auto()),
          ),
          for (final (i, audio) in audios.indexed)
            choice(
              'audio-track-$i',
              _name(context.t, audio.language, audio.title, i + 1),
              state.track.audio.id == audio.id,
              () => player.setAudioTrack(audio),
            ),
          if (audios.isEmpty) ListTile(title: Text(context.t.noAudio)),
          heading(context.t.subtitles),
          choice(
            'subtitle-off',
            context.t.off,
            state.track.subtitle.id == 'no',
            () => player.setSubtitleTrack(SubtitleTrack.no()),
          ),
          for (final (i, subtitle) in subtitles.indexed)
            choice(
              'subtitle-track-$i',
              _name(context.t, subtitle.language, subtitle.title, i + 1),
              state.track.subtitle.id == subtitle.id,
              () => player.setSubtitleTrack(subtitle),
            ),
          ListTile(
            leading: const Icon(Icons.subtitles_outlined),
            title: Text(context.t.loadSubs),
            subtitle: Text(context.t.subLimit),
            onTap: () => Navigator.pop(context, () => _externalSubtitle(player, context.t)),
          ),
        ],
      ),
    );
  }
}
