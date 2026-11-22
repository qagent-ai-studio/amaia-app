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
  });

  const RemindersApiException.network() : this();

  final int? status;
  final String? error;
  final Map<String, String> fields;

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
    required this.repeated,
  });

  final Reminder reminder;
  final bool saved;
  final bool repeated;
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
    final json = await _post(reminder.toCreateJson(phone));
    return ReminderCreation(
      reminder: _reminderFrom(json),
      saved: json['guardado'] == true,
      repeated: json['repetido'] == true,
    );
  }

  Future<List<Reminder>> list(String phone) async {
    final json = await _post({'accion': 'listar', 'phone': phone});
    final items = json['recordatorios'];
    if (items is! List) return const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(Reminder.fromJson)
        .toList();
  }

  Future<Reminder> pause(String phone, String uuid) =>
      _change('pausar', phone, uuid);

  Future<Reminder> resume(String phone, String uuid) =>
      _change('reanudar', phone, uuid);

  Future<Reminder> delete(String phone, String uuid) =>
      _change('borrar', phone, uuid);

  Future<Reminder> _change(String action, String phone, String uuid) async {
    final json = await _post({'accion': action, 'phone': phone, 'uuid': uuid});
    return _reminderFrom(json);
  }

  Reminder _reminderFrom(Map<String, dynamic> json) {
    final reminder = json['recordatorio'];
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
      final errors = decoded['errores'];
      throw RemindersApiException(
        status: response.statusCode,
        error: decoded['error']?.toString(),
        fields: errors is Map
            ? errors.map((key, value) => MapEntry('$key', '$value'))
            : const {},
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
