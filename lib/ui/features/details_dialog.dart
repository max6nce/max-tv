import 'package:material_ui/material_ui.dart';

import '../../domain/channel.dart';
import '../core/theme.dart';

Future<void> showDetails(BuildContext context, Channel item, VoidCallback play) async {
  final meta = <String, String>{
    'Playlist': item.playlist,
    for (final p in item.programmes)
      if (p.end.isAfter(DateTime.now()))
        p.start.isAfter(DateTime.now()) ? 'Ensuite' : 'En cours':
            '${p.time}   ${p.title}${p.description.isEmpty ? "" : "\n${p.description}"}',
    'Rubrique': item.category.label,
    'Catégorie': item.group,
    for (final (key, label) in const [
      ('year', 'Année'),
      ('genre', 'Genre'),
      ('rating', 'Note'),
      ('director', 'Réalisation'),
      ('cast', 'Distribution'),
      ('plot', 'Résumé'),
      ('releaseDate', 'Sortie'),
      ('tvg-id', 'Identifiant TV'),
      ('tvg-name', 'Nom TV'),
      ('tvg-country', 'Pays'),
      ('tvg-language', 'Langue'),
      ('tvg-shift', 'Décalage TV'),
      ('catchup', 'Replay'),
      ('tvg-rec', 'Enregistrement'),
      ('tvg-chno', 'Numéro'),
      ('tvg-type', 'Type'),
    ])
      if (item.attributes[key] != null) label: item.attributes[key]!,
    if ((double.tryParse(item.attributes['duration'] ?? '') ?? 0) > 0)
      'Durée': '${item.attributes['duration']} s',
  };
  final start = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: context.colors.surfaceContainer,
      title: Text(item.title),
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
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, true),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(item.isShow ? 'Voir les saisons' : 'Lire'),
        ),
      ],
    ),
  );
  if (start == true && context.mounted) play();
}
