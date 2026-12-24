import 'package:material_ui/material_ui.dart';

import 'core/navigation.dart';
import 'core/theme.dart';
import 'features/catalog_view.dart';
import 'features/home_view.dart';
import 'features/import_dialog.dart';
import 'features/settings_view.dart';
import 'library_model.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.library});
  final LibraryModel library;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  Section section = Section.home;
  Section previous = Section.home;

  void select(Section next) => setState(() {
    if (next == Section.settings) previous = section;
    section = next;
  });

  void back() => select(section == Section.settings ? previous : Section.home);

  Widget _body(double gutter) {
    final model = widget.library;
    if (section == Section.settings || (section == Section.home && model.lists.isEmpty)) {
      return SingleChildScrollView(
        key: ValueKey(section),
        padding: EdgeInsets.fromLTRB(gutter, 0, gutter, 32),
        child: section == Section.settings
            ? SettingsView(library: model)
            : HomeView(library: model),
      );
    }
    return CatalogView(
      key: ValueKey(section),
      library: model,
      section: section,
      gutter: gutter,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth < 680;
        final wide =
            constraints.maxWidth >= 1050 && MediaQuery.textScalerOf(context).scale(16) <= 21;
        final gutter = mobile ? 18.0 : (wide ? 36.0 : 24.0);
        final settings = section == Section.settings;
        final dark = context.colors.brightness == Brightness.dark;
        final showAdd =
            !settings && (section != Section.home || widget.library.lists.isNotEmpty);
        return PopScope(
          canPop: section == Section.home,
          onPopInvokedWithResult: (popped, _) {
            if (!popped) back();
          },
          child: Scaffold(
            bottomNavigationBar: mobile && !settings
                ? MobileMenu(section: section, onSelect: select)
                : null,
            body: SafeArea(
              child: Row(
                children: [
                  if (!mobile) SideMenu(wide: wide, section: section, onSelect: select),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1500),
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                gutter,
                                mobile ? 8 : 18,
                                gutter - 8,
                                mobile ? 10 : 18,
                              ),
                              child: Row(
                                children: [
                                  if (mobile && settings) BackButton(onPressed: back),
                                  Expanded(
                                    child: mobile && section == Section.home
                                        ? Align(
                                            alignment: Alignment.centerLeft,
                                            child: Brand(
                                              compact:
                                                  constraints.maxWidth < 320 ||
                                                  MediaQuery.textScalerOf(context).scale(24) >
                                                      33,
                                            ),
                                          )
                                        : Text(
                                            section.label,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -.8,
                                              fontSize: mobile ? 23 : 28,
                                            ),
                                          ),
                                  ),
                                  if (showAdd)
                                    IconButton(
                                      key: const ValueKey('add-playlist'),
                                      tooltip: 'Importer une playlist',
                                      onPressed: () => showImport(context, widget.library),
                                      icon: const Icon(Icons.add_circle_outline_rounded),
                                    ),
                                  if (mobile && !settings)
                                    IconButton(
                                      key: Section.settings.key,
                                      tooltip: Section.settings.label,
                                      onPressed: () => select(Section.settings),
                                      icon: const Icon(Icons.settings_outlined),
                                    ),
                                  if (!mobile && !settings)
                                    IconButton(
                                      tooltip: dark ? 'Thème clair' : 'Thème sombre',
                                      onPressed: () => widget.library.setTheme(
                                        dark ? ThemeMode.light : ThemeMode.dark,
                                      ),
                                      icon: Icon(
                                        dark
                                            ? Icons.light_mode_outlined
                                            : Icons.dark_mode_outlined,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Expanded(child: _body(gutter)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
