import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/catalog.dart';
import '../../domain/playback.dart';
import '../core/theme.dart';
import 'player_view.dart';

class ResumeRail extends StatefulWidget {
  const ResumeRail({
    super.key,
    required this.catalog,
    required this.recent,
    required this.reload,
  });
  final Catalog catalog;
  final Future<List<Watched>> recent;
  final VoidCallback reload;
  @override
  State<ResumeRail> createState() => _ResumeRailState();
}

class _ResumeRailState extends State<ResumeRail> {
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void step(int direction) {
    final position = scroll.position;
    scroll.animateTo(
      (position.pixels + direction * 300).clamp(0, position.maxScrollExtent),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: widget.recent,
    builder: (context, snapshot) {
      final items = snapshot.data;
      if (items == null || items.isEmpty) return const SizedBox.shrink();
      final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
      return LayoutBuilder(
        builder: (context, box) {
          final width = min(288.0, box.maxWidth * (items.length == 1 ? 1 : .92));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      context.t.resumeTitle,
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (items.length * (width + 12) > box.maxWidth && box.maxWidth >= 520)
                    for (final direction in [-1, 1])
                      IconButton(
                        tooltip: direction < 0 ? context.t.prev : context.t.next,
                        onPressed: () => step(direction),
                        icon: Icon(direction < 0 ? Icons.chevron_left : Icons.chevron_right),
                      ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 82 + scale * 62,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  controller: scroll,
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final entry = items[index];
                    final item = entry.item;
                    final art = const ['aurora', 'city', 'dunes'][item.id % 3];
                    return SizedBox(
                      width: width,
                      child: Material(
                        color: ink,
                        borderRadius: BorderRadius.circular(20),
                        clipBehavior: Clip.antiAlias,
                        child: Ink.image(
                          image: AssetImage('assets/art/$art.png'),
                          fit: BoxFit.cover,
                          child: Ink(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x35000000), Color(0xF40B0B14)],
                              ),
                            ),
                            child: InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => PlayerView(
                                    channel: item,
                                    catalog: widget.catalog,
                                    onSaved: widget.reload,
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: Colors.white,
                                      size: 34,
                                    ),
                                    const Spacer(),
                                    Text(
                                      context.t.title(item.title),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      '${timecode(entry.position)}  /  ${timecode(entry.duration)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    LinearProgressIndicator(
                                      borderRadius: BorderRadius.circular(8),
                                      color: coral,
                                      backgroundColor: Colors.white24,
                                      value:
                                          entry.position.inMilliseconds /
                                          entry.duration.inMilliseconds,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
            ],
          );
        },
      );
    },
  );
}
