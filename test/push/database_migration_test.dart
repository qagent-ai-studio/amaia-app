import 'package:amaia/db/database_helper.dart';
import 'package:amaia/services/push/push_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  Future<List<String>> tables(Database db) async {
    final rows = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY name");
    return rows.map((row) => row['name'] as String).toList();
  }

  test('una instalacion nueva crea todas las tablas', () async {
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: DatabaseHelper.version,
          singleInstance: false,
          onCreate: DatabaseHelper.onCreate,
          onUpgrade: DatabaseHelper.onUpgrade,
        ));

    expect(
        await tables(db),
        containsAll([
          'information',
          'push_notifications',
          'push_pending_status',
          'reminders',
        ]));
    await db.close();
  });

  test('la migracion desde la version 3 conserva los datos', () async {
    final path =
        '${await databaseFactoryFfi.getDatabasesPath()}/migracion_v3.db';
    await databaseFactoryFfi.deleteDatabase(path);

    final v3 = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) => db.execute(
              'CREATE TABLE information(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, value INTEGER)'),
        ));
    await v3.insert('information', {'name': 'alive', 'value': 2});
    await v3.close();

    final v4 = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: DatabaseHelper.version,
          onCreate: DatabaseHelper.onCreate,
          onUpgrade: DatabaseHelper.onUpgrade,
        ));

    expect(await v4.getVersion(), DatabaseHelper.version);
    expect(
        await tables(v4),
        containsAll(
            ['information', 'push_notifications', 'push_pending_status']));
    expect(await v4.query('information'), [
      {'id': 1, 'name': 'alive', 'value': 2},
    ]);
    await v4.close();
    await databaseFactoryFfi.deleteDatabase(path);
  });

  test('la migracion desde la version 4 agrega el tipo sin perder la bandeja',
      () async {
    final path =
        '${await databaseFactoryFfi.getDatabasesPath()}/migracion_v4.db';
    await databaseFactoryFfi.deleteDatabase(path);

    final v4 = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, _) => db.execute(
              'CREATE TABLE push_notifications(id TEXT PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL, sent_at INTEGER NOT NULL, read INTEGER NOT NULL)'),
        ));
    await v4.insert('push_notifications',
        {'id': 'a', 'title': 'T', 'body': 'B', 'sent_at': 1, 'read': 0});
    await v4.close();

    final v5 = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: DatabaseHelper.version,
          onCreate: DatabaseHelper.onCreate,
          onUpgrade: DatabaseHelper.onUpgrade,
        ));

    expect(await v5.query('push_notifications'), [
      {
        'id': 'a',
        'title': 'T',
        'body': 'B',
        'sent_at': 1,
        'read': 0,
        'type': 'info'
      },
    ]);
    await v5.close();
    await databaseFactoryFfi.deleteDatabase(path);
  });

  test('la migracion desde la version 5 agrega recordatorios sin perder datos',
      () async {
    final path =
        '${await databaseFactoryFfi.getDatabasesPath()}/migracion_v5.db';
    await databaseFactoryFfi.deleteDatabase(path);

    final v5 = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: 5,
          onCreate: (db, _) async {
            await db.execute(
                'CREATE TABLE information(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, value INTEGER)');
            await PushStore.createTables(db);
          },
        ));
    await v5.insert('information', {'name': 'alive', 'value': 2});
    await v5.close();

    final v6 = await databaseFactoryFfi.openDatabase(path,
        options: OpenDatabaseOptions(
          version: DatabaseHelper.version,
          onCreate: DatabaseHelper.onCreate,
          onUpgrade: DatabaseHelper.onUpgrade,
        ));

    expect(await v6.getVersion(), 6);
    expect(await tables(v6), contains('reminders'));
    expect(await v6.query('information'), [
      {'id': 1, 'name': 'alive', 'value': 2},
    ]);
    await v6.close();
    await databaseFactoryFfi.deleteDatabase(path);
  });
}
