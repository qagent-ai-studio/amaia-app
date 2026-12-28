import 'dart:io';

import 'package:amaia/pages/ble_button/domain/saved_device.dart';
import 'package:amaia/services/alive/alive_bootstrap.dart';
import 'package:amaia/services/alive/alive_keys.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final device = SavedDevice(
    mac: 'AA:BB:CC:DD:EE:FF',
    name: 'MK',
    password: 'x',
    batteryPercent: 70,
    lastConnectedAt: DateTime.utc(2026, 11, 18, 10),
    lastSingleClick: DateTime.utc(2026, 11, 17, 9),
    lastLongClick: DateTime.utc(2026, 11, 18, 8),
  );

  Future<SharedPreferences> prefs([Map<String, Object> values = const {}]) {
    SharedPreferences.setMockInitialValues(values);
    return SharedPreferences.getInstance();
  }

  test('copia el botón de sqflite la primera vez', () async {
    final p = await prefs();
    expect(await migrateAliveBleState(p, () async => device), isTrue);
    expect(p.getBool(AliveKeys.blePaired), isTrue);
    expect(p.getString(AliveKeys.bleMac), 'AA:BB:CC:DD:EE:FF');
    expect(p.getInt(AliveKeys.bleBattery), 70);
    expect(p.getInt(AliveKeys.bleLastConnectedAt),
        DateTime.utc(2026, 11, 18, 10).millisecondsSinceEpoch);
    expect(p.getInt(AliveKeys.bleLastClickAt),
        DateTime.utc(2026, 11, 18, 8).millisecondsSinceEpoch);
    expect(p.getBool(AliveKeys.bleConnected), isNull);
  });

  test('sin botón en sqflite deja paired en false', () async {
    final p = await prefs();
    expect(await migrateAliveBleState(p, () async => null), isTrue);
    expect(p.getBool(AliveKeys.blePaired), isFalse);
  });

  test('no repite la copia si ya existe el estado', () async {
    final p = await prefs({AliveKeys.blePaired: false});
    var reads = 0;
    expect(
        await migrateAliveBleState(p, () async {
          reads++;
          return device;
        }),
        isFalse);
    expect(reads, 0);
    expect(p.getBool(AliveKeys.blePaired), isFalse);
  });

  test('comparte la URL del alive con el código nativo', () async {
    final p = await prefs();
    await shareAliveUrl(p, 'https://example.test/alive');
    expect(p.getString(AliveKeys.url), 'https://example.test/alive');
    await shareAliveUrl(p, null);
    expect(p.getString(AliveKeys.url), 'https://example.test/alive');
    await shareAliveUrl(p, ' https://example.test/otra ');
    expect(p.getString(AliveKeys.url), 'https://example.test/otra');
  });

  test('volver desde segundo plano no envía la señal', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect('startAlive()'.allMatches(main), hasLength(1));
    expect(main.contains('unawaited(startAlive())'), isTrue);
    expect(
        Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))
            .where((f) {
          final text = f.readAsStringSync();
          return text.contains('didChangeAppLifecycleState') &&
              text.contains('AliveTrigger');
        }),
        isEmpty);
  });
}
