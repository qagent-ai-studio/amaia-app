import 'package:amaia/services/alive/alive_ble_state.dart';
import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:flutter_test/flutter_test.dart';

import 'alive_fakes.dart';

void main() {
  test('battery_device sale de ble_battery', () async {
    final harness = AliveHarness(values: {
      ...connectedValues(),
      AliveKeys.bleBattery: 42,
    });
    await (await harness.build()).send(AliveTrigger.immediate);
    expect(harness.bodies.single['battery_device'], 42);
    expect((harness.bodies.single['ble'] as Map)['battery'], 42);
  });

  test('al desvincular, la señal queda igual al contrato sin botón', () async {
    final harness = AliveHarness(values: {
      ...connectedValues(),
      AliveKeys.bleDisconnectPending: true,
      AliveKeys.bleDisconnectedSince: 1,
    });
    final service = await harness.build();
    await clearBleState('AA:BB:CC:DD:EE:FF', harness.prefs);
    await service.send(AliveTrigger.immediate);
    expect(harness.bodies.single, fixture('no_button'));
    expect(harness.prefs.getBool(AliveKeys.bleDisconnectPending), isNull);
  });

  test('desvincular otro botón no borra el estado del actual', () async {
    final harness = AliveHarness();
    await harness.build();
    await clearBleState('11:22:33:44:55:66', harness.prefs);
    expect(harness.prefs.getBool(AliveKeys.blePaired), isTrue);
    expect(harness.prefs.getInt(AliveKeys.bleBattery), 85);
  });

  test('vincular guarda paired y mac', () async {
    final harness = AliveHarness(values: baseValues());
    await harness.build();
    await recordBlePaired('AA:BB:CC:DD:EE:FF', preferences: harness.prefs);
    expect(harness.prefs.getBool(AliveKeys.blePaired), isTrue);
    expect(harness.prefs.getString(AliveKeys.bleMac), 'AA:BB:CC:DD:EE:FF');
    expect(harness.prefs.getBool(AliveKeys.bleConnected), isTrue);
    expect(harness.prefs.getInt(AliveKeys.bleConnectedRecordedAt), isNotNull);
    expect(harness.prefs.getInt(AliveKeys.bleDisconnectedSince), isNull);
  });

  test('vincular un botón distinto descarta los datos del anterior', () async {
    final harness = AliveHarness();
    await harness.build();
    await recordBlePaired('11:22:33:44:55:66', preferences: harness.prefs);
    expect(harness.prefs.getString(AliveKeys.bleMac), '11:22:33:44:55:66');
    expect(harness.prefs.getInt(AliveKeys.bleBattery), isNull);
    expect(harness.prefs.getInt(AliveKeys.bleLastClickAt), isNull);
    expect(harness.prefs.getBool(AliveKeys.bleConnected), isTrue);
  });

  test('volver a vincular el mismo botón conserva sus datos', () async {
    final harness = AliveHarness();
    await harness.build();
    await recordBlePaired('AA:BB:CC:DD:EE:FF', preferences: harness.prefs);
    expect(harness.prefs.getInt(AliveKeys.bleBattery), 85);
  });
}
