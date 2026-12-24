import 'package:material_ui/material_ui.dart';

import '../../data/catalog.dart';
import '../../domain/channel.dart';
import '../core/theme.dart';
import 'player_view.dart';

class SeriesView extends StatefulWidget {
  const SeriesView({super.key, required this.show, required this.catalog, this.onSaved});
  final VoidCallback? onSaved;
  final Channel show;
  final Catalog catalog;

  @override
  State<SeriesView> createState() => _SeriesViewState();
}

class _SeriesViewState extends State<SeriesView> {
  late var request = widget.catalog.episodes(widget.show);
  final saved = <int, bool>{};

  Future<void> _toggle(Channel item) async {
    final next = !(saved[item.id] ?? item.favorite);
    try {
      await widget.catalog.setFavorite(item.id, next);
      if (mounted) setState(() => saved[item.id] = next);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Favori non enregistré.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.show.title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: FutureBuilder(
              future: request,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const CircularProgressIndicator();
                }
                final data = snapshot.data;
                if (data == null) {
                  final error = snapshot.error;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error is PlaylistException ? error.message : 'Saisons indisponibles.',
                      ),
                      TextButton(
                        onPressed: () => setState(() {
                          request = widget.catalog.episodes(widget.show);
                        }),
                        child: const Text('Réessayer'),
                      ),
                    ],
                  );
                }
                final seasons = <String, List<Channel>>{};
                for (final item in data.items) {
                  (seasons[item.attributes['season']!] ??= []).add(item);
                }
                return ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    if (data.cached)
                      const Text(
                        'Serveur indisponible · Épisodes enregistrés sur cet appareil',
                      ),
                    if (widget.show.attributes['plot'] case final String plot)
                      Padding(padding: const EdgeInsets.only(bottom: 18), child: Text(plot)),
                    for (final (index, items) in seasons.values.indexed)
                      ExpansionTile(
                        initiallyExpanded: index == 0,
                        title: Text(
                          items.first.attributes['seasonName']!,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text('${items.length} épisode(s)'),
                        children: [
                          for (final item in items)
                            ListTile(
                              leading: Icon(
                                Icons.play_circle_outline_rounded,
                                color: context.colors.primary,
                              ),
                              title: Text(
                                '${item.attributes["episode"]} · ${item.attributes["episodeName"]}',
                              ),
                              subtitle: item.attributes['plot'] == null
                                  ? null
                                  : Text(
                                      item.attributes['plot']!,
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                              trailing: IconButton(
                                tooltip: (saved[item.id] ?? item.favorite)
                                    ? 'Retirer des favoris'
                                    : 'Ajouter aux favoris',
                                icon: Icon(
                                  (saved[item.id] ?? item.favorite)
                                      ? Icons.favorite
                                      : Icons.favorite_outline,
                                  color: context.colors.primary,
                                ),
                                onPressed: () => _toggle(item),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => PlayerView(
                                    channel: item,
                                    catalog: widget.catalog,
                                    onSaved: widget.onSaved,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
