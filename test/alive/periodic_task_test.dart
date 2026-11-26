import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/workmanagers/callback_dispatcher.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alive_fakes.dart';

void main() {
  test('envía periodic y sincroniza los recordatorios', () async {
    final harness = AliveHarness();
    var synced = 0;
    await runPeriodicAlive(await harness.build(), () async => synced++);
    expect(harness.bodies.single['trigger'], 'periodic');
    expect(synced, 1);
  });

  test('cualquier día de la semana', () async {
    final tuesday = DateTime.parse('2026-11-24T10:00:00-03:00');
    final harness = AliveHarness(now: tuesday);
    await runPeriodicAlive(await harness.build(), () async {});
    expect(harness.bodies, hasLength(1));
  });

  test('antes del intervalo no envía ni sincroniza', () async {
    final harness = AliveHarness(values: {
      ...connectedValues(),
      AliveKeys.lastSentAt: fixtureNow
          .subtract(const Duration(hours: 4))
          .millisecondsSinceEpoch,
    });
    var synced = 0;
    await runPeriodicAlive(await harness.build(), () async => synced++);
    expect(harness.bodies, isEmpty);
    expect(synced, 0);
  });

  test("con status '0' no sincroniza los recordatorios", () async {
    final harness = AliveHarness(responseBody: '{"status":"0"}');
    var synced = 0;
    await runPeriodicAlive(await harness.build(), () async => synced++);
    expect(harness.disableCount, 1);
    expect(synced, 0);
  });

  test('sin internet envía el SMS ALIVEAPP', () async {
    final harness = AliveHarness(online: false);
    await runPeriodicAlive(await harness.build(), () async {});
    expect(harness.smsCount, 1);
    expect(harness.bodies, isEmpty);
  });

  test('envía primero el ble_disconnected pendiente', () async {
    final harness = AliveHarness(values: {
      ...disconnectedValues(),
      AliveKeys.bleDisconnectPending: true,
      AliveKeys.bleDisconnectedSince: fixtureNow
          .subtract(const Duration(minutes: 30))
          .millisecondsSinceEpoch,
    });
    var synced = 0;
    await runPeriodicAlive(await harness.build(), () async => synced++);
    expect(harness.bodies.first['trigger'], 'ble_disconnected');
    expect(harness.bodies, hasLength(1));
    expect(synced, 1);
  });
}
