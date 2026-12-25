import 'package:material_ui/material_ui.dart';

import '../../domain/channel.dart';
import '../../data/catalog.dart';
import '../core/theme.dart';
import '../library_model.dart';
import 'import_dialog.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key, required this.library});
  final LibraryModel library;

  Future<void> _profile(BuildContext context, {int? id}) async {
    try {
      if (id != null) {
        await library.switchViewer(id);
        return;
      }
      var name = '';
      final result = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.t.addViewer),
          content: TextField(
            autofocus: true,
            maxLength: 40,
            decoration: InputDecoration(labelText: context.t.viewerName),
            onChanged: (v) => name = v,
            onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.t.cancel)),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, name.trim()),
              child: Text(context.t.create),
            ),
          ],
        ),
      );
      if (result != null && result.isNotEmpty && context.mounted) {
        await library.createViewer(result);
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t.retryStorage)));
      }
    }
  }

  Future<void> _remove(BuildContext context, Playlist list) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(list.xtream ? context.t.deleteAccount : context.t.deleteList),
        content: Text(context.t.confirmDelete(list.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t.cancel)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.t.remove),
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
            .showSnackBar(SnackBar(content: Text(context.t.removeError)));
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
            Text(context.t.lists, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
            const SizedBox(height: 12),
            for (final list in library.lists)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(list.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${list.xtream
                      ? "Xtream Codes"
                      : list.source == null
                      ? context.t.file
                      : "URL"} · ${context.t.items(list.size)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (list.xtream || list.source != null)
                      IconButton(
                        tooltip: context.t.refresh,
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: () => showImport(context, library, refresh: list),
                      ),
                    IconButton(
                      tooltip: context.t.remove,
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
                label: Text(context.t.addList),
                onPressed: () => showImport(context, library),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              context.t.appearance,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const SizedBox(height: 14),
            Material(
              color: context.colors.surfaceContainer,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (final (mode, label, icon) in [
                    (ThemeMode.dark, context.t.dark, Icons.dark_mode_outlined),
                    (ThemeMode.light, context.t.light, Icons.light_mode_outlined),
                    (ThemeMode.system, context.t.system, Icons.brightness_auto_outlined),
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
            Text(
              context.t.accent,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final (index, color) in accents.indexed)
                  IconButton(
                    tooltip: [
                      context.t.coral,
                      context.t.mint,
                      context.t.blue,
                      context.t.lilac,
                      context.t.amber,
                    ][index],
                    onPressed: () => library.setAccent(index),
                    icon: CircleAvatar(
                      radius: 17,
                      backgroundColor: color,
                      child: index == library.accent
                          ? const Icon(Icons.check, color: ink)
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              context.t.language,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final (key, label) in [
                  ('system', context.t.system),
                  ('fr', 'Français'),
                  ('en', 'English'),
                ])
                  ChoiceChip(
                    key: ValueKey('language-$key'),
                    label: Text(label),
                    selected: library.language == key,
                    onSelected: (_) => library.setLanguage(key),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(context.t.autoplay),
              value: library.autoplay,
              onChanged: library.setAutoplay,
            ),
            const SizedBox(height: 18),
            Text(
              context.t.viewers,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            Text(context.t.shared, style: TextStyle(color: context.colors.onSurfaceVariant)),
            for (final entry in library.viewers.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_circle_outlined),
                selected: entry.key == library.catalog.viewer,
                title: Text(entry.value.isEmpty ? context.t.mainViewer : entry.value),
                trailing: entry.key == library.catalog.viewer
                    ? const Icon(Icons.check_circle)
                    : null,
                onTap: () => _profile(context, id: entry.key),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _profile(context),
                icon: const Icon(Icons.person_add_outlined),
                label: Text(context.t.addViewer),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              context.t.privacy,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.lock_outline_rounded),
              title: Text(context.t.encrypted),
              subtitle: Text(context.t.statistics),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.history_rounded),
              title: Text(context.t.clearHistory),
              onTap: () async {
                final clear = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(context.t.confirmClear),
                    content: Text(context.t.clearInfo),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(context.t.cancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(context.t.clear),
                      ),
                    ],
                  ),
                );
                if (clear != true || !context.mounted) return;
                final message = ScaffoldMessenger.of(context);
                try {
                  await library.catalog.clearHistory();
                  if (context.mounted) {
                    message.showSnackBar(SnackBar(content: Text(context.t.cleared)));
                  }
                } catch (_) {
                  if (context.mounted) {
                    message.showSnackBar(SnackBar(content: Text(context.t.clearError)));
                  }
                }
              },
            ),
            const SizedBox(height: 28),
            Text(context.t.about, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20)),
            const SizedBox(height: 14),
            Text(context.t.version),
            const SizedBox(height: 8),
            Text(
              context.t.sources,
              style: TextStyle(height: 1.5, color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'Max TV',
                  applicationVersion: '0.2.0-beta.1',
                  applicationLegalese: 'GNU GPLv3',
                ),
                icon: const Icon(Icons.description_outlined),
                label: Text(context.t.licenses),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
