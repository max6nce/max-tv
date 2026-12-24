import 'package:material_ui/material_ui.dart';

import '../../domain/channel.dart';
import '../../data/catalog.dart';
import '../core/theme.dart';
import '../library_model.dart';
import 'import_dialog.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.library});
  final LibraryModel library;

  Future<void> _remove(BuildContext context, Playlist list) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(list.xtream ? 'Supprimer le profil ?' : 'Supprimer la playlist ?'),
        content: Text(
          '« ${list.name} », ses chaînes et ses favoris seront retirés de cet appareil. Le fichier d’origine restera intact.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    try {
      await library.remove(list);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Suppression impossible.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Mes playlists',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const SizedBox(height: 12),
            for (final list in library.lists)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(list.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${list.xtream
                      ? "Xtream Codes"
                      : list.source == null
                      ? "Fichier"
                      : "URL"} · ${list.size} contenu(s)',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (list.xtream || list.source != null)
                      IconButton(
                        tooltip: 'Actualiser',
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: () => showImport(context, library, refresh: list),
                      ),
                    IconButton(
                      tooltip: 'Supprimer',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => _remove(context, list),
                    ),
                  ],
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une playlist ou un profil'),
                onPressed: () => showImport(context, library),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Apparence',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const SizedBox(height: 14),
            Material(
              color: context.colors.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (mode, label, icon) in const [
                    (ThemeMode.dark, 'Sombre', Icons.dark_mode_outlined),
                    (ThemeMode.light, 'Clair', Icons.light_mode_outlined),
                    (ThemeMode.system, 'Système', Icons.brightness_auto_outlined),
                  ])
                    ListTile(
                      key: ValueKey('theme-${mode.name}'),
                      selected: library.theme == mode,
                      leading: Icon(icon),
                      title: Text(label),
                      trailing: library.theme == mode
                          ? const Icon(Icons.check_circle_rounded)
                          : null,
                      onTap: () => library.setTheme(mode),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Confidentialité',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const SizedBox(height: 12),
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.lock_outline_rounded),
              title: Text('Catalogue chiffré sur cet appareil'),
              subtitle: Text(
                'Max TV ne collecte aucune statistique d’utilisation. Les sources de vos playlists reçoivent les demandes de contenus et de logos.',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history_rounded),
              title: const Text('Effacer les reprises de lecture'),
              onTap: () async {
                final clear = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Effacer toutes les reprises ?'),
                    content: const Text(
                      'Les positions enregistrées pour tous vos profils seront supprimées. Vos favoris seront conservés.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Annuler'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Effacer'),
                      ),
                    ],
                  ),
                );
                if (clear != true || !context.mounted) return;
                final message = ScaffoldMessenger.of(context);
                try {
                  await library.catalog.clearHistory();
                  if (context.mounted) {
                    message.showSnackBar(const SnackBar(content: Text('Reprises effacées.')));
                  }
                } catch (_) {
                  if (context.mounted) {
                    message.showSnackBar(
                      const SnackBar(content: Text('Impossible d’effacer les reprises.')),
                    );
                  }
                }
              },
            ),
            const SizedBox(height: 28),
            const Text('À propos', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
            const SizedBox(height: 14),
            const Text('Max TV  •  0.1.0 bêta 1  •  GPLv3'),
            const SizedBox(height: 8),
            Text(
              'Aucune chaîne n’est fournie. Utilisez des sources de confiance et privilégiez HTTPS.',
              style: TextStyle(height: 1.5, color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'Max TV',
                  applicationVersion: '0.1.0-beta.1',
                  applicationLegalese: 'GNU GPLv3',
                ),
                icon: const Icon(Icons.description_outlined),
                label: const Text('Licences open source'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
