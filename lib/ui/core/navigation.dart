import 'package:material_ui/material_ui.dart';

import 'theme.dart';

enum Section {
  home('Accueil', Icons.home_outlined, Icons.home_rounded),
  live('TV en direct', Icons.live_tv_outlined, Icons.live_tv_rounded),
  films('Films', Icons.movie_outlined, Icons.movie_rounded),
  series('Séries', Icons.video_library_outlined, Icons.video_library_rounded),
  favorites('Favoris', Icons.favorite_border_rounded, Icons.favorite_rounded),
  watching('En cours de visionnage', Icons.history_rounded, Icons.history_toggle_off_rounded),
  settings('Paramètres', Icons.settings_outlined, Icons.settings_rounded);

  const Section(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  Key get key => ValueKey('nav-$name');
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/art/mark.png', width: 36, height: 36, excludeFromSemantics: true),
        if (!compact) ...[
          const SizedBox(width: 10),
          const Text(
            'Max TV',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24, letterSpacing: -1),
          ),
        ],
      ],
    );
  }
}

class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.wide,
    required this.section,
    required this.onSelect,
  });

  final bool wide;
  final Section section;
  final ValueChanged<Section> onSelect;

  Widget _item(BuildContext context, Section item, bool short) {
    final active = section == item;
    final colors = context.colors;
    final color = active ? colors.primary : colors.onSurfaceVariant;
    final icon = Icon(active ? item.selectedIcon : item.icon, size: 23, color: color);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: short ? 0 : 3),
      child: Semantics(
        selected: active,
        button: true,
        child: Material(
          color: active ? colors.primary.withValues(alpha: .13) : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            autofocus: item == Section.home,
            key: item.key,
            borderRadius: BorderRadius.circular(13),
            onTap: () => onSelect(item),
            child: wide
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        icon,
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            context.t.local(item.label),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color,
                              fontSize: 16,
                              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : Tooltip(
                    message: context.t.local(item.label),
                    child: SizedBox(height: short ? 48 : 52, child: icon),
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height < 510;
    return Container(
      width: wide ? 226 : 84,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerLow,
        border: Border(right: BorderSide(color: context.colors.outlineVariant)),
      ),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: short
                ? const EdgeInsets.symmetric(horizontal: 15, vertical: 4)
                : const EdgeInsets.fromLTRB(15, 26, 15, 18),
            sliver: SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!short)
                    Align(
                      alignment: wide ? const Alignment(-.55, 0) : Alignment.center,
                      child: Brand(compact: !wide),
                    ),
                  if (!short) const SizedBox(height: 38),
                  for (final item in Section.values.take(Section.settings.index))
                    _item(context, item, short),
                  const Spacer(),
                  Divider(height: short ? 6 : 32),
                  _item(context, Section.settings, short),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MobileMenu extends StatelessWidget {
  const MobileMenu({super.key, required this.section, required this.onSelect});

  final Section section;
  final ValueChanged<Section> onSelect;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      height: 72,
      selectedIndex: section.index,
      onDestinationSelected: (index) => onSelect(Section.values[index]),
      labelBehavior:
          MediaQuery.sizeOf(context).width < 410 ||
              MediaQuery.textScalerOf(context).scale(12) > 15
          ? NavigationDestinationLabelBehavior.alwaysHide
          : NavigationDestinationLabelBehavior.alwaysShow,
      destinations: [
        for (final item in Section.values.take(Section.settings.index))
          NavigationDestination(
            key: item.key,
            icon: Icon(item.icon),
            selectedIcon: Icon(item.selectedIcon, color: context.colors.primary),
            label: item == Section.live
                ? context.t.liveShort
                : item == Section.watching
                ? context.t.resume
                : context.t.local(item.label),
            tooltip: context.t.local(item.label),
          ),
      ],
    );
  }
}
