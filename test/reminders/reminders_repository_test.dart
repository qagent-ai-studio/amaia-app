import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'reminders_fakes.dart';

void main() {
  late FakeAmaia amaia;
  late Database db;
  late RemindersRepository repository;

  setUp(() async {
    amaia = FakeAmaia();
    db = await openTestDatabase();
    repository = testRepository(amaia, db);
  });

  tearDown(() => db.close());

  List<Reminder> local() => repository.reminders.value ?? const [];

  Reminder byUuid(String uuid) =>
      local().firstWhere((reminder) => reminder.uuid == uuid);

  group('crear', () {
    test('con conexion queda guardado con el titulo de AMAIA', () async {
      final result = await repository.create(medication('u1'));

      expect(result.outcome, ReminderCreateOutcome.saved);
      expect(result.reminder.title, 'Tomar Losartán');
      expect(byUuid('u1').sync, ReminderSync.synced);
      expect(byUuid('u1').serverId, isNotNull);
    });

    test('sin conexion queda pendiente en el telefono', () async {
      amaia.offline = true;
      final result = await repository.create(medication('u1'));

      expect(result.outcome, ReminderCreateOutcome.queued);
      expect(byUuid('u1').sync, ReminderSync.pending);
      expect(repository.offline.value, isTrue);
    });

    test('un 500 queda pendiente para reintentar', () async {
      amaia.failNext(500, error: 'error_interno');
      final result = await repository.create(medication('u1'));
      expect(result.outcome, ReminderCreateOutcome.queued);
      expect(byUuid('u1').sync, ReminderSync.pending);
    });

    test('un 422 queda como no guardado', () async {
      amaia.failNext(422, fields: {'fecha': 'Ya pasó'});
      final result = await repository.create(appointment('u1'));
      expect(result.outcome, ReminderCreateOutcome.rejected);
      expect(byUuid('u1').sync, ReminderSync.rejected);
    });

    test('uuid_en_uso queda como no guardado', () async {
      amaia.failNext(409, error: 'uuid_en_uso');
      final result = await repository.create(medication('u1'));
      expect(result.outcome, ReminderCreateOutcome.rejected);
    });

    test('un reintento repetido no duplica', () async {
      amaia.seed(medication('u1', title: 'Tomar Losartán'), origen: 'app');
      final result = await repository.create(medication('u1'));
      expect(result.outcome, ReminderCreateOutcome.saved);
      expect(amaia.stored, hasLength(1));
      expect(local(), hasLength(1));
    });

    test('sin telefono queda pendiente sin llamar a AMAIA', () async {
      repository = testRepository(amaia, db, phone: null);
      final result = await repository.create(medication('u1'));
      expect(result.outcome, ReminderCreateOutcome.queued);
      expect(amaia.requests, isEmpty);
    });
  });

  group('sincronizar', () {
    test('trae los recordatorios de AMAIA, tambien los de la ficha', () async {
      amaia.seed(medication('w1', title: 'Tomar Aspirina'));
      amaia.seed(appointment('w2'));
      await repository.sync();

      expect(local().map((r) => r.uuid), unorderedEquals(['w1', 'w2']));
      expect(byUuid('w1').origin, ReminderOrigin.web);
      expect(repository.offline.value, isFalse);
    });

    test('reenvia los pendientes con el mismo uuid antes de listar', () async {
      amaia.offline = true;
      await repository.create(medication('u1'));
      amaia
        ..offline = false
        ..requests.clear();

      await repository.sync();

      expect(amaia.actions, ['crear', 'listar']);
      expect(amaia.requests.first['uuid'], 'u1');
      expect(byUuid('u1').sync, ReminderSync.synced);
      expect(byUuid('u1').title, 'Tomar Losartán');
    });

    test('quita los guardados que ya no vienen en la lista', () async {
      await repository.create(medication('u1'));
      amaia.stored.remove('u1');

      await repository.sync();

      expect(local(), isEmpty);
    });

    test('conserva los pendientes que AMAIA no conoce', () async {
      amaia.offline = true;
      await repository.create(medication('u1'));
      await repository.sync();

      expect(byUuid('u1').sync, ReminderSync.pending);
    });

    test('conserva los no guardados', () async {
      amaia.failNext(422, fields: {'fecha': 'Ya pasó'});
      await repository.create(appointment('u1'));
      await repository.sync();

      expect(byUuid('u1').sync, ReminderSync.rejected);
      expect(amaia.actions.where((a) => a == 'crear'), hasLength(1));
    });

    test('un cambio en la ficha se ve despues de sincronizar', () async {
      await repository.create(medication('u1'));
      amaia.stored['u1']!['estado'] = 'pausado';

      await repository.sync();

      expect(byUuid('u1').isPaused, isTrue);
    });

    test('sin conexion muestra la copia local', () async {
      await repository.create(medication('u1'));
      amaia.offline = true;

      await repository.sync();

      expect(byUuid('u1').sync, ReminderSync.synced);
      expect(repository.offline.value, isTrue);
    });

    test('dos sincronizaciones simultaneas hacen una sola', () async {
      amaia.seed(medication('w1'));
      await Future.wait([repository.sync(), repository.sync()]);
      expect(amaia.actions, ['listar']);
    });
  });

  group('pausar, reanudar y borrar', () {
    setUp(() async {
      await repository.create(medication('u1'));
      amaia.requests.clear();
    });

    test('pausar y reanudar actualizan el estado', () async {
      expect(await repository.pause(byUuid('u1')), ReminderChangeOutcome.done);
      expect(byUuid('u1').isPaused, isTrue);

      expect(await repository.resume(byUuid('u1')), ReminderChangeOutcome.done);
      expect(byUuid('u1').isPaused, isFalse);
      expect(amaia.actions, ['pausar', 'reanudar']);
    });

    test('borrar lo quita de la lista', () async {
      expect(await repository.delete(byUuid('u1')), ReminderChangeOutcome.done);
      expect(local(), isEmpty);
    });

    test('sin conexion no cambia nada', () async {
      amaia.offline = true;
      expect(
          await repository.pause(byUuid('u1')), ReminderChangeOutcome.offline);
      expect(byUuid('u1').isPaused, isFalse);
      expect(
          await repository.delete(byUuid('u1')), ReminderChangeOutcome.offline);
      expect(local(), hasLength(1));
    });

    test('un conflicto vuelve a pedir la lista', () async {
      amaia.stored['u1']!['estado'] = 'pausado';
      amaia.failNext(409, error: 'conflicto');

      expect(
          await repository.pause(byUuid('u1')), ReminderChangeOutcome.conflict);
      expect(amaia.actions, ['pausar', 'listar']);
      expect(byUuid('u1').isPaused, isTrue);
    });

    test('reanudar un unico vencido avisa que ya paso', () async {
      amaia.failNext(409, error: 'ya_paso');
      expect(
          await repository.resume(byUuid('u1')), ReminderChangeOutcome.expired);
    });

    test('estado_invalido sincroniza la copia desactualizada', () async {
      amaia.stored['u1']!['estado'] = 'borrado';
      amaia.failNext(409, error: 'estado_invalido');

      expect(await repository.pause(byUuid('u1')), ReminderChangeOutcome.stale);
      expect(local(), isEmpty);
    });

    test('borrar uno que ya no existe en AMAIA lo quita', () async {
      amaia.stored.remove('u1');
      expect(await repository.delete(byUuid('u1')), ReminderChangeOutcome.done);
      expect(local(), isEmpty);
    });

    test('un 500 informa la falla sin cambiar nada', () async {
      amaia.failNext(500, error: 'error_interno');
      expect(
          await repository.pause(byUuid('u1')), ReminderChangeOutcome.failed);
      expect(byUuid('u1').isPaused, isFalse);
    });

    test('borrar un pendiente es solo local', () async {
      amaia.offline = true;
      await repository.create(medication('u2'));
      amaia.offline = false;
      amaia.requests.clear();

      expect(await repository.delete(byUuid('u2')), ReminderChangeOutcome.done);
      expect(amaia.requests, isEmpty);
      expect(local().map((r) => r.uuid), ['u1']);
    });

    test('un pendiente no se puede pausar', () async {
      amaia.offline = true;
      await repository.create(medication('u2'));
      expect(
          await repository.pause(byUuid('u2')), ReminderChangeOutcome.failed);
    });
  });
}
