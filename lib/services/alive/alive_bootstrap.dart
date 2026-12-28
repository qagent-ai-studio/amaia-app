import 'dart:io';

import 'package:amaia/db/database_helper.dart';
import 'package:amaia/models/information.dart';
import 'package:amaia/pages/ble_button/data/device_storage.dart';
import 'package:amaia/pages/ble_button/domain/saved_device.dart';
import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:amaia/services/alive/alive_service.dart';
import 'package:amaia/services/sms-service.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String aliveSmsMessage = 'ALIVEAPP';

AliveService createAliveService() => AliveService(
      client: http.Client(),
      url: (dotenv.env[AliveKeys.url] ?? '').trim(),
      preferences: _reloadedPreferences,
      appInfo: readAliveAppInfo,
      permissions: readAlivePermissions,
      isOnline: aliveHasInternet,
      sendSms: _sendAliveSms,
      disable: () => markAliveDisabled(DatabaseHelper()),
    );

Future<void> startAlive() async {
  try {
    final prefs = await _reloadedPreferences();
    await shareAliveUrl(prefs, dotenv.env[AliveKeys.url]);
    await migrateAliveBleState(
        prefs, DeviceStorage.instance.getLastConnectedDevice);
  } catch (error) {
    Logger().w('No se pudo migrar el estado del botón: $error');
  }
  await sendAlive(createAliveService(), AliveTrigger.immediate);
}

Future<void> shareAliveUrl(SharedPreferences prefs, String? url) async {
  final value = url?.trim() ?? '';
  if (value.isEmpty) return;
  if (prefs.getString(AliveKeys.url) == value) return;
  await prefs.setString(AliveKeys.url, value);
}

Future<bool> migrateAliveBleState(
  SharedPreferences prefs,
  Future<SavedDevice?> Function() lastDevice,
) async {
  if (prefs.containsKey(AliveKeys.blePaired)) return false;
  final device = await lastDevice();
  if (device == null) {
    await prefs.setBool(AliveKeys.blePaired, false);
    return true;
  }
  await prefs.setBool(AliveKeys.blePaired, true);
  await prefs.setString(AliveKeys.bleMac, device.mac);
  final battery = device.batteryPercent;
  if (battery != null) await prefs.setInt(AliveKeys.bleBattery, battery);
  final lastConnected = device.lastConnectedAt;
  if (lastConnected != null) {
    await prefs.setInt(
        AliveKeys.bleLastConnectedAt, lastConnected.millisecondsSinceEpoch);
  }
  final clicks = [
    device.lastSingleClick,
    device.lastDoubleClick,
    device.lastLongClick,
  ].whereType<DateTime>().toList()
    ..sort();
  if (clicks.isNotEmpty) {
    await prefs.setInt(
        AliveKeys.bleLastClickAt, clicks.last.millisecondsSinceEpoch);
  }
  return true;
}

Future<AliveResult?> sendAlive(AliveService service, AliveTrigger trigger) async {
  try {
    await service.sendPendingDisconnect();
    final result = await service.send(trigger);
    Logger().i('Señal de vida ${trigger.wire}: ${result.outcome.name}');
    return result;
  } catch (error) {
    Logger().w('No se pudo enviar la señal de vida: $error');
    return null;
  }
}

Future<AliveAppInfo> readAliveAppInfo() async {
  final package = await PackageInfo.fromPlatform();
  final device = DeviceInfoPlugin();
  final isIOS = Platform.isIOS;
  final osVersion = isIOS
      ? (await device.iosInfo).systemVersion
      : (await device.androidInfo).version.release;
  return AliveAppInfo(
    platform: isIOS ? 'ios' : 'android',
    osVersion: osVersion,
    appVersion: package.version,
    buildNumber: package.buildNumber,
  );
}

Future<AlivePermissions> readAlivePermissions(AliveAppInfo app) async {
  Future<AlivePermission> read(Permission permission) async =>
      alivePermissionOf(await permission.status);
  const notApplicable = AlivePermission.notApplicable;
  return AlivePermissions(
    sms: app.isIOS ? notApplicable : await read(Permission.sms),
    phone: app.isIOS ? notApplicable : await read(Permission.phone),
    location: await read(Permission.location),
    locationBackground: await read(Permission.locationAlways),
    notifications: await read(Permission.notification),
    bluetooth: await read(
        app.isIOS ? Permission.bluetooth : Permission.bluetoothConnect),
  );
}

AlivePermission alivePermissionOf(PermissionStatus status) => switch (status) {
      PermissionStatus.granted => AlivePermission.granted,
      PermissionStatus.denied => AlivePermission.denied,
      PermissionStatus.permanentlyDenied => AlivePermission.permanentlyDenied,
      PermissionStatus.restricted => AlivePermission.restricted,
      PermissionStatus.limited => AlivePermission.limited,
      PermissionStatus.provisional => AlivePermission.provisional,
    };

Future<bool> aliveHasInternet() async {
  try {
    final result = await InternetAddress.lookup('google.com');
    return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
  } on SocketException catch (_) {
    return false;
  }
}

Future<void> markAliveDisabled(DatabaseHelper db) async {
  final items = await db.getItems();
  if (items.isEmpty) {
    await db.insertItem({'name': 'alive', 'value': 2});
    return;
  }
  final info = Information.fromMap(items.first);
  await db.updateItem(info.id, {'id': info.id, 'name': 'alive', 'value': 2});
}

Future<bool> applyNativeAliveDisable(
  SharedPreferences prefs,
  DatabaseHelper db,
) async {
  if (prefs.getBool(AliveKeys.disabled) != true) return false;
  await markAliveDisabled(db);
  await prefs.remove(AliveKeys.disabled);
  return true;
}

Future<SharedPreferences> _reloadedPreferences() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.reload();
  return prefs;
}

Future<void> _sendAliveSms() async {
  final recipients = (dotenv.env['LIST_RECIPIENTS_SMS_EMERGENCY'] ?? '')
      .split(',')
      .where((e) => e.trim().isNotEmpty)
      .toList();
  if (recipients.isEmpty) return;
  await SmsService().smsFromCallbackDispatcher(aliveSmsMessage, recipients);
}
