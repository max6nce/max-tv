import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import '../core/theme.dart';

String videoLabel(VideoTrack video, int index) {
  final height = video.h;
  final bitrate = video.bitrate;
  return [
    if (height != null && height > 0) '${height}p' else 'Vidéo $index',
    if (bitrate != null && bitrate > 0) '${(bitrate / 1000).round()} kbit/s',
    if (video.codec != null) video.codec!.toUpperCase(),
  ].join('  ·  ');
}

String _name(String? language, String? title, int index) {
  final labels = [
    language,
    title,
  ].whereType<String>().where((s) => s.isNotEmpty && !s.contains('://') && !s.contains('='));
  return labels.isEmpty ? 'Piste $index' : labels.join('  ·  ');
}

Future<void> _externalSubtitle(Player player) async {
  final file = await openFile(
    acceptedTypeGroups: Platform.isAndroid
        ? const []
        : const [
            XTypeGroup(label: 'Sous-titres', extensions: ['srt', 'vtt']),
          ],
  );
  if (file == null) return;
  if (!RegExp(r'\.(srt|vtt)$', caseSensitive: false).hasMatch(file.name) ||
      await file.length() > 2 * 1024 * 1024) {
    throw const FormatException();
  }
  final text = utf8.decode(await file.readAsBytes());
  if (!text.contains('-->')) throw const FormatException();
  await player.setSubtitleTrack(SubtitleTrack.data(text, title: 'Fichier local'));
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
            title: const Text(
              'Options de lecture',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            trailing: IconButton(
              tooltip: 'Fermer',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close),
            ),
          ),
          ListTile(
            leading: Icon(cover ? Icons.fit_screen_rounded : Icons.crop_free_rounded),
            title: Text(cover ? 'Ajuster à l’écran' : 'Remplir l’écran'),
            onTap: () {
              Navigator.pop(context);
              onFit();
            },
          ),
          if (state.duration > Duration.zero)
            ListTile(
              leading: const Icon(Icons.replay_rounded),
              title: const Text('Reprendre au début'),
              onTap: () => Navigator.pop(context, () => player.seek(Duration.zero)),
            ),
          heading('Qualité vidéo'),
          choice(
            'video-auto',
            'Automatique',
            state.track.video.id == 'auto',
            () => player.setVideoTrack(VideoTrack.auto()),
          ),
          for (final (i, video) in videos.indexed)
            choice(
              'video-track-$i',
              videoLabel(video, i + 1),
              state.track.video.id == video.id,
              () => player.setVideoTrack(video),
            ),
          if (videos.isEmpty && state.height != null)
            ListTile(title: Text('Image reçue · ${state.height}p')),
          heading('Piste audio'),
          choice(
            'audio-auto',
            'Automatique',
            state.track.audio.id == 'auto',
            () => player.setAudioTrack(AudioTrack.auto()),
          ),
          for (final (i, audio) in audios.indexed)
            choice(
              'audio-track-$i',
              _name(audio.language, audio.title, i + 1),
              state.track.audio.id == audio.id,
              () => player.setAudioTrack(audio),
            ),
          if (audios.isEmpty) const ListTile(title: Text('Aucune piste audio détectée')),
          heading('Sous-titres'),
          choice(
            'subtitle-off',
            'Désactivés',
            state.track.subtitle.id == 'no',
            () => player.setSubtitleTrack(SubtitleTrack.no()),
          ),
          for (final (i, subtitle) in subtitles.indexed)
            choice(
              'subtitle-track-$i',
              _name(subtitle.language, subtitle.title, i + 1),
              state.track.subtitle.id == subtitle.id,
              () => player.setSubtitleTrack(subtitle),
            ),
          ListTile(
            leading: const Icon(Icons.subtitles_outlined),
            title: const Text('Charger un fichier SRT ou VTT'),
            subtitle: const Text('UTF-8 · 2 Mio maximum'),
            onTap: () => Navigator.pop(context, () => _externalSubtitle(player)),
          ),
        ],
      ),
    );
  }
}
