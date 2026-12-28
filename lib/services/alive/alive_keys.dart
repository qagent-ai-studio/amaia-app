class AliveKeys {
  static const String phone = 'phone';
  static const String fid = 'push_registration_id';
  static const String lastSentAt = 'alive_last_sent_at';
  static const String disabled = 'alive_disabled';
  static const String url = 'URL_CHECK_ALIVE';

  static const String blePaired = 'ble_paired';
  static const String bleMac = 'ble_mac';
  static const String bleBluetoothEnabled = 'ble_bluetooth_enabled';
  static const String bleConnected = 'ble_connected';
  static const String bleConnectedRecordedAt = 'ble_connected_recorded_at';
  static const String bleLastConnectedAt = 'ble_last_connected_at';
  static const String bleBattery = 'ble_battery';
  static const String bleBatteryRecordedAt = 'ble_battery_recorded_at';
  static const String bleLastClickAt = 'ble_last_click_at';
  static const String bleDisconnectedSince = 'ble_disconnected_since';
  static const String bleDisconnectPending = 'ble_disconnect_pending';

  static const List<String> bleState = [
    blePaired,
    bleMac,
    bleConnected,
    bleConnectedRecordedAt,
    bleLastConnectedAt,
    bleBattery,
    bleBatteryRecordedAt,
    bleLastClickAt,
    bleDisconnectedSince,
    bleDisconnectPending,
  ];
}
