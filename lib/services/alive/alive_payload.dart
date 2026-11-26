import 'package:amaia/services/alive/alive_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AliveTrigger {
  periodic('periodic'),
  immediate('immediate'),
  bleDisconnected('ble_disconnected'),
  bleConnected('ble_connected');

  const AliveTrigger(this.wire);

  final String wire;
}

enum AlivePermission {
  granted('granted'),
  denied('denied'),
  permanentlyDenied('permanently_denied'),
  restricted('restricted'),
  limited('limited'),
  provisional('provisional'),
  notApplicable('not_applicable');

  const AlivePermission(this.wire);

  final String wire;
}

class AliveClock {
  const AliveClock({DateTime Function()? now, Duration Function(DateTime)? offset})
      : _now = now ?? DateTime.now,
        _offset = offset ?? _localOffset;

  final DateTime Function() _now;
  final Duration Function(DateTime) _offset;

  DateTime now() => _now();

  String format(DateTime time) {
    final offset = _offset(time);
    final shifted = time.toUtc().add(offset);
    final sign = offset.isNegative ? '-' : '+';
    final minutes = offset.inMinutes.abs();
    return '${_four(shifted.year)}-${_two(shifted.month)}-${_two(shifted.day)}'
        'T${_two(shifted.hour)}:${_two(shifted.minute)}:${_two(shifted.second)}'
        '$sign${_two(minutes ~/ 60)}:${_two(minutes % 60)}';
  }

  String? formatMillis(int? millis) => millis == null
      ? null
      : format(DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true));

  static Duration _localOffset(DateTime time) => time.toLocal().timeZoneOffset;

  static String _two(int value) => value.toString().padLeft(2, '0');

  static String _four(int value) => value.toString().padLeft(4, '0');
}

class AliveAppInfo {
  const AliveAppInfo({
    required this.platform,
    required this.osVersion,
    required this.appVersion,
    required this.buildNumber,
  });

  final String platform;
  final String osVersion;
  final String appVersion;
  final String buildNumber;

  bool get isIOS => platform == 'ios';

  Map<String, dynamic> toJson() => {
        'platform': platform,
        'os_version': osVersion,
        'app_version': appVersion,
        'build_number': buildNumber,
      };
}

class AlivePermissions {
  const AlivePermissions({
    required this.sms,
    required this.phone,
    required this.location,
    required this.locationBackground,
    required this.notifications,
    required this.bluetooth,
  });

  final AlivePermission sms;
  final AlivePermission phone;
  final AlivePermission location;
  final AlivePermission locationBackground;
  final AlivePermission notifications;
  final AlivePermission bluetooth;

  Map<String, dynamic> toJson(String recordedAt) => {
        'recorded_at': recordedAt,
        'sms': sms.wire,
        'phone': phone.wire,
        'location': location.wire,
        'location_background': locationBackground.wire,
        'notifications': notifications.wire,
        'bluetooth': bluetooth.wire,
      };
}

class AliveBleState {
  const AliveBleState({
    this.paired = false,
    this.mac,
    this.bluetoothEnabled,
    this.connected,
    this.connectedRecordedAt,
    this.lastConnectedAt,
    this.battery,
    this.batteryRecordedAt,
    this.lastClickAt,
    this.disconnectedSince,
    this.disconnectPending = false,
  });

  factory AliveBleState.fromPreferences(SharedPreferences prefs) {
    final paired = prefs.getBool(AliveKeys.blePaired) ?? false;
    final bluetoothEnabled = prefs.getBool(AliveKeys.bleBluetoothEnabled);
    if (!paired) return AliveBleState(bluetoothEnabled: bluetoothEnabled);
    return AliveBleState(
      paired: true,
      mac: prefs.getString(AliveKeys.bleMac),
      bluetoothEnabled: bluetoothEnabled,
      connected: prefs.getBool(AliveKeys.bleConnected),
      connectedRecordedAt: prefs.getInt(AliveKeys.bleConnectedRecordedAt),
      lastConnectedAt: prefs.getInt(AliveKeys.bleLastConnectedAt),
      battery: prefs.getInt(AliveKeys.bleBattery),
      batteryRecordedAt: prefs.getInt(AliveKeys.bleBatteryRecordedAt),
      lastClickAt: prefs.getInt(AliveKeys.bleLastClickAt),
      disconnectedSince: prefs.getInt(AliveKeys.bleDisconnectedSince),
      disconnectPending: prefs.getBool(AliveKeys.bleDisconnectPending) ?? false,
    );
  }

  final bool paired;
  final String? mac;
  final bool? bluetoothEnabled;
  final bool? connected;
  final int? connectedRecordedAt;
  final int? lastConnectedAt;
  final int? battery;
  final int? batteryRecordedAt;
  final int? lastClickAt;
  final int? disconnectedSince;
  final bool disconnectPending;

  int get batteryDevice => paired ? battery ?? 0 : 0;

  Map<String, dynamic> toJson(AliveClock clock) => {
        'paired': paired,
        'mac': paired ? mac : null,
        'bluetooth_enabled': bluetoothEnabled,
        'connected': paired ? connected : null,
        'connected_recorded_at':
            paired ? clock.formatMillis(connectedRecordedAt) : null,
        'last_connected_at': paired ? clock.formatMillis(lastConnectedAt) : null,
        'battery': paired ? battery : null,
        'battery_recorded_at':
            paired ? clock.formatMillis(batteryRecordedAt) : null,
        'last_click_at': paired ? clock.formatMillis(lastClickAt) : null,
      };
}

Map<String, dynamic> buildAlivePayload({
  required String phone,
  required String? fid,
  required AliveTrigger trigger,
  required AliveAppInfo app,
  required AlivePermissions permissions,
  required AliveBleState ble,
  required AliveClock clock,
  required DateTime sentAt,
}) {
  final sent = clock.format(sentAt);
  return {
    'schema_version': 1,
    'phone': phone,
    'fid': fid,
    'battery_device': ble.batteryDevice,
    'sent_at': sent,
    'trigger': trigger.wire,
    'app': app.toJson(),
    'permissions': permissions.toJson(sent),
    'ble': ble.toJson(clock),
  };
}
