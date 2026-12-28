import 'dart:async';
import 'dart:convert';

import 'package:amaia/services/video_calls/video_call.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class VideoCallsApiException implements Exception {
  const VideoCallsApiException({this.status, this.error});

  const VideoCallsApiException.network() : this();

  final int? status;
  final String? error;

  bool get isNetwork => status == null && error == null;

  @override
  String toString() =>
      'VideoCallsApiException: ${status ?? 'sin conexión'} ${error ?? ''}';
}

class VideoCallsApi {
  VideoCallsApi({
    required http.Client client,
    required this.listUrl,
    required this.deleteUrl,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client;

  factory VideoCallsApi.fromEnv({http.Client? client}) => VideoCallsApi(
        client: client ?? http.Client(),
        listUrl: dotenv.env['URL_VIDEO_CALLS'] ?? '',
        deleteUrl: dotenv.env['URL_DELETE_VIDEO_CALLS'] ?? '',
      );

  final http.Client _client;
  final String listUrl;
  final String deleteUrl;
  final Duration timeout;

  Future<List<VideoCall>> list(String phone) async {
    final decoded = await _post(listUrl, {'phone': phone});
    if (decoded is! List) {
      throw const VideoCallsApiException(
          status: 200, error: 'respuesta_invalida');
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(VideoCall.fromJson)
        .whereType<VideoCall>()
        .toList();
  }

  Future<void> cancel(String uuid) async {
    final decoded = await _post(deleteUrl, {'uuid': uuid});
    if (decoded is! Map || decoded['status'] != 'success') {
      throw VideoCallsApiException(
        status: 200,
        error: decoded is Map
            ? decoded['error']?.toString() ?? 'respuesta_invalida'
            : 'respuesta_invalida',
      );
    }
  }

  Future<Object?> _post(String url, Map<String, Object?> body) async {
    if (url.isEmpty) {
      throw const VideoCallsApiException(error: 'url_no_configurada');
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(url),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(body),
            encoding: utf8,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const VideoCallsApiException.network();
    } on http.ClientException {
      throw const VideoCallsApiException.network();
    }
    final decoded = _decode(response);
    if (response.statusCode != 200) {
      throw VideoCallsApiException(
        status: response.statusCode,
        error: decoded is Map ? decoded['error']?.toString() : null,
      );
    }
    return decoded;
  }

  Object? _decode(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }
}
