import 'package:amaia/services/alive/alive_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

const List<String> _previousDeviceKeys = [
  AliveKeys.bleBattery,
  AliveKeys.bleBatteryRecordedAt,
  AliveKeys.bleLastClickAt,
  AliveKeys.bleDisconnectedSince,
  AliveKeys.bleDisconnectPending,
];

Future<void> recordBlePaired(
  String mac, {
  SharedPreferences? preferences,
  DateTime? connectedAt,
}) async {
  final prefs = preferences ?? await SharedPreferences.getInstance();
  await prefs.reload();
  if (prefs.getString(AliveKeys.bleMac) != mac) {
    for (final key in _previousDeviceKeys) {
      await prefs.remove(key);
    }
  }
  final now = (connectedAt ?? DateTime.now()).millisecondsSinceEpoch;
  await prefs.setBool(AliveKeys.blePaired, true);
  await prefs.setString(AliveKeys.bleMac, mac);
  await prefs.setBool(AliveKeys.bleConnected, true);
  await prefs.setInt(AliveKeys.bleConnectedRecordedAt, now);
  await prefs.setInt(AliveKeys.bleLastConnectedAt, now);
}

Future<void> clearBleState(String mac, [SharedPreferences? preferences]) async {
  final prefs = preferences ?? await SharedPreferences.getInstance();
  await prefs.reload();
  final stored = prefs.getString(AliveKeys.bleMac);
  if (stored != null && stored != mac) return;
  for (final key in AliveKeys.bleState) {
    await prefs.remove(key);
  }
  await prefs.setBool(AliveKeys.blePaired, false);
}
