import 'dart:async';
import 'dart:convert';

import 'package:amaia/services/reminders/reminder.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class RemindersApiException implements Exception {
  const RemindersApiException({
    this.status,
    this.error,
    this.fields = const {},
    this.reminder,
  });

  const RemindersApiException.network() : this();

  final int? status;
  final String? error;
  final Map<String, String> fields;
  final Reminder? reminder;

  bool get isNetwork => status == null;

  bool get isRetryable => isNetwork || (status ?? 0) >= 500;

  @override
  String toString() =>
      'RemindersApiException: ${status ?? 'sin conexión'} ${error ?? fields}';
}

class ReminderCreation {
  const ReminderCreation({
    required this.reminder,
    required this.saved,
    required this.duplicate,
  });

  final Reminder reminder;
  final bool saved;
  final bool duplicate;
}

class ReminderUpdate {
  const ReminderUpdate({required this.reminder, required this.changed});

  final Reminder reminder;
  final bool changed;
}

class RemindersApi {
  RemindersApi({
    required http.Client client,
    required this.url,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client;

  factory RemindersApi.fromEnv({http.Client? client}) => RemindersApi(
        client: client ?? http.Client(),
        url: dotenv.env['URL_REMINDERS'] ?? '',
      );

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
  };

  final http.Client _client;
  final String url;
  final Duration timeout;

  Future<ReminderCreation> create(String phone, Reminder reminder) async {
    final json = await _post(reminder.toApiJson(phone));
    return ReminderCreation(
      reminder: _reminderFrom(json),
      saved: json['saved'] == true,
      duplicate: json['duplicate'] == true,
    );
  }

  Future<ReminderUpdate> update(String phone, Reminder reminder) async {
    final json = await _post({
      ...reminder.toApiJson(phone, action: 'update'),
      'version': reminder.version,
    });
    return ReminderUpdate(
      reminder: _reminderFrom(json),
      changed: json['changed'] == true,
    );
  }

  Future<List<Reminder>> list(String phone) async {
    final json = await _post({'action': 'list', 'phone': phone});
    final items = json['reminders'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(Reminder.fromJson)
        .toList();
  }

  Future<Reminder> pause(String phone, String uuid) =>
      _change('pause', phone, uuid);

  Future<Reminder> resume(String phone, String uuid) =>
      _change('resume', phone, uuid);

  Future<Reminder> delete(String phone, String uuid) =>
      _change('delete', phone, uuid);

  Future<Reminder> _change(String action, String phone, String uuid) async {
    final json = await _post({'action': action, 'phone': phone, 'uuid': uuid});
    return _reminderFrom(json);
  }

  Reminder _reminderFrom(Map<String, dynamic> json) {
    final reminder = json['reminder'];
    if (reminder is! Map<String, dynamic>) {
      throw const RemindersApiException(
          status: 200, error: 'respuesta_invalida');
    }
    return Reminder.fromJson(reminder);
  }

  Future<Map<String, dynamic>> _post(Map<String, Object?> body) async {
    if (url.isEmpty) {
      throw const RemindersApiException(error: 'url_no_configurada');
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(url),
            headers: _jsonHeaders,
            body: jsonEncode(body),
            encoding: utf8,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const RemindersApiException.network();
    } on http.ClientException {
      throw const RemindersApiException.network();
    }
    final decoded = _decode(response);
    if (response.statusCode != 200) {
      final errors = decoded['errors'];
      final reminder = decoded['reminder'];
      throw RemindersApiException(
        status: response.statusCode,
        error: decoded['error']?.toString(),
        fields: errors is Map
            ? errors.map((key, value) => MapEntry('$key', '$value'))
            : const {},
        reminder: reminder is Map<String, dynamic>
            ? Reminder.fromJson(reminder)
            : null,
      );
    }
    return decoded;
  }

  Map<String, dynamic> _decode(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded is Map<String, dynamic> ? decoded : const {};
    } on FormatException {
      return const {};
    }
  }
}
