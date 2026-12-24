import 'package:sqlite3/sqlite3.dart';
import 'package:xml/xml.dart';
import 'package:xml/xml_events.dart';

import '../domain/channel.dart';

final _stamp = RegExp(
  r'^(\d{4})(\d\d)(\d\d)(\d\d)(\d\d)(\d\d)?\s*(?:Z|UTC|GMT|([+-])(\d\d):?(\d\d))?$',
);

/// XMLTV times are UTC unless the source specifies an offset.
DateTime? xmltvTime(String? input) {
  final m = _stamp.firstMatch(input?.trim() ?? '');
  if (m == null) return null;
  int n(int index) => int.parse(m[index] ?? '0');
  final date = DateTime.utc(n(1), n(2), n(3), n(4), n(5), n(6));
  if (date.month != n(2) ||
      date.day != n(3) ||
      n(4) > 23 ||
      n(5) > 59 ||
      n(6) > 59 ||
      n(8) > 23 ||
      n(9) > 59) {
    return null;
  }
  final minutes = (m[7] == '-' ? -1 : 1) * (n(8) * 60 + n(9));
  return date.subtract(Duration(minutes: minutes));
}

/// Decode only programme subtrees, without materialising a complete XMLTV DOM.
Future<bool> stageGuide(Database db, Stream<List<int>> data, Set<String> ids) async {
  db.execute('''CREATE TEMP TABLE schedule(
    epg TEXT, start INTEGER, stop INTEGER, title TEXT, description TEXT,
    PRIMARY KEY(epg,start)) WITHOUT ROWID''');
  final insert = db.prepare('INSERT OR REPLACE INTO schedule VALUES(?,?,?,?,?)');
  final now = DateTime.now().toUtc();
  final limit = now.add(const Duration(days: 7));
  var count = 0;
  try {
    final batches = data
        .toXmlEvents()
        .selectSubtreeEvents((event) => event.name == 'programme')
        .toXmlNodes();
    await for (final batch in batches) {
      for (final node in batch.whereType<XmlElement>()) {
        final epg = node.getAttribute('channel')?.trim();
        if (epg == null || !ids.contains(epg)) continue;
        final start = xmltvTime(node.getAttribute('start'));
        final stop = xmltvTime(node.getAttribute('stop'));
        if (start == null ||
            start.isAfter(limit) ||
            (stop != null && (!stop.isAfter(start) || !stop.isAfter(now)))) {
          continue;
        }
        if (stop == null && now.difference(start).inHours >= 12) continue;
        final title = node.getElement('title')?.innerText.trim() ?? '';
        if (title.isEmpty) continue;
        if (++count > 300000) throw const PlaylistException('Guide trop volumineux.');
        insert.execute([
          epg,
          start.millisecondsSinceEpoch,
          stop?.millisecondsSinceEpoch,
          title,
          node.getElement('desc')?.innerText.trim() ?? '',
        ]);
      }
    }
    return count > 0;
  } finally {
    insert.close();
  }
}

void saveGuide(Database db, int id) {
  db.execute('DELETE FROM guide WHERE playlist=?', [id]);
  // Where no stop is supplied, use the next programme as the boundary.
  db.execute(
    '''INSERT INTO guide(playlist,epg,start,stop,title,description)
    SELECT ?,epg,start,coalesce(stop,lead(start) OVER (PARTITION BY epg ORDER BY start),
      start+7200000), title,description FROM schedule''',
    [id],
  );
}

/// One round trip per page, with two indexed timestamp lookups per channel.
Map<int, List<Programme>> guideBatch(
  Database db,
  Map<int, (int, String)> requests,
  DateTime now,
) {
  if (requests.isEmpty) return const {};
  final time = now.millisecondsSinceEpoch;
  final args = <Object>[];
  for (final entry in requests.entries) {
    args.addAll([entry.key, entry.value.$1, entry.value.$2]);
  }
  final slots = List.filled(requests.length, '(?,?,?)').join(',');
  final rows = db.select(
    '''
    WITH wanted(id,playlist,epg) AS (VALUES $slots)
    SELECT w.id,g.start,g.stop,g.title,g.description FROM wanted w
    JOIN guide g ON g.playlist=w.playlist AND g.epg=w.epg
      AND g.start IN (
        (SELECT start FROM guide WHERE playlist=w.playlist AND epg=w.epg
          AND start<=? AND stop>? ORDER BY start DESC LIMIT 1),
        (SELECT start FROM guide WHERE playlist=w.playlist AND epg=w.epg
          AND start>? ORDER BY start LIMIT 1))
    ORDER BY w.id,g.start''',
    [...args, time, time, time],
  );
  final result = <int, List<Programme>>{};
  for (final row in rows) {
    (result[row['id'] as int] ??= []).add(
      Programme(
        DateTime.fromMillisecondsSinceEpoch(row['start'] as int, isUtc: true),
        DateTime.fromMillisecondsSinceEpoch(row['stop'] as int, isUtc: true),
        row['title'] as String,
        row['description'] as String,
      ),
    );
  }
  return result;
}
