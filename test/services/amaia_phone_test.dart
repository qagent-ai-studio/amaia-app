import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:amaia/services/amaia_phone.dart';
import 'package:amaia/services/push/push_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../alive/alive_fakes.dart';

void main() {
  test('agrega +56 al número de 9 dígitos que guarda la app', () {
    expect(amaiaPhone('987495746'), '+56987495746');
  });

  test('respeta un número que ya trae +56 o 56', () {
    expect(amaiaPhone('+56987495746'), '+56987495746');
    expect(amaiaPhone('56987495746'), '+56987495746');
  });

  test('quita espacios y guiones', () {
    expect(amaiaPhone(' 9 8749-5746 '), '+56987495746');
    expect(amaiaPhone('+56 9 8749 5746'), '+56987495746');
  });

  test('push y recordatorios envían el teléfono con +56', () async {
    SharedPreferences.setMockInitialValues({'phone': '987495746'});
    expect(await SharedPushPreferences().phone(), '+56987495746');
  });

  test('la señal de vida envía el teléfono con +56', () async {
    final harness = AliveHarness(values: {
      ...connectedValues(),
      AliveKeys.phone: '987495746',
    });
    await (await harness.build()).send(AliveTrigger.immediate);
    expect(harness.bodies.single['phone'], '+56987495746');
  });
}
