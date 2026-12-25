import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show MediaKit;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'package:flutter/services.dart';

import 'ui/core/device.dart';
import 'data/catalog.dart';
import 'data/vault.dart';
import 'ui/core/theme.dart';
import 'ui/library_model.dart';
import 'ui/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  await Device.initialize();
  runApp(const MaxTvApp());
}

Future<Catalog> _open() async {
  final dir = await getApplicationSupportDirectory();
  final file = path.join(dir.path, 'max-tv.sqlite');
  final key = await catalogKey(allowCreation: Catalog.mayCreateKey(file));
  return Catalog(file, key: key);
}

class MaxTvApp extends StatefulWidget {
  const MaxTvApp({super.key, this.catalog});
  final Catalog? catalog;

  @override
  State<MaxTvApp> createState() => _MaxTvAppState();
}

class _MaxTvAppState extends State<MaxTvApp> {
  late final library = LibraryModel(widget.catalog, _open)..load();

  @override
  void dispose() {
    library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: library,
      builder: (context, _) => MaterialApp(
        title: 'Max TV',
        debugShowCheckedModeBanner: false,
        locale: library.language == 'system' ? null : Locale(library.language),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        builder: (context, child) => Shortcuts(
          shortcuts: const {
            SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.gameButtonA): ActivateIntent(),
          },
          child: FocusFrame(child: child!),
        ),
        theme: maxTheme(Brightness.light, library.accent),
        darkTheme: maxTheme(Brightness.dark, library.accent),
        themeMode: library.theme,
        home: library.initialized
            ? Shell(library: library)
            : Scaffold(
                body: Center(
                  child: library.failed
                      ? Builder(
                          builder: (context) => TextButton(
                            onPressed: library.load,
                            child: Text(context.t.retryStorage),
                          ),
                        )
                      : const CircularProgressIndicator(),
                ),
              ),
      ),
    );
  }
}
