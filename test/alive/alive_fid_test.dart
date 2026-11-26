import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:amaia/services/push/push_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'alive_fakes.dart';

void main() {
  test('el FID que guarda push es el que lee la señal de vida', () async {
    SharedPreferences.setMockInitialValues({});
    await SharedPushPreferences().setRegistrationId('fid-nuevo');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AliveKeys.fid), 'fid-nuevo');
  });

  test('la señal envía el FID registrado', () async {
    final harness = AliveHarness(values: {
      ...connectedValues(),
      AliveKeys.fid: 'fid-registrado',
    });
    await (await harness.build()).send(AliveTrigger.immediate);
    expect(harness.bodies.single['fid'], 'fid-registrado');
  });
}
