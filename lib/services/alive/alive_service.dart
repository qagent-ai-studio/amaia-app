import 'dart:convert';

import 'package:amaia/models/alive.dart';
import 'package:amaia/services/amaia_phone.dart';
import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

enum AliveOutcome { sent, skipped, sms, offline, failed }

class AliveResult {
  const AliveResult(this.outcome, [this.alive]);

  final AliveOutcome outcome;
  final Alive? alive;

  bool get disabled => alive?.status == '0';
}

class AliveService {
  AliveService({
    required http.Client client,
    required this.url,
    required Future<SharedPreferences> Function() preferences,
    required Future<AliveAppInfo> Function() appInfo,
    required Future<AlivePermissions> Function(AliveAppInfo app) permissions,
    required Future<bool> Function() isOnline,
    required Future<void> Function() sendSms,
    required Future<void> Function() disable,
    AliveClock clock = const AliveClock(),
  })  : _client = client,
        _preferences = preferences,
        _appInfo = appInfo,
        _permissions = permissions,
        _isOnline = isOnline,
        _sendSms = sendSms,
        _disable = disable,
        _clock = clock;

  static const Duration interval = Duration(hours: 12);
  static const Duration tolerance = Duration(hours: 1);
  static const Duration disconnectWait = Duration(minutes: 2);

  final http.Client _client;
  final String url;
  final Future<SharedPreferences> Function() _preferences;
  final Future<AliveAppInfo> Function() _appInfo;
  final Future<AlivePermissions> Function(AliveAppInfo app) _permissions;
  final Future<bool> Function() _isOnline;
  final Future<void> Function() _sendSms;
  final Future<void> Function() _disable;
  final AliveClock _clock;

  Future<AliveResult> send(AliveTrigger trigger) async {
    final prefs = await _preferences();
    final stored = prefs.getString(AliveKeys.phone);
    if (stored == null || stored.isEmpty) {
      return const AliveResult(AliveOutcome.skipped);
    }
    final phone = amaiaPhone(stored);
    final now = _clock.now();
    if (trigger == AliveTrigger.periodic && !_due(prefs, now)) {
      return const AliveResult(AliveOutcome.skipped);
    }
    if (!await _isOnline()) {
      if (trigger != AliveTrigger.periodic) {
        return const AliveResult(AliveOutcome.offline);
      }
      await _sendSms();
      await _markSent(prefs, now);
      return const AliveResult(AliveOutcome.sms);
    }
    return _post(prefs, phone, trigger, now);
  }

  Future<AliveResult> sendPendingDisconnect() async {
    final prefs = await _preferences();
    final ble = AliveBleState.fromPreferences(prefs);
    final since = ble.disconnectedSince;
    if (!ble.paired || !ble.disconnectPending || since == null) {
      return const AliveResult(AliveOutcome.skipped);
    }
    if (ble.connected != false) {
      await prefs.remove(AliveKeys.bleDisconnectPending);
      return const AliveResult(AliveOutcome.skipped);
    }
    final elapsed = _clock
        .now()
        .difference(DateTime.fromMillisecondsSinceEpoch(since, isUtc: true));
    if (elapsed < disconnectWait) {
      return const AliveResult(AliveOutcome.skipped);
    }
    final result = await send(AliveTrigger.bleDisconnected);
    if (result.outcome == AliveOutcome.sent) {
      await prefs.remove(AliveKeys.bleDisconnectPending);
    }
    return result;
  }

  bool _due(SharedPreferences prefs, DateTime now) {
    final last = prefs.getInt(AliveKeys.lastSentAt);
    if (last == null) return true;
    final elapsed =
        now.difference(DateTime.fromMillisecondsSinceEpoch(last, isUtc: true));
    return elapsed >= interval - tolerance;
  }

  Future<Map<String, dynamic>> _payload(SharedPreferences prefs, String phone,
      AliveTrigger trigger, DateTime now) async {
    final app = await _appInfo();
    final fid = prefs.getString(AliveKeys.fid);
    return buildAlivePayload(
      phone: phone,
      fid: fid == null || fid.isEmpty ? null : fid,
      trigger: trigger,
      app: app,
      permissions: await _permissions(app),
      ble: AliveBleState.fromPreferences(prefs),
      clock: _clock,
      sentAt: now,
    );
  }

  Future<AliveResult> _post(SharedPreferences prefs, String phone,
      AliveTrigger trigger, DateTime now) async {
    try {
      final body = await _payload(prefs, phone, trigger, now);
      final response = await _client.post(
        Uri.parse(url),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode(body),
        encoding: utf8,
      );
      if (response.statusCode != 200) {
        return const AliveResult(AliveOutcome.failed);
      }
      final alive = _parse(response);
      await _markSent(prefs, now);
      if (alive?.status == '0') await _disable();
      return AliveResult(AliveOutcome.sent, alive);
    } catch (_) {
      return const AliveResult(AliveOutcome.failed);
    }
  }

  Alive? _parse(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic>) return null;
      return Alive(
        status: '${data['status']}',
        message: '${data['message'] ?? ''}',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _markSent(SharedPreferences prefs, DateTime now) =>
      prefs.setInt(AliveKeys.lastSentAt, now.millisecondsSinceEpoch);
}
