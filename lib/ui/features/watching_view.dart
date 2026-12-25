import 'package:material_ui/material_ui.dart';

import '../../data/catalog.dart';
import '../../domain/playback.dart';
import '../core/theme.dart';
import 'player_view.dart';

class WatchingView extends StatefulWidget {
  const WatchingView({super.key, required this.catalog, required this.gutter});
  final Catalog catalog;
  final double gutter;
  @override
  State<WatchingView> createState() => _WatchingViewState();
}

class _WatchingViewState extends State<WatchingView> {
  late Future<List<Watched>> _history = widget.catalog.recentlyWatched(limit: -1);
  void _reload() {
    if (mounted) setState(() => _history = widget.catalog.recentlyWatched(limit: -1));
  }

  Future<void> _remove(int id) async {
    try {
      await widget.catalog.savePosition(id, Duration.zero, Duration.zero);
      _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t.removeError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _history,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: TextButton(onPressed: _reload, child: Text(context.t.retryStorage)),
        );
      }
      final rows = snapshot.data;
      if (rows == null) return const Center(child: CircularProgressIndicator());
      if (rows.isEmpty) return Center(child: Text(context.t.noHistory));
      return GridView.builder(
        padding: EdgeInsets.fromLTRB(widget.gutter, 4, widget.gutter, 28),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 235,
          mainAxisExtent: 324,
          crossAxisSpacing: 16,
          mainAxisSpacing: 18,
        ),
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final row = rows[index];
          final item = row.item;
          final fallback = Image.asset(
            'assets/art/${['city', 'aurora', 'dunes'][item.id % 3]}.png',
            fit: BoxFit.cover,
          );
          return Material(
            color: context.colors.surfaceContainer,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (item.logo == null)
                        fallback
                      else
                        Image.network(
                          item.logo!,
                          fit: BoxFit.cover,
                          cacheWidth: 460,
                          errorBuilder: (_, _, _) => fallback,
                        ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xEE000000)],
                            stops: [.45, 1],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 12,
                        right: 10,
                        bottom: 12,
                        child: Text(
                          context.t.title(item.title),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => PlayerView(
                                channel: item,
                                catalog: widget.catalog,
                                onSaved: _reload,
                              ),
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.play_circle_fill_rounded,
                              size: 48,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                LinearProgressIndicator(
                  value: row.position.inMilliseconds / row.duration.inMilliseconds,
                  minHeight: 5,
                ),
                Row(
                  children: [
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${timecode(row.position)} / ${timecode(row.duration)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    IconButton(
                      tooltip: context.t.removeHistory,
                      onPressed: () => _remove(item.id),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
