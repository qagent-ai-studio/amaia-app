import 'package:amaia/models/alive.dart';
import 'package:amaia/services/reminders/reminders_bootstrap.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reminders_fakes.dart';

void main() {
  test('un Alive exitoso sincroniza los recordatorios', () async {
    var syncs = 0;
    await syncRemindersAfterAlive(
      Alive(status: '1', message: 'ok'),
      () async => syncs++,
    );
    expect(syncs, 1);
  });

  test('un Alive que bloquea la app no sincroniza', () async {
    var syncs = 0;
    await syncRemindersAfterAlive(
      Alive(status: '0', message: 'bloqueado'),
      () async => syncs++,
    );
    expect(syncs, 0);
  });

  test('una falla al sincronizar no interrumpe la tarea del Alive', () async {
    await expectLater(
      syncRemindersAfterAlive(
        Alive(status: '1', message: 'ok'),
        () async => throw StateError('falla'),
      ),
      completes,
    );
  });

  test('syncReminders tolera una fuente ausente o que falla', () async {
    await expectLater(syncReminders(null), completes);
    final source = FakeReminders();
    await syncReminders(source);
    expect(source.syncs, 1);
  });
}
