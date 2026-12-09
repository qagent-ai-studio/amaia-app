import 'dart:async';
import 'dart:convert';

import 'package:amaia/services/video_calls/video_calls_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const String _listUrl = 'https://www.api.test/api/videollamadas.php';
const String _deleteUrl = 'https://www.api.test/api/videollamadas-eliminar.php';
const String _phone = '+56912345678';

void main() {
  late List<http.Request> requests;

  VideoCallsApi apiReturning(int status, Object? body) {
    requests = [];
    return VideoCallsApi(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response.bytes(
          utf8.encode(body is String ? body : jsonEncode(body)),
          status,
        );
      }),
      listUrl: _listUrl,
      deleteUrl: _deleteUrl,
    );
  }

  Map<String, dynamic> sent() =>
      jsonDecode(requests.single.body) as Map<String, dynamic>;

  group('list', () {
    test('envia el telefono y lee la lista', () async {
      final api = apiReturning(200, [
        {
          'uuid': 'cQrpmwaKYaczS29CtfhZRh',
          'title': 'Reserva de Videollamada',
          'date': '2026-12-02T15:00:00.000Z',
          'comment': 'prueba de comentario',
        },
        {
          'uuid': 'Bn5wR9yH3jL6dF2a',
          'title': 'Reserva de Videollamada',
          'date': '2026-12-03T18:30:00.000Z',
          'comment': '',
        },
      ]);

      final calls = await api.list(_phone);

      expect(requests.single.method, 'POST');
      expect(requests.single.url.toString(), _listUrl);
      expect(requests.single.headers['Content-Type'],
          startsWith('application/json'));
      expect(sent(), {'phone': _phone});
      expect(calls.map((call) => call.uuid),
          ['cQrpmwaKYaczS29CtfhZRh', 'Bn5wR9yH3jL6dF2a']);
      expect(calls.first.start, DateTime.utc(2026, 12, 2, 15));
      expect(calls.first.start.isUtc, isTrue);
      expect(calls.first.comment, 'prueba de comentario');
      expect(calls.last.comment, isEmpty);
    });

    test('una lista vacia no es un error', () async {
      expect(await apiReturning(200, []).list(_phone), isEmpty);
    });

    test('descarta las reservas sin uuid o con fecha invalida', () async {
      final calls = await apiReturning(200, [
        {'uuid': '', 'date': '2026-12-02T15:00:00.000Z'},
        {'uuid': 'a1', 'date': 'mañana'},
        {'uuid': 'a2', 'date': '2026-12-02T15:00:00.000Z', 'title': ''},
      ]).list(_phone);

      expect(calls.single.uuid, 'a2');
      expect(calls.single.title, 'Videollamada');
    });

    test('una respuesta que no es lista es un error', () async {
      await expectLater(
        apiReturning(200, {'status': 'ok'}).list(_phone),
        throwsA(isA<VideoCallsApiException>()
            .having((e) => e.error, 'error', 'respuesta_invalida')),
      );
    });

    test('400 invalid_phone llega con su codigo', () async {
      await expectLater(
        apiReturning(400, {'status': 'error', 'error': 'invalid_phone'})
            .list(_phone),
        throwsA(isA<VideoCallsApiException>()
            .having((e) => e.status, 'status', 400)
            .having((e) => e.error, 'error', 'invalid_phone')
            .having((e) => e.isNetwork, 'isNetwork', isFalse)),
      );
    });
  });

  group('cancel', () {
    test('envia solo el uuid y acepta success', () async {
      final api = apiReturning(200, {'status': 'success'});

      await api.cancel('cQrpmwaKYaczS29CtfhZRh');

      expect(requests.single.url.toString(), _deleteUrl);
      expect(sent(), {'uuid': 'cQrpmwaKYaczS29CtfhZRh'});
    });

    for (final (status, error) in [
      (400, 'invalid_uuid'),
      (404, 'not_found'),
      (409, 'invalid_state'),
      (500, 'internal_error'),
    ]) {
      test('$status $error llega con su codigo', () async {
        await expectLater(
          apiReturning(status, {'status': 'error', 'error': error})
              .cancel('a1'),
          throwsA(isA<VideoCallsApiException>()
              .having((e) => e.status, 'status', status)
              .having((e) => e.error, 'error', error)),
        );
      });
    }

    test('un 200 sin success es un error', () async {
      await expectLater(
        apiReturning(200, {'status': 'error', 'error': 'raro'}).cancel('a1'),
        throwsA(isA<VideoCallsApiException>()
            .having((e) => e.error, 'error', 'raro')),
      );
    });
  });

  test('sin conexion es un error de red', () async {
    final api = VideoCallsApi(
      client: MockClient((_) async => throw http.ClientException('sin red')),
      listUrl: _listUrl,
      deleteUrl: _deleteUrl,
    );

    await expectLater(
      api.cancel('a1'),
      throwsA(isA<VideoCallsApiException>()
          .having((e) => e.isNetwork, 'isNetwork', isTrue)),
    );
  });

  test('la espera agotada es un error de red', () async {
    final api = VideoCallsApi(
      client: MockClient((_) => Completer<http.Response>().future),
      listUrl: _listUrl,
      deleteUrl: _deleteUrl,
      timeout: const Duration(milliseconds: 10),
    );

    await expectLater(
      api.list(_phone),
      throwsA(isA<VideoCallsApiException>()
          .having((e) => e.isNetwork, 'isNetwork', isTrue)),
    );
  });

  test('sin URL configurada no envia nada', () async {
    final api = VideoCallsApi(
      client: MockClient((_) async => fail('no debe enviar')),
      listUrl: '',
      deleteUrl: '',
    );

    await expectLater(
      api.list(_phone),
      throwsA(isA<VideoCallsApiException>()
          .having((e) => e.error, 'error', 'url_no_configurada')
          .having((e) => e.isNetwork, 'isNetwork', isFalse)),
    );
  });
}
