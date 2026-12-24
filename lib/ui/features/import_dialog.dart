import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/channel.dart';
import '../core/theme.dart';
import '../library_model.dart';

Future<void> showImport(
  BuildContext context,
  LibraryModel library, {
  bool local = false,
  bool xtream = false,
  Playlist? refresh,
}) async {
  final result = await showDialog<ImportResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _ImportDialog(library: library, local: local, xtream: xtream, refresh: refresh),
  );
  if (result == null || !context.mounted) return;
  final ignored = result.skipped > 0 ? ' · ${result.skipped} ignorée(s)' : '';
  final warning = result.guideUnavailable ? ' · Guide TV indisponible' : '';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('${result.count} contenu(s) importé(s)$ignored$warning')),
  );
}

class _ImportDialog extends StatefulWidget {
  const _ImportDialog({
    required this.library,
    required this.local,
    required this.xtream,
    this.refresh,
  });
  final LibraryModel library;
  final bool local;
  final bool xtream;
  final Playlist? refresh;
  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final name = TextEditingController();
  final url = TextEditingController();
  final server = TextEditingController();
  final username = TextEditingController();
  final password = TextEditingController();
  late int mode = widget.xtream
      ? 2
      : widget.local
      ? 1
      : 0;
  bool get local => mode == 1;
  bool get xtream => mode == 2;
  XFile? file;
  String? error;
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    url.dispose();
    server.dispose();
    username.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    try {
      final selected = await openFile(
        acceptedTypeGroups: Platform.isAndroid
            ? const []
            : const [
                XTypeGroup(label: 'Playlists', extensions: ['m3u', 'm3u8', 'M3U', 'M3U8']),
              ],
      );
      if (mounted && selected != null) {
        setState(() {
          file = selected;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => error = 'Impossible d’ouvrir le sélecteur de fichiers.');
    }
  }

  Future<void> submit() async {
    if (busy) return;
    if (local && file == null) {
      await pick();
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final list = widget.refresh;
      final result = list != null
          ? await widget.library.refreshProfile(list)
          : xtream
          ? await widget.library.connect(server.text, username.text, password.text, name.text)
          : local
          ? await widget.library.importFile(file!, name.text)
          : await widget.library.importUrl(url.text, name.text);
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e is PlaylistException ? e.message : 'Impossible d’importer cette source. Vérifiez le fichier et l’espace disponible.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.refresh;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(14),
        backgroundColor: context.colors.surfaceContainer,
        title: Text(
          list == null
              ? (xtream ? 'Connexion Xtream Codes' : 'Importer une playlist')
              : (list.xtream ? 'Actualiser le profil' : 'Actualiser la playlist'),
        ),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (list == null) ...[
                Wrap(
                  spacing: 10,
                  children: [
                    for (final (index, label, icon) in const [
                      (0, 'URL', Icons.link),
                      (1, 'Fichier', Icons.folder_outlined),
                      (2, 'Xtream Codes', Icons.person_outline),
                    ])
                      ChoiceChip(
                        label: Text(label),
                        avatar: Icon(icon, size: 18),
                        selected: index == mode,
                        onSelected: busy
                            ? null
                            : (_) => setState(() {
                                if (index != 2) {
                                  password.clear();
                                  username.clear();
                                }
                                mode = index;
                                error = null;
                              }),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (xtream) ...[
                  for (final (id, label, controller) in [
                    ('server', 'URL du serveur', server),
                    ('username', 'Nom d’utilisateur', username),
                    ('password', 'Mot de passe', password),
                  ]) ...[
                    TextField(
                      key: ValueKey('xtream-$id'),
                      controller: controller,
                      enabled: !busy,
                      autocorrect: false,
                      enableSuggestions: false,
                      enableIMEPersonalizedLearning: false,
                      obscureText: id == 'password',
                      keyboardType: id == 'server'
                          ? TextInputType.url
                          : TextInputType.visiblePassword,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: label,
                        hintText: id == 'server' ? 'https://…' : null,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    if (id != 'password') const SizedBox(height: 14),
                  ],
                ] else if (local)
                  OutlinedButton.icon(
                    key: const ValueKey('pick-file'),
                    onPressed: busy ? null : pick,
                    icon: const Icon(Icons.file_open_outlined),
                    label: Text(file?.name ?? 'Choisir un fichier M3U ou M3U8'),
                  )
                else
                  TextField(
                    key: const ValueKey('playlist-url'),
                    controller: url,
                    enableIMEPersonalizedLearning: false,
                    enabled: !busy,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL de la playlist',
                      hintText: 'https://…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                const SizedBox(height: 14),
                TextField(
                  controller: name,
                  enabled: !busy,
                  maxLength: 80,
                  decoration: InputDecoration(
                    labelText: xtream
                        ? 'Nom du profil (facultatif)'
                        : 'Nom de la liste (facultatif)',
                    border: const OutlineInputBorder(),
                  ),
                ),
                Text(
                  xtream
                      ? 'Privilégiez HTTPS. Avec HTTP, vos identifiants circulent en clair. Une reconnexion au même compte met à jour son profil.'
                      : local
                      ? 'Un fichier portant le même nom de liste actualise la liste existante.'
                      : 'L’adresse et les chaînes seront enregistrées sur cet appareil. Privilégiez HTTPS.',
                  style: TextStyle(color: context.colors.onSurfaceVariant),
                ),
              ] else
                Text(
                  'Mettre à jour « ${list.name} » depuis sa source ? Les favoris des flux conservés resteront disponibles.',
                ),
              if (busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                const Text('Import en cours…'),
              ],
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(error!, style: TextStyle(color: context.colors.error)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            key: const ValueKey('submit-import'),
            onPressed: busy ? null : submit,
            child: Text(list == null ? (xtream ? 'Se connecter' : 'Importer') : 'Actualiser'),
          ),
        ],
      ),
    );
  }
}
