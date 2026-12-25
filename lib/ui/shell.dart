import 'package:material_ui/material_ui.dart';

import 'core/device.dart';
import 'features/watching_view.dart';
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
  int _revision = 0;
  Section previous = Section.home;

  void select(Section next) => setState(() {
    if (next == Section.settings && section != next) previous = section;
    section = next;
  });

  void back() => select(section == Section.settings ? previous : Section.home);

  Widget _body(double gutter) {
    final model = widget.library;
    if (section == Section.watching) {
      return WatchingView(
        key: ValueKey((model.catalog.viewer, _revision)),
        catalog: model.catalog,
        gutter: gutter,
      );
    }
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
      key: ValueKey((section, model.catalog.viewer, _revision)),
      library: model,
      section: section,
      gutter: gutter,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = !Device.tv && constraints.maxWidth < 680;
        final wide =
            (constraints.maxWidth >= 1050 || Device.tv && constraints.maxWidth >= 900) &&
            MediaQuery.textScalerOf(context).scale(16) <= 21;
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
                                            context.t.local(section.label),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -.8,
                                              fontSize: mobile ? 23 : 28,
                                            ),
                                          ),
                                  ),
                                  if (!settings && widget.library.lists.isNotEmpty)
                                    IconButton(
                                      key: const ValueKey('global-search'),
                                      tooltip: context.t.globalSearch,
                                      icon: const Icon(Icons.search_rounded),
                                      onPressed: () async {
                                        await Navigator.push<void>(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder: (context) => Scaffold(
                                              appBar: AppBar(
                                                title: Text(context.t.globalSearch),
                                              ),
                                              body: SafeArea(
                                                child: CatalogView(
                                                  library: widget.library,
                                                  section: Section.home,
                                                  gutter: gutter,
                                                  searching: true,
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                        if (mounted) setState(() => _revision++);
                                      },
                                    ),
                                  if (showAdd)
                                    IconButton(
                                      key: const ValueKey('add-playlist'),
                                      tooltip: context.t.importPlaylist,
                                      onPressed: () => showImport(context, widget.library),
                                      icon: const Icon(Icons.add_circle_outline_rounded),
                                    ),
                                  if (mobile && !settings)
                                    IconButton(
                                      key: Section.settings.key,
                                      tooltip: context.t.local(Section.settings.label),
                                      onPressed: () => select(Section.settings),
                                      icon: const Icon(Icons.settings_outlined),
                                    ),
                                  if (!mobile && !settings)
                                    IconButton(
                                      tooltip: dark
                                          ? context.t.lightTheme
                                          : context.t.darkTheme,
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
