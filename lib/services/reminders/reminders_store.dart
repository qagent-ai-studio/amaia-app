import 'package:amaia/services/reminders/reminder.dart';
import 'package:sqflite/sqflite.dart';

class RemindersStore {
  RemindersStore(this._database);

  static const String table = 'reminders';

  final Future<Database> Function() _database;

  static Future<void> createTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $table(
        uuid TEXT PRIMARY KEY,
        server_id INTEGER,
        categoria TEXT NOT NULL,
        tipo TEXT NOT NULL,
        titulo TEXT NOT NULL,
        comentario TEXT,
        fecha TEXT,
        hora TEXT NOT NULL,
        dias TEXT NOT NULL DEFAULT '',
        estado TEXT NOT NULL,
        origen TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 0,
        sync TEXT NOT NULL
      )
    ''');
  }

  Future<List<Reminder>> load() async {
    final db = await _database();
    final rows = await db.query(table);
    return rows.map(Reminder.fromRow).toList();
  }

  Future<void> save(Reminder reminder) async {
    final db = await _database();
    await db.insert(table, reminder.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> remove(String uuid) async {
    final db = await _database();
    await db.delete(table, where: 'uuid = ?', whereArgs: [uuid]);
  }

  Future<void> replaceSynced(List<Reminder> remote) async {
    final db = await _database();
    await db.transaction((txn) async {
      final local = await txn.query(table, columns: ['uuid', 'sync']);
      final remoteUuids = remote.map((reminder) => reminder.uuid).toSet();
      for (final row in local) {
        final uuid = row['uuid'] as String;
        final synced = row['sync'] == ReminderSync.synced.value;
        if (synced && !remoteUuids.contains(uuid)) {
          await txn.delete(table, where: 'uuid = ?', whereArgs: [uuid]);
        }
      }
      for (final reminder in remote) {
        await txn.insert(table, reminder.toRow(),
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
