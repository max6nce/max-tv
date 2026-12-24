import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

import '../data/catalog.dart';
import '../data/m3u.dart';
import '../domain/channel.dart';

class LibraryModel extends ChangeNotifier {
  LibraryModel(this._catalog, this._open);
  Catalog? _catalog;
  final Future<Catalog> Function() _open;
  Catalog get catalog => _catalog!;
  List<Playlist> _lists = const [];
  List<Playlist> get lists => _lists;
  ThemeMode _theme = ThemeMode.dark;
  ThemeMode get theme => _theme;
  bool initialized = false;
  bool failed = false;
  bool _disposed = false;

  Future<void> load() async {
    failed = false;
    notifyListeners();
    try {
      _catalog ??= await _open();
      await catalog.initialize();
      _lists = await catalog.playlists();
      final saved = await catalog.appearance();
      _theme =
          ThemeMode.values.where((value) => value.name == saved).firstOrNull ?? ThemeMode.dark;
      initialized = true;
    } catch (_) {
      failed = true;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> _reload() async {
    _lists = await catalog.playlists();
    if (!_disposed) notifyListeners();
  }

  Future<ImportResult> connect(
    String server,
    String username,
    String password,
    String name,
  ) async {
    final result = await catalog.connect(
      server: server,
      username: username,
      password: password,
      name: name,
    );
    await _reload();
    return result;
  }

  Future<ImportResult> refreshProfile(Playlist profile) async {
    final result = profile.xtream
        ? await catalog.refreshProfile(profile)
        : await catalog.refreshUrl(profile.id);
    await _reload();
    return result;
  }

  Future<ImportResult> importUrl(String address, String name) async {
    final result = await catalog.importUrl(address, name: name);
    await _reload();
    return result;
  }

  Future<ImportResult> importFile(XFile file, String name) async {
    if (await file.length() > maxPlaylistBytes) {
      throw const PlaylistException('La liste dépasse 64 Mio.');
    }
    final label = name.trim().isEmpty ? path.basename(file.name) : name.trim();
    final result = await catalog.importFile(
      label,
      filePath: file.path,
      bytes: Platform.isAndroid ? await file.readAsBytes() : null,
    );
    await _reload();
    return result;
  }

  Future<void> remove(Playlist list) async {
    await catalog.remove(list.id);
    await _reload();
  }

  Future<void> _appearanceWrites = Future.value();
  void setTheme(ThemeMode mode) {
    _appearanceWrites = _appearanceWrites
        .then((_) => catalog.saveAppearance(mode.name))
        .catchError((Object _) {
          // A transient storage error should not prevent a session theme change.
        });
    _theme = mode;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
