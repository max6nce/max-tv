import 'package:material_ui/material_ui.dart';

import '../../domain/channel.dart';
import '../../data/catalog.dart';
import '../features/series_view.dart';
import '../features/details_dialog.dart';
import '../features/player_view.dart';
import 'theme.dart';

class ChannelLogo extends StatelessWidget {
  const ChannelLogo(this.item, {super.key});
  final Channel item;
  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (item.category) {
      Category.live => (Icons.live_tv_rounded, const Color(0xFF42D4BB)),
      Category.film => (Icons.movie_rounded, coral),
      Category.series => (Icons.video_library_rounded, const Color(0xFFC391FF)),
    };
    final fallback = ColoredBox(
      color: color,
      child: Icon(icon, size: 25, color: ink),
    );
    return SizedBox.square(
      dimension: 48,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: item.logo == null
            ? fallback
            : ColoredBox(
                color: Colors.white,
                child: Image.network(
                  item.logo!,
                  fit: BoxFit.contain,
                  cacheWidth: 144,
                  cacheHeight: 144,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stack) => fallback,
                ),
              ),
      ),
    );
  }
}

class ChannelTile extends StatelessWidget {
  const ChannelTile({
    super.key,
    required this.item,
    required this.catalog,
    required this.saved,
    required this.toggle,
    this.onSaved,
  });
  final Channel item;
  final bool saved;
  final Catalog catalog;
  final VoidCallback toggle;
  final VoidCallback? onSaved;
  @override
  Widget build(BuildContext context) {
    final subtitle = [
      context.t.local(item.group),
      ?item.attributes['tvg-language'],
      ?item.attributes['tvg-country'],
    ].join(' · ');
    final now = DateTime.now();
    final current = item.programmes
        .where((p) => !p.start.isAfter(now) && p.end.isAfter(now))
        .firstOrNull;
    void play() => Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => item.isShow
            ? SeriesView(show: item, catalog: catalog, onSaved: onSaved)
            : PlayerView(channel: item, catalog: catalog, onSaved: onSaved),
      ),
    );
    return Material(
      color: context.colors.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey('channel-${item.id}'),
        onTap: play,
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 4),
          child: Row(
            children: [
              ChannelLogo(item),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t.title(item.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: context.colors.onSurfaceVariant, fontSize: 13),
                    ),
                    if (current != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 6, bottom: 3),
                        child: LinearProgressIndicator(
                          color: context.colors.primary,
                          backgroundColor: context.colors.outlineVariant,
                          minHeight: 3,
                          borderRadius: BorderRadius.circular(4),
                          value:
                              now.difference(current.start).inMilliseconds /
                              current.end.difference(current.start).inMilliseconds,
                        ),
                      ),
                    for (final p in item.programmes)
                      if (p.end.isAfter(now))
                        Text(
                          p.start.isAfter(now)
                              ? '${context.t.nextProgram} · ${p.time}  ${p.title}'
                              : '${context.t.resume} · ${p.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: p.start.isAfter(now)
                                ? context.colors.onSurfaceVariant
                                : context.colors.primary,
                          ),
                        ),
                  ],
                ),
              ),
              IconButton(
                key: ValueKey('favorite-${item.id}'),
                tooltip: saved ? context.t.unfavorite : context.t.favorite,
                onPressed: toggle,
                icon: Icon(
                  saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: saved ? context.colors.primary : context.colors.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: context.t.details,
                icon: const Icon(Icons.info_outline_rounded),
                onPressed: () => showDetails(context, item, play),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
