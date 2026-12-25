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
  final ignored = result.skipped > 0 ? context.t.ignored(result.skipped) : '';
  final warning = result.guideUnavailable ? context.t.guideError : '';
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('${context.t.imported(result.count)}$ignored$warning')),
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
      if (mounted) setState(() => error = context.t.pickerError);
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
          error = e is PlaylistException ? context.t.failure(e.message) : context.t.importError;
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
              ? (xtream ? context.t.login : context.t.importPlaylist)
              : (list.xtream ? context.t.refreshProfile : context.t.refreshList),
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
                    for (final (index, label, icon) in [
                      (0, 'URL', Icons.link),
                      (1, context.t.file, Icons.folder_outlined),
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
                    ('server', context.t.server, server),
                    ('username', context.t.username, username),
                    ('password', context.t.password, password),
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
                    label: Text(file?.name ?? context.t.pick),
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
                    decoration: InputDecoration(
                      labelText: context.t.address,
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
                    labelText: xtream ? context.t.profileName : context.t.listName,
                    border: const OutlineInputBorder(),
                  ),
                ),
                Text(
                  xtream
                      ? context.t.secureLogin
                      : local
                      ? context.t.replaceList
                      : context.t.secureList,
                  style: TextStyle(color: context.colors.onSurfaceVariant),
                ),
              ] else
                Text(context.t.update(list.name)),
              if (busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                Text(context.t.importing),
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
            child: Text(context.t.cancel),
          ),
          FilledButton(
            key: const ValueKey('submit-import'),
            onPressed: busy ? null : submit,
            child: Text(
              list == null
                  ? (xtream ? context.t.connect : context.t.importAction)
                  : context.t.refresh,
            ),
          ),
        ],
      ),
    );
  }
}
