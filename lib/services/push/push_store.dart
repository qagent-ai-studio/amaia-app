import 'package:amaia/services/push/push_notification_item.dart';
import 'package:sqflite/sqflite.dart';

class PushStore {
  PushStore(this._database);

  final Future<Database> Function() _database;

  static Future<void> addTypeColumn(DatabaseExecutor db) async {
    await db.execute(
        "ALTER TABLE push_notifications ADD COLUMN type TEXT NOT NULL DEFAULT 'info'");
  }

  static Future<void> createTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS push_notifications(
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        sent_at INTEGER NOT NULL,
        read INTEGER NOT NULL,
        type TEXT NOT NULL DEFAULT 'info'
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS push_pending_status(
        id TEXT PRIMARY KEY,
        status TEXT NOT NULL
      )
    ''');
  }

  Future<void> saveInbox(List<PushNotificationItem> items) async {
    final db = await _database();
    await db.transaction((txn) async {
      await txn.delete('push_notifications');
      for (final item in items) {
        await txn.insert('push_notifications', item.toRow());
      }
    });
  }

  Future<List<PushNotificationItem>> loadInbox() async {
    final db = await _database();
    final rows = await db.query('push_notifications', orderBy: 'sent_at DESC');
    return rows.map(PushNotificationItem.fromRow).toList();
  }

  Future<void> markReadLocally(String id) async {
    final db = await _database();
    await db.update(
      'push_notifications',
      {'read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> addPendingRead(String id) async {
    final db = await _database();
    await db.insert(
      'push_pending_status',
      {'id': id, 'status': 'read'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<String>> pendingReads() async {
    final db = await _database();
    final rows = await db.query(
      'push_pending_status',
      where: 'status = ?',
      whereArgs: ['read'],
    );
    return rows.map((row) => row['id'] as String).toList();
  }

  Future<void> removePendingRead(String id) async {
    final db = await _database();
    await db.delete('push_pending_status', where: 'id = ?', whereArgs: [id]);
  }
}
