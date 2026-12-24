import 'package:sqlite3/sqlite3.dart';

/// External content avoids keeping a second copy of programme metadata.
/// The triggers and initial population commit together, including on upgrade.
void installSearch(Database db) {
  if (db.select("SELECT 1 FROM sqlite_master WHERE name='channel_search'").isNotEmpty) return;
  if (db
          .select("SELECT sqlite_compileoption_used('ENABLE_FTS5') AS enabled")
          .single['enabled'] !=
      1) {
    return;
  }
  db.execute('BEGIN IMMEDIATE');
  try {
    db.execute('''
      CREATE VIRTUAL TABLE channel_search USING fts5(
        search, content='channels', content_rowid='id',
        tokenize='trigram remove_diacritics 1'
      );
      INSERT INTO channel_search(channel_search) VALUES('rebuild');
      CREATE TRIGGER search_insert AFTER INSERT ON channels BEGIN
        INSERT INTO channel_search(rowid,search) VALUES(new.id,new.search);
      END;
      CREATE TRIGGER search_update AFTER UPDATE OF search ON channels WHEN new.search <> old.search BEGIN
        INSERT INTO channel_search(channel_search,rowid,search) VALUES('delete',old.id,old.search);
        INSERT INTO channel_search(rowid,search) VALUES(new.id,new.search);
      END;
      CREATE TRIGGER search_delete AFTER DELETE ON channels BEGIN
        INSERT INTO channel_search(channel_search,rowid,search) VALUES('delete',old.id,old.search);
      END;
      COMMIT;
    ''');
  } catch (_) {
    db.execute('ROLLBACK');
    rethrow;
  }
}

bool useSearchIndex(Database db, String term) =>
    term.trim().runes.length >= 3 &&
    !term.contains('\x00') &&
    db.select("SELECT 1 FROM sqlite_master WHERE name='channel_search'").isNotEmpty;

// Treat user input literally, including FTS operators and double quotes.
String searchPhrase(String query) => '"${query.trim().replaceAll('"', '""')}"';
