part of 'catalog.dart';

typedef Watched = ({Channel item, Duration position, Duration duration});

extension PlaybackCatalog on Catalog {
  Future<Duration> resumePoint(int id) => _run((db) {
    final row = db.select(
      'SELECT elapsed FROM viewer_playback WHERE viewer=$viewer AND channel=?',
      [id],
    ).firstOrNull;
    return Duration(milliseconds: row?['elapsed'] as int? ?? 0);
  });

  Future<void> savePosition(int id, Duration position, Duration duration) => _run((db) {
    final elapsed = position.inMilliseconds;
    final total = duration.inMilliseconds;
    // Keep the full timestamp until completion or explicit removal.
    if (elapsed <= 0 || total <= 0 || elapsed >= total) {
      db.execute('DELETE FROM viewer_playback WHERE viewer=$viewer AND channel=?', [id]);
      return;
    }
    db.execute(
      '''INSERT INTO viewer_playback(viewer,channel,elapsed,total,updated)
      SELECT $viewer,id,?,?,? FROM channels WHERE id=? AND kind<>'live' AND url NOT LIKE 'xtream:show:%'
      ON CONFLICT(viewer,channel) DO UPDATE SET elapsed=excluded.elapsed,total=excluded.total,updated=excluded.updated''',
      [elapsed, total, DateTime.now().microsecondsSinceEpoch, id],
    );
  });

  Future<List<Watched>> recentlyWatched({int? playlist, int limit = 12}) => _run((db) {
    final rows = db.select(
      '''SELECT c.*,$_favorite,p.name AS list_name,b.elapsed,b.total FROM viewer_playback b
      JOIN channels c ON c.id=b.channel JOIN playlists p ON c.playlist=p.id
      WHERE b.viewer=$viewer AND (? IS NULL OR c.playlist=?) AND c.kind<>'live'
      ORDER BY b.updated DESC LIMIT ?''',
      [playlist, playlist, limit],
    );
    return [
      for (final row in rows)
        (
          item: Catalog._channel(row),
          position: Duration(milliseconds: row['elapsed'] as int),
          duration: Duration(milliseconds: row['total'] as int),
        ),
    ];
  });

  Future<Channel?> nextEpisode(Channel item) => _run((db) {
    if (item.category != Category.series ||
        item.isShow ||
        db
            .select("SELECT 1 FROM preferences WHERE key='autoplay' AND value='false'")
            .isNotEmpty) {
      return null;
    }
    final pattern = RegExp(r'^(.*?)\bs(\d{1,3})\s*e(\d{1,4})\b', caseSensitive: false);
    final show = item.attributes['show'];
    final match = pattern.firstMatch(item.title);
    if (show == null && (match == null || match[1]!.trim().isEmpty)) return null;
    (int, int) order(Channel c, RegExpMatch? m) => (
      int.parse(show == null ? m![2]! : c.attributes['season']!),
      int.parse(show == null ? m![3]! : c.attributes['episode']!),
    );
    final current = order(item, match);
    bool after((int, int) a, (int, int) b) => a.$1 > b.$1 || a.$1 == b.$1 && a.$2 > b.$2;
    final condition = show == null
        ? "c.url NOT LIKE 'xtream:%' AND instr(c.search,?)=1"
        : "c.url LIKE 'xtream:series:%' AND json_extract(tags,'\$.show')=?";
    final rows = db.select(
      '''SELECT c.*, $_favorite,p.name AS list_name
      FROM channels c JOIN playlists p ON c.playlist=p.id WHERE c.playlist=? AND c.kind='series'
      AND $condition''',
      [item.playlistId, show ?? match![1]!.toLowerCase()],
    );
    Channel? next;
    (int, int)? best;
    for (final row in rows) {
      final candidate = Catalog._channel(row);
      final m = pattern.firstMatch(candidate.title);
      if (show == null &&
          (m == null || m[1]!.trim().toLowerCase() != match![1]!.trim().toLowerCase())) {
        continue;
      }
      final rank = order(candidate, m);
      if (after(rank, current) && (best == null || after(best, rank))) {
        next = candidate;
        best = rank;
      }
    }
    return next;
  });

  Future<void> clearHistory() =>
      _run((db) => db.execute('DELETE FROM viewer_playback WHERE viewer=$viewer'));
}
