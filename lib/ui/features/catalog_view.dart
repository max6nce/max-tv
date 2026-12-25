import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/catalog.dart';
import '../../domain/channel.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../core/tiles.dart';
import '../library_model.dart';
import 'resume_rail.dart';

class CatalogView extends StatefulWidget {
  const CatalogView({
    super.key,
    required this.library,
    required this.section,
    this.searching = false,
    required this.gutter,
  });
  final LibraryModel library;
  final Section section;
  final bool searching;
  final double gutter;
  @override
  State<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends State<CatalogView> {
  final _items = <Channel>[];
  final _saved = <int, bool>{};
  final _scroll = ScrollController();
  final _search = TextEditingController();
  late List<Playlist> _lists;
  Timer? _debounce;
  Timer? _guide;
  bool _updatingGuide = false;
  int _firstVisible = 0, _endVisible = 0;
  Timer? _stopped;
  Future<List<Watched>>? _recent;

  void _readHistory() {
    if (!mounted || widget.searching || widget.section != Section.home || _lists.isEmpty) {
      return;
    }
    final recent = widget.library.catalog.recentlyWatched(playlist: _source?.id);
    setState(() {
      _recent = recent;
    });
  }

  Future<void> _updateGuide() async {
    if (_updatingGuide ||
        _busy ||
        _items.isEmpty ||
        !mounted ||
        _firstVisible >= _items.length) {
      return;
    }
    final version = _revision;
    final now = DateTime.now();
    final start = _firstVisible;
    final end = min(_endVisible, _items.length);
    if (start >= end) return;
    final visible = _items
        .getRange(start, end)
        .where((item) => item.programmes.isNotEmpty)
        .toList();
    if (visible.isEmpty) return;
    final expired = visible
        .where(
          (item) =>
              item.programmes.any((p) => !p.end.isAfter(now)) ||
              (item.programmes.length == 1 && !item.programmes.first.start.isAfter(now)),
        )
        .toList();
    if (expired.isEmpty) {
      setState(() {});
      return;
    }
    _updatingGuide = true;
    try {
      final rows = await widget.library.catalog.refreshGuide([
        for (final item in expired) item.id,
      ]);
      if (!mounted || version != _revision) return;
      final updated = {for (final row in rows) row.id: row};
      setState(() {
        for (var i = start; i < min(end, _items.length); i++) {
          _items[i] = updated[_items[i].id] ?? _items[i];
        }
      });
    } catch (_) {
      // Keep the previous schedule when the local store is busy.
    } finally {
      _updatingGuide = false;
    }
  }

  void _onScroll() {
    _checkPage();
    _stopped?.cancel();
    _stopped = Timer(const Duration(milliseconds: 200), _updateGuide);
  }

  int _revision = 0;
  bool _busy = false;
  bool _more = true;
  bool _failed = false;
  String? _group;
  Playlist? _source;
  ChannelFilter get _filter => (
    group: _group,
    playlist: _source?.id,
    favorites: widget.section == Section.favorites,
    query: _search.text.trim(),
    category: switch (widget.section) {
      Section.live => Category.live,
      Section.films => Category.film,
      Section.series => Category.series,
      _ => null,
    },
  );

  @override
  void initState() {
    super.initState();
    _lists = widget.library.lists;
    _scroll.addListener(_onScroll);
    _readHistory();
    _guide = Timer.periodic(const Duration(minutes: 1), (_) => _updateGuide());
    _load();
  }

  @override
  void didUpdateWidget(CatalogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_lists != widget.library.lists) {
      _lists = widget.library.lists;
      _group = null;
      _source = null;
      _saved.clear();
      _readHistory();
      _reset();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    _guide?.cancel();
    _stopped?.cancel();
    _debounce?.cancel();
    super.dispose();
  }

  void _checkPage() {
    if (mounted && !_failed && _scroll.hasClients && _scroll.position.extentAfter < 360) {
      _load();
    }
  }

  void _reset() {
    _revision++;
    _busy = false;
    _more = true;
    _items.clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _load();
  }

  Future<void> _load() async {
    if (_busy || !_more) return;
    final version = _revision;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final rows = await widget.library.catalog.page(
        _filter,
        after: _items.lastOrNull?.id ?? 0,
      );
      if (!mounted || version != _revision) return;
      setState(() {
        _items.addAll(rows);
        _busy = false;
        _more = rows.length == pageSize;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkPage());
    } catch (_) {
      if (mounted && version == _revision) {
        setState(() {
          _failed = true;
          _busy = false;
        });
      }
    }
  }

  Future<void> _toggle(Channel item) async {
    final next = !(_saved[item.id] ?? item.favorite);
    try {
      await widget.library.catalog.setFavorite(item.id, next);
      if (!mounted) return;
      setState(() {
        _saved[item.id] = next;
        if (!next && _filter.favorites) _items.remove(item);
      });
      _checkPage();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t.saveError)));
      }
    }
  }

  Future<void> _choose(bool group) async {
    try {
      final labels = group
          ? await widget.library.catalog.groups(_filter)
          : _lists.map((l) => l.name).toList();
      if (!mounted) return;
      final choice = await showDialog<int>(
        context: context,
        builder: (_) => _Choices(title: group ? context.t.groups : 'Playlists', labels: labels),
      );
      if (!mounted || choice == null) return;
      if (group) {
        _group = choice == -1 ? null : labels[choice];
      } else {
        _source = choice == -1 ? null : _lists[choice];
        _readHistory();
        _group = null;
      }
      _reset();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.t.filtersError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final empty = _lists.isEmpty
        ? context.t.noList
        : _group != null || _search.text.isNotEmpty || _source != null
        ? context.t.noMatch
        : _filter.favorites
        ? context.t.noFavorites
        : context.t.noItems;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: widget.gutter),
      child: LayoutBuilder(
        builder: (context, box) {
          final columns = max(1, (box.maxWidth / 368).floor());
          final withGuide =
              _lists.any((p) => p.xtream) &&
              (_filter.category == null || _filter.category == Category.live);
          final height = withGuide ? max(122.0, 87 * scale + 36) : max(88.0, 48 * scale + 34);
          return CustomScrollView(
            controller: _scroll,
            slivers: [
              if (_recent != null && _search.text.isEmpty && _group == null)
                SliverToBoxAdapter(
                  child: ResumeRail(
                    catalog: widget.library.catalog,
                    recent: _recent!,
                    reload: _readHistory,
                  ),
                ),
              SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.searching &&
                        _lists.isNotEmpty &&
                        widget.section == Section.home)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(
                              context.t.library,
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              context.t.items(
                                _source?.size ?? _lists.fold<int>(0, (n, p) => n + p.size),
                              ),
                              style: TextStyle(color: context.colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    TextField(
                      key: const ValueKey('channel-search'),
                      controller: _search,
                      autofocus: widget.searching,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: context.t.hint,
                        filled: true,
                        fillColor: context.colors.surfaceContainer,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: context.t.clear,
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _search.clear();
                                  _debounce?.cancel();
                                  _reset();
                                },
                              ),
                      ),
                      onChanged: (_) {
                        setState(() {});
                        _debounce?.cancel();
                        _debounce = Timer(const Duration(milliseconds: 260), _reset);
                      },
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        for (final group in [true, false])
                          if (group || _lists.length > 1)
                            OutlinedButton.icon(
                              key: ValueKey(group ? 'groups' : 'playlists'),
                              onPressed: () => _choose(group),
                              icon: Icon(
                                group ? Icons.tune_rounded : Icons.playlist_play_rounded,
                              ),
                              label: Text(
                                group
                                    ? (context.t.local(_group ?? context.t.groups))
                                    : (_source?.name ?? 'Playlists'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
              if (_items.isNotEmpty)
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final stride = height + 12;
                    _firstVisible =
                        max(0, (constraints.scrollOffset / stride).floor() - 1) * columns;
                    _endVisible =
                        _firstVisible +
                        ((constraints.viewportMainAxisExtent / stride).ceil() + 3) * columns;
                    return SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: height,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return ChannelTile(
                          catalog: widget.library.catalog,
                          item: item,
                          onSaved: _readHistory,
                          saved: _saved[item.id] ?? item.favorite,
                          toggle: () => _toggle(item),
                        );
                      },
                    );
                  },
                ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 26),
                  child: Center(
                    child: _busy
                        ? const CircularProgressIndicator()
                        : _failed
                        ? TextButton(onPressed: _load, child: Text(context.t.listFailure))
                        : _items.isEmpty
                        ? Text(empty)
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Choices extends StatefulWidget {
  const _Choices({required this.title, required this.labels});
  final String title;
  final List<String> labels;
  @override
  State<_Choices> createState() => _ChoicesState();
}

class _ChoicesState extends State<_Choices> {
  String term = '';
  @override
  Widget build(BuildContext context) {
    final indices = [
      -1,
      for (final (i, label) in widget.labels.indexed)
        if (term.isEmpty || label.toLowerCase().contains(term)) i,
    ];
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 450, maxHeight: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                decoration: InputDecoration(
                  labelText: widget.title,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ),
                onChanged: (value) => setState(() => term = value.trim().toLowerCase()),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: indices.length,
                itemBuilder: (context, index) {
                  final i = indices[index];
                  return ListTile(
                    title: Text(i < 0 ? context.t.all : context.t.local(widget.labels[i])),
                    onTap: () => Navigator.pop(context, i),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
