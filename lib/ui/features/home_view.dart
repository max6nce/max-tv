import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../library_model.dart';
import 'import_dialog.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.library});
  final LibraryModel library;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      final compact = box.maxWidth < 610;
      final horizontal = box.maxWidth >= 820 && scale <= 1.15;
      final inset = compact ? 22.0 : 38.0;
      final actions = [
        _Source(
          key: const ValueKey('import-xtream'),
          icon: Icons.person_outline_rounded,
          title: 'Xtream Codes',
          subtitle: 'Serveur et identifiants',
          color: context.colors.primary,
          horizontal: horizontal,
          onTap: () => showImport(context, library, xtream: true),
        ),
        _Source(
          key: const ValueKey('import-url'),
          icon: Icons.link_rounded,
          title: 'Depuis une URL',
          subtitle: 'Lien M3U ou M3U8',
          color: context.colors.brightness == Brightness.dark
              ? const Color(0xFF5FD8C7)
              : const Color(0xFF007766),
          horizontal: horizontal,
          onTap: () => showImport(context, library),
        ),
        _Source(
          key: const ValueKey('import-file'),
          icon: Icons.folder_open_rounded,
          title: 'Fichier local',
          subtitle: 'Playlist sur cet appareil',
          color: context.colors.brightness == Brightness.dark
              ? const Color(0xFFC1A6FF)
              : const Color(0xFF6946A3),
          horizontal: horizontal,
          onTap: () => showImport(context, library, local: true),
        ),
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/art/japan.png',
                    fit: BoxFit.cover,
                    alignment: compact ? const Alignment(.55, -.25) : const Alignment(.6, -.36),
                    excludeFromSemantics: true,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: compact ? Alignment.bottomCenter : Alignment.centerLeft,
                        end: compact ? Alignment.topCenter : Alignment.centerRight,
                        colors: const [Color(0xF40C0B19), Color(0x9E130D21), Color(0x00140C25)],
                        stops: [0, compact ? 0.42 : 0.37, compact ? 0.91 : 0.84],
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(inset, compact ? 104 : 50, inset, inset),
                  constraints: BoxConstraints(minHeight: compact ? 254 : 316),
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xBE261D2B),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Text(
                            'MAX TV   /   BÊTA 1',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.55,
                              color: Color(0xFFFFB49D),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Ajoutez votre première source',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: compact ? 29 : 44,
                            fontWeight: FontWeight.w800,
                            height: 1.06,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Retrouvez vos chaînes, films et séries dans une seule bibliothèque.',
                          style: TextStyle(color: Color(0xFFEDE7F1), fontSize: 16, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (horizontal)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (index, action) in actions.indexed) ...[
                  if (index > 0) const SizedBox(width: 16),
                  Expanded(child: action),
                ],
              ],
            )
          else
            for (final action in actions)
              Padding(padding: const EdgeInsets.only(bottom: 10), child: action),
          Padding(
            padding: EdgeInsets.only(top: horizontal ? 22 : 8, bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: context.colors.onSurfaceVariant,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Max TV ne fournit aucune chaîne. Importez uniquement les contenus que vous êtes autorisé à regarder.',
                    style: TextStyle(color: context.colors.onSurfaceVariant, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _Source extends StatelessWidget {
  const _Source({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.horizontal,
    required this.onTap,
  });
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final bool horizontal;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color, size: 25),
    );
    final arrow = Icon(
      Icons.arrow_forward_rounded,
      color: context.colors.onSurfaceVariant,
      size: 21,
    );
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: horizontal ? 19 : 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: horizontal ? 14 : 13,
            color: context.colors.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      child: Material(
        color: context.colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: context.colors.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: color.withValues(alpha: .08),
          child: Padding(
            padding: EdgeInsets.all(horizontal ? 20 : 14),
            child: horizontal
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [mark, const Spacer(), arrow]),
                      const SizedBox(height: 18),
                      labels,
                    ],
                  )
                : Row(
                    children: [
                      mark,
                      const SizedBox(width: 12),
                      Expanded(child: labels),
                      arrow,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
