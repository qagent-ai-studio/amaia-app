import 'dart:convert';

import 'package:amaia/services/push/push_notification_item.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

enum PushStatus { delivered, read }

class PushApiException implements Exception {
  const PushApiException(this.message);

  final String message;

  @override
  String toString() => 'PushApiException: $message';
}

class PushApi {
  PushApi({
    required http.Client client,
    required this.tokenUrl,
    required this.statusUrl,
    required this.notificationsUrl,
    this.registrationTimeout = const Duration(seconds: 15),
  }) : _client = client;

  factory PushApi.fromEnv({http.Client? client}) => PushApi(
        client: client ?? http.Client(),
        tokenUrl: dotenv.env['URL_PUSH_TOKEN'] ?? '',
        statusUrl: dotenv.env['URL_PUSH_STATUS'] ?? '',
        notificationsUrl: dotenv.env['URL_NOTIFICATIONS'] ?? '',
      );

  static const int inboxLimit = 30;

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
  };

  final http.Client _client;
  final String tokenUrl;
  final String statusUrl;
  final String notificationsUrl;
  final Duration registrationTimeout;

  Future<void> registerDevice({
    required String phone,
    required String fid,
    required String platform,
  }) async {
    await _post(tokenUrl, {
      'phone': phone,
      'fid': fid,
      'platform': platform,
    }).timeout(registrationTimeout);
  }

  Future<void> reportStatus({
    required String phone,
    required String id,
    required PushStatus status,
  }) async {
    await _post(statusUrl, {
      'phone': phone,
      'id': id,
      'status': status.name,
    });
  }

  Future<List<PushNotificationItem>> fetchNotifications(
    String phone, {
    required bool read,
    int limit = inboxLimit,
  }) async {
    final response = await _client.post(
      _parse(notificationsUrl),
      headers: _jsonHeaders,
      body: jsonEncode({'phone': phone, 'read': read, 'limit': limit}),
      encoding: utf8,
    );
    _check(response);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    final list = decoded is Map<String, dynamic>
        ? decoded['notifications'] as List<dynamic>? ?? const []
        : decoded as List<dynamic>;
    return list
        .map((e) => PushNotificationItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _post(String url, Map<String, String> body) async {
    final response = await _client.post(
      _parse(url),
      headers: _jsonHeaders,
      body: jsonEncode(body),
      encoding: utf8,
    );
    _check(response);
  }

  Uri _parse(String url) {
    if (url.isEmpty) {
      throw const PushApiException('URL no configurada');
    }
    return Uri.parse(url);
  }

  void _check(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw PushApiException('HTTP ${response.statusCode}');
    }
  }
}
