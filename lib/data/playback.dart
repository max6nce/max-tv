part of 'catalog.dart';

typedef Watched = ({Channel item, Duration position, Duration duration});

extension PlaybackCatalog on Catalog {
  Future<Duration> resumePoint(int id) => _run((db) {
    final row = db.select('SELECT elapsed FROM playback WHERE channel=?', [id]).firstOrNull;
    return Duration(milliseconds: row?['elapsed'] as int? ?? 0);
  });

  Future<void> savePosition(int id, Duration position, Duration duration) => _run((db) {
    final elapsed = position.inMilliseconds;
    final total = duration.inMilliseconds;
    // Ignore introductions and closing credits. This also handles explicit reset.
    if (elapsed < 1000 || total <= 0 || elapsed >= total * .95) {
      db.execute('DELETE FROM playback WHERE channel=?', [id]);
      return;
    }
    db.execute(
      '''INSERT INTO playback(channel,elapsed,total,updated)
      SELECT id,?,?,? FROM channels WHERE id=? AND kind<>'live' AND url NOT LIKE 'xtream:show:%'
      ON CONFLICT(channel) DO UPDATE SET elapsed=excluded.elapsed,total=excluded.total,updated=excluded.updated''',
      [elapsed, total, DateTime.now().microsecondsSinceEpoch, id],
    );
  });

  Future<List<Watched>> recentlyWatched({int? playlist}) => _run((db) {
    final rows = db.select(
      '''SELECT c.*,p.name AS list_name,b.elapsed,b.total FROM playback b
      JOIN channels c ON c.id=b.channel JOIN playlists p ON c.playlist=p.id
      WHERE (? IS NULL OR c.playlist=?) AND c.kind<>'live'
      ORDER BY b.updated DESC LIMIT 12''',
      [playlist, playlist],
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

  Future<void> clearHistory() => _run((db) => db.execute('DELETE FROM playback'));
}
