import 'dart:async';
import 'dart:convert';

import 'package:amaia/services/push/push_api.dart';
import 'package:amaia/services/push/push_notification_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late List<http.Request> requests;

  PushApi apiReturning(int status, [String body = '']) {
    requests = [];
    return PushApi(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response.bytes(utf8.encode(body), status);
      }),
      tokenUrl: 'https://api.test/push/token',
      statusUrl: 'https://api.test/push/status',
      notificationsUrl: 'https://api.test/push/notifications',
    );
  }

  test('registerDevice envia telefono, FID y plataforma', () async {
    final api = apiReturning(200);
    await api.registerDevice(
        phone: '+56911111111', fid: 'fid-1', platform: 'android');

    expect(requests.single.method, 'POST');
    expect(requests.single.url.toString(), 'https://api.test/push/token');
    expect(requests.single.headers['Content-Type'],
        startsWith('application/json'));
    expect(jsonDecode(requests.single.body), {
      'phone': '+56911111111',
      'fid': 'fid-1',
      'platform': 'android',
    });
  });

  test('registerDevice falla si el servidor no responde en el tiempo limite',
      () async {
    final api = PushApi(
      client: MockClient((request) => Completer<http.Response>().future),
      tokenUrl: 'https://api.test/push/token',
      statusUrl: 'https://api.test/push/status',
      notificationsUrl: 'https://api.test/push/notifications',
      registrationTimeout: const Duration(milliseconds: 20),
    );
    final watch = Stopwatch()..start();

    await expectLater(
      api.registerDevice(
          phone: '+56911111111', fid: 'fid-1', platform: 'android'),
      throwsA(isA<TimeoutException>()),
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
  });

  test('el tiempo limite del registro es de 15 segundos por defecto', () {
    expect(apiReturning(200).registrationTimeout, const Duration(seconds: 15));
  });

  test('reportStatus envia entregado y leido', () async {
    final api = apiReturning(204);
    await api.reportStatus(
        phone: '+56911111111', id: 'n1', status: PushStatus.delivered);
    await api.reportStatus(
        phone: '+56911111111', id: 'n1', status: PushStatus.read);

    expect(requests.map((r) => r.url.toString()),
        everyElement('https://api.test/push/status'));
    expect(jsonDecode(requests[0].body)['status'], 'delivered');
    expect(jsonDecode(requests[1].body),
        {'phone': '+56911111111', 'id': 'n1', 'status': 'read'});
  });

  test('fetchNotifications pide la bandeja del telefono y la interpreta',
      () async {
    final api = apiReturning(
      200,
      jsonEncode({
        'notifications': [
          {
            'id': 'n1',
            'title': 'Recordatorio',
            'body': 'Tomar el medicamento',
            'sent_at': '2026-11-16T10:00:00Z',
            'read': false,
          },
        ],
      }),
    );

    final items = await api.fetchNotifications('+56911111111', read: false);

    expect(requests.single.method, 'POST');
    expect(requests.single.url.queryParameters, isEmpty);
    expect(jsonDecode(requests.single.body),
        {'phone': '+56911111111', 'read': false, 'limit': 30});
    expect(items.single.id, 'n1');
    expect(items.single.title, 'Recordatorio');
    expect(items.single.read, isFalse);
    expect(items.single.sentAt.toUtc(), DateTime.utc(2026, 11, 16, 10));
    expect(items.single.type, PushNotificationType.info);
  });

  test('fetchNotifications distingue recordatorios del resto', () async {
    Map<String, Object?> notification(String id, Object? type) => {
          'id': id,
          'title': 'Titulo',
          'body': 'Texto',
          'sent_at': '2026-11-16T10:00:00Z',
          'read': false,
          if (type != null) 'type': type,
        };
    final api = apiReturning(
      200,
      jsonEncode({
        'notifications': [
          notification('r', 'reminder'),
          notification('i', 'info'),
          notification('x', 'otro'),
          notification('s', null),
        ],
      }),
    );

    final items = await api.fetchNotifications('+56911111111', read: true);

    expect(jsonDecode(requests.single.body)['read'], isTrue);
    expect(items.map((item) => item.type), [
      PushNotificationType.reminder,
      PushNotificationType.info,
      PushNotificationType.info,
      PushNotificationType.info,
    ]);
  });

  test('una respuesta fuera de 2xx lanza PushApiException', () async {
    final api = apiReturning(500);
    expect(
      () => api.reportStatus(
          phone: '+56911111111', id: 'n1', status: PushStatus.read),
      throwsA(isA<PushApiException>()),
    );
  });

  test('una URL vacia lanza PushApiException sin hacer la solicitud', () async {
    requests = [];
    final api = PushApi(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('', 200);
      }),
      tokenUrl: '',
      statusUrl: '',
      notificationsUrl: '',
    );
    await expectLater(
      api.registerDevice(phone: '1', fid: 'f', platform: 'ios'),
      throwsA(isA<PushApiException>()),
    );
    expect(requests, isEmpty);
  });
}
