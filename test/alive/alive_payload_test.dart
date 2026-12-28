import 'package:amaia/services/alive/alive_bootstrap.dart';
import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

import 'alive_fakes.dart';

void main() {
  Future<Map<String, dynamic>> sentBody(AliveHarness harness,
      [AliveTrigger trigger = AliveTrigger.periodic]) async {
    final service = await harness.build();
    await service.send(trigger);
    return harness.bodies.single;
  }

  test('Android con botón conectado coincide con el contrato', () async {
    final body = await sentBody(AliveHarness());
    expect(body, fixture('android_connected'));
  });

  test('iOS coincide con el contrato', () async {
    final body = await sentBody(
        AliveHarness(app: iosApp, permissions: iosPermissions));
    expect(body, fixture('ios_connected'));
  });

  test('sin botón vinculado coincide con el contrato', () async {
    final body = await sentBody(
        AliveHarness(values: baseValues()), AliveTrigger.immediate);
    expect(body, fixture('no_button'));
  });

  test('botón desconectado coincide con el contrato', () async {
    final body = await sentBody(AliveHarness(values: disconnectedValues()),
        AliveTrigger.bleDisconnected);
    expect(body, fixture('ble_disconnected'));
  });

  test('sin FID registrado, fid va en null', () async {
    final values = connectedValues()..remove(AliveKeys.fid);
    final body = await sentBody(AliveHarness(values: values));
    expect(body.containsKey('fid'), isTrue);
    expect(body['fid'], isNull);
  });

  test('botón vinculado sin estado registrado deja connected en null',
      () async {
    final body = await sentBody(AliveHarness(values: {
      ...baseValues(),
      AliveKeys.blePaired: true,
      AliveKeys.bleMac: 'AA:BB:CC:DD:EE:FF',
    }));
    final ble = body['ble'] as Map<String, dynamic>;
    expect(ble['paired'], isTrue);
    expect(ble['connected'], isNull);
    expect(ble['connected_recorded_at'], isNull);
    expect(ble['battery'], isNull);
    expect(body['battery_device'], 0);
  });

  test('Bluetooth desconocido va en null', () async {
    final values = baseValues()..remove(AliveKeys.bleBluetoothEnabled);
    final body = await sentBody(AliveHarness(values: values));
    expect((body['ble'] as Map)['bluetooth_enabled'], isNull);
  });

  test('cada trigger usa su nombre del contrato', () {
    expect(AliveTrigger.values.map((t) => t.wire),
        ['periodic', 'immediate', 'ble_disconnected', 'ble_connected']);
  });

  test('los estados de permiso se traducen al contrato', () {
    expect(alivePermissionOf(PermissionStatus.granted).wire, 'granted');
    expect(alivePermissionOf(PermissionStatus.denied).wire, 'denied');
    expect(alivePermissionOf(PermissionStatus.permanentlyDenied).wire,
        'permanently_denied');
    expect(alivePermissionOf(PermissionStatus.restricted).wire, 'restricted');
    expect(alivePermissionOf(PermissionStatus.limited).wire, 'limited');
    expect(alivePermissionOf(PermissionStatus.provisional).wire, 'provisional');
  });

  test('las horas llevan la zona horaria', () {
    final clock = clockAt(fixtureNow);
    expect(clock.format(DateTime.utc(2026, 1, 5, 3, 4, 5)),
        '2026-01-05T00:04:05-03:00');
    expect(
        const AliveClock(offset: _utc).format(DateTime.utc(2026, 1, 5, 3, 4)),
        '2026-01-05T03:04:00+00:00');
  });
}

Duration _utc(DateTime _) => Duration.zero;
