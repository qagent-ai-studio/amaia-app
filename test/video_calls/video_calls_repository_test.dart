import 'dart:convert';

import 'package:amaia/services/video_calls/video_calls_api.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logger/logger.dart';

import 'video_calls_fakes.dart';

class _Server {
  List<Map<String, Object?>> calls = [];
  int deleteStatus = 200;
  Map<String, Object?> deleteBody = {'status': 'success'};
  bool offline = false;
  int lists = 0;

  Future<http.Response> handle(http.Request request) async {
    if (offline) throw http.ClientException('sin red');
    if (request.url.path.endsWith('eliminar.php')) {
      return http.Response(jsonEncode(deleteBody), deleteStatus);
    }
    lists++;
    return http.Response(jsonEncode(calls), 200);
  }
}

void main() {
  late _Server server;

  VideoCallsRepository repository({String? phone = '+56912345678'}) =>
      VideoCallsRepository(
        api: VideoCallsApi(
          client: MockClient(server.handle),
          listUrl: 'https://www.api.test/videollamadas.php',
          deleteUrl: 'https://www.api.test/videollamadas-eliminar.php',
        ),
        phone: () async => phone,
        logger: Logger(level: Level.off),
      );

  Map<String, Object?> json(String uuid, String date) =>
      {'uuid': uuid, 'title': 'Reserva', 'date': date, 'comment': ''};

  setUp(() => server = _Server());

  test('sync ordena por inicio, la mas proxima primero', () async {
    server.calls = [
      json('b', '2027-03-11T13:00:00Z'),
      json('a', '2027-03-10T13:00:00Z'),
    ];
    final repo = repository();

    await repo.sync();

    expect(repo.calls.value.map((call) => call.uuid), ['a', 'b']);
  });

  test('sin telefono la lista queda vacia y no consulta', () async {
    server.calls = [json('a', '2027-03-10T13:00:00Z')];
    final repo = repository(phone: null);

    await repo.sync();

    expect(repo.calls.value, isEmpty);
    expect(server.lists, 0);
  });

  test('sin conexion conserva la ultima lista', () async {
    server.calls = [json('a', '2027-03-10T13:00:00Z')];
    final repo = repository();
    await repo.sync();

    server.offline = true;
    await repo.sync();

    expect(repo.calls.value.single.uuid, 'a');
  });

  test('cancelar la quita y vuelve a pedir la lista', () async {
    server.calls = [
      json('a', '2027-03-10T13:00:00Z'),
      json('b', '2027-03-11T13:00:00Z'),
    ];
    final repo = repository();
    await repo.sync();
    server.calls = [json('b', '2027-03-11T13:00:00Z')];

    final outcome = await repo.cancel(videoCall('a'));

    expect(outcome, VideoCallCancelOutcome.done);
    expect(repo.calls.value.map((call) => call.uuid), ['b']);
    await repo.sync();
    expect(server.lists, greaterThanOrEqualTo(2));
  });

  for (final (status, error, expected, removed) in [
    (404, 'not_found', VideoCallCancelOutcome.gone, true),
    (409, 'invalid_state', VideoCallCancelOutcome.locked, false),
    (500, 'internal_error', VideoCallCancelOutcome.failed, false),
    (400, 'invalid_uuid', VideoCallCancelOutcome.failed, false),
  ]) {
    test('$status $error da $expected', () async {
      server.calls = [json('a', '2027-03-10T13:00:00Z')];
      final repo = repository();
      await repo.sync();
      if (removed) server.calls = [];
      server
        ..deleteStatus = status
        ..deleteBody = {'status': 'error', 'error': error};

      final outcome = await repo.cancel(videoCall('a'));

      expect(outcome, expected);
      if (removed) {
        expect(repo.calls.value, isEmpty);
      } else {
        expect(repo.calls.value.single.uuid, 'a');
      }
    });
  }

  test('sin conexion no cancela ni quita', () async {
    server.calls = [json('a', '2027-03-10T13:00:00Z')];
    final repo = repository();
    await repo.sync();
    server.offline = true;

    expect(await repo.cancel(videoCall('a')), VideoCallCancelOutcome.offline);
    expect(repo.calls.value.single.uuid, 'a');
  });
}
