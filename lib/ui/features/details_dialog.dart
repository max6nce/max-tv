import 'package:material_ui/material_ui.dart';

import '../../domain/channel.dart';
import '../core/theme.dart';

Future<void> showDetails(BuildContext context, Channel item, VoidCallback play) async {
  final meta = <String, String>{
    'Playlist': item.playlist,
    for (final p in item.programmes)
      if (p.end.isAfter(DateTime.now()))
        p.start.isAfter(DateTime.now()) ? context.t.nextProgram : context.t.resume:
            '${p.time}   ${p.title}${p.description.isEmpty ? "" : "\n${p.description}"}',
    context.t.section: context.t.local(item.category.label),
    context.t.group: context.t.local(item.group),
    for (final (key, label) in [
      ('year', context.t.year),
      ('genre', 'Genre'),
      ('rating', context.t.rating),
      ('director', context.t.director),
      ('cast', context.t.cast),
      ('plot', context.t.summary),
      ('releaseDate', context.t.releaseDate),
      ('tvg-id', context.t.tvId),
      ('tvg-name', context.t.tvName),
      ('tvg-country', context.t.country),
      ('tvg-language', context.t.language),
      ('tvg-shift', context.t.shift),
      ('catchup', context.t.replay),
      ('tvg-rec', context.t.recording),
      ('tvg-chno', context.t.number),
      ('tvg-type', 'Type'),
    ])
      if (item.attributes[key] != null) label: item.attributes[key]!,
    if ((double.tryParse(item.attributes['duration'] ?? '') ?? 0) > 0)
      context.t.duration: '${item.attributes['duration']} s',
  };
  final start = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: context.colors.surfaceContainer,
      title: Text(context.t.title(item.title)),
      scrollable: true,
      content: SizedBox(
        width: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in meta.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${entry.key}   ',
                        style: TextStyle(color: context.colors.onSurfaceVariant),
                      ),
                      TextSpan(
                        text: entry.value,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t.close)),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(item.isShow ? context.t.seasons : context.t.play),
        ),
      ],
    ),
  );
  if (start == true && context.mounted) play();
}
