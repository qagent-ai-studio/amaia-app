import 'dart:convert';
import 'dart:io';

import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:amaia/services/alive/alive_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Duration chile = Duration(hours: -3);

int millis(String iso) => DateTime.parse(iso).millisecondsSinceEpoch;

final DateTime fixtureNow = DateTime.parse('2026-11-19T14:30:00-03:00');

AliveClock clockAt(DateTime now) =>
    AliveClock(now: () => now, offset: (_) => chile);

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/alive/fixtures/$name.json').readAsStringSync())
        as Map<String, dynamic>;

const AliveAppInfo androidApp = AliveAppInfo(
  platform: 'android',
  osVersion: '16',
  appVersion: '2.2.0',
  buildNumber: '9',
);

const AliveAppInfo iosApp = AliveAppInfo(
  platform: 'ios',
  osVersion: '18.1',
  appVersion: '2.2.0',
  buildNumber: '9',
);

const AlivePermissions allGranted = AlivePermissions(
  sms: AlivePermission.granted,
  phone: AlivePermission.granted,
  location: AlivePermission.granted,
  locationBackground: AlivePermission.granted,
  notifications: AlivePermission.granted,
  bluetooth: AlivePermission.granted,
);

const AlivePermissions iosPermissions = AlivePermissions(
  sms: AlivePermission.notApplicable,
  phone: AlivePermission.notApplicable,
  location: AlivePermission.granted,
  locationBackground: AlivePermission.denied,
  notifications: AlivePermission.provisional,
  bluetooth: AlivePermission.granted,
);

Map<String, Object> baseValues() => {
      AliveKeys.phone: '+56912345678',
      AliveKeys.fid: 'dGhpcyBpcyBhIEZJRA',
      AliveKeys.bleBluetoothEnabled: true,
    };

Map<String, Object> connectedValues() => {
      ...baseValues(),
      AliveKeys.blePaired: true,
      AliveKeys.bleMac: 'AA:BB:CC:DD:EE:FF',
      AliveKeys.bleConnected: true,
      AliveKeys.bleConnectedRecordedAt: millis('2026-11-19T14:29:51-03:00'),
      AliveKeys.bleLastConnectedAt: millis('2026-11-19T08:02:10-03:00'),
      AliveKeys.bleBattery: 85,
      AliveKeys.bleBatteryRecordedAt: millis('2026-11-19T13:10:00-03:00'),
      AliveKeys.bleLastClickAt: millis('2026-11-18T19:45:03-03:00'),
    };

Map<String, Object> disconnectedValues() => {
      ...baseValues(),
      AliveKeys.bleBluetoothEnabled: false,
      AliveKeys.blePaired: true,
      AliveKeys.bleMac: 'AA:BB:CC:DD:EE:FF',
      AliveKeys.bleConnected: false,
      AliveKeys.bleConnectedRecordedAt: millis('2026-11-19T11:05:12-03:00'),
      AliveKeys.bleLastConnectedAt: millis('2026-11-18T22:40:00-03:00'),
      AliveKeys.bleBattery: 62,
      AliveKeys.bleBatteryRecordedAt: millis('2026-11-18T22:40:00-03:00'),
      AliveKeys.bleLastClickAt: millis('2026-11-17T09:12:44-03:00'),
    };

class AliveHarness {
  AliveHarness({
    Map<String, Object>? values,
    DateTime? now,
    this.app = androidApp,
    this.permissions = allGranted,
    this.online = true,
    this.statusCode = 200,
    this.responseBody = '{"status":"1","message":"ok"}',
  })  : values = values ?? connectedValues(),
        now = now ?? fixtureNow;

  final Map<String, Object> values;
  DateTime now;
  final AliveAppInfo app;
  final AlivePermissions permissions;
  bool online;
  int statusCode;
  String responseBody;
  final List<Map<String, dynamic>> bodies = [];
  int smsCount = 0;
  int disableCount = 0;
  late SharedPreferences prefs;

  Future<AliveService> build() async {
    SharedPreferences.setMockInitialValues(values);
    prefs = await SharedPreferences.getInstance();
    return AliveService(
      client: MockClient((request) async {
        bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(responseBody, statusCode);
      }),
      url: 'https://example.test/alive',
      preferences: () async => prefs,
      appInfo: () async => app,
      permissions: (_) async => permissions,
      isOnline: () async => online,
      sendSms: () async => smsCount++,
      disable: () async => disableCount++,
      clock: AliveClock(now: () => now, offset: (_) => chile),
    );
  }
}
