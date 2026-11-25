import 'dart:async';
import 'dart:convert';

import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'reminder_test.dart' show oneTimeJson, recurrentJson;

const String _url = 'https://www.api.test/api/recordatorios-app.php';
const String _phone = '+56912345678';

void main() {
  late List<http.Request> requests;

  RemindersApi apiReturning(int status, Object? body) {
    requests = [];
    return RemindersApi(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response.bytes(
          utf8.encode(body is String ? body : jsonEncode(body)),
          status,
        );
      }),
      url: _url,
    );
  }

  Map<String, dynamic> sent() =>
      jsonDecode(requests.single.body) as Map<String, dynamic>;

  const reminder = Reminder(
    uuid: 'a91d0e44-2c7b-4f15-8d3a-6e5b9c1f2a30',
    category: ReminderCategory.medicamento,
    kind: ReminderKind.recurrente,
    title: 'Losartán',
    time: '08:00',
    days: ['lun', 'mie', 'vie'],
  );

  test('create envia el recordatorio y devuelve lo guardado', () async {
    final api = apiReturning(200, {
      'status': 'ok',
      'saved': true,
      'duplicate': false,
      'reminder': recurrentJson(),
    });
    final result = await api.create(_phone, reminder);

    expect(requests.single.method, 'POST');
    expect(requests.single.url.toString(), _url);
    expect(requests.single.headers['Content-Type'],
        startsWith('application/json'));
    expect(sent()['action'], 'create');
    expect(sent()['phone'], _phone);
    expect(sent()['days'], ['mon', 'wed', 'fri']);
    expect(
        sent().keys,
        isNot(contains(
            anyOf('accion', 'categoria', 'tipo', 'titulo', 'hora', 'dias'))));
    expect(result.saved, isTrue);
    expect(result.duplicate, isFalse);
    expect(result.reminder.title, 'Tomar Losartán');
    expect(result.reminder.serverId, 188);
  });

  test('create repetido devuelve lo que ya estaba guardado', () async {
    final api = apiReturning(200, {
      'status': 'ok',
      'saved': true,
      'duplicate': true,
      'reminder': recurrentJson(),
    });
    final result = await api.create(_phone, reminder);
    expect(result.duplicate, isTrue);
    expect(result.saved, isTrue);
  });

  group('update', () {
    final synced = Reminder.fromJson(recurrentJson());

    test('envia el recordatorio completo con action update y version',
        () async {
      final api = apiReturning(200, {
        'status': 'ok',
        'changed': true,
        'reminder': {...recurrentJson(), 'time': '09:00', 'version': 2},
      });
      final result = await api.update(
        _phone,
        Reminder.fromJson({...recurrentJson(), 'time': '09:00'}),
      );

      expect(sent(), {
        'action': 'update',
        'phone': _phone,
        'uuid': synced.uuid,
        'category': 'medication',
        'recurrence': 'weekly',
        'title': 'Tomar Losartán',
        'time': '09:00',
        'days': ['mon', 'wed', 'fri'],
        'version': 1,
      });
      expect(result.changed, isTrue);
      expect(result.reminder.version, 2);
      expect(result.reminder.time, '09:00');
    });

    test('un unico lleva date y comment y no days', () async {
      final api = apiReturning(200, {
        'status': 'ok',
        'changed': true,
        'reminder': oneTimeJson(),
      });
      await api.update(_phone, Reminder.fromJson(oneTimeJson()));

      expect(sent()['recurrence'], 'once');
      expect(sent()['date'], '2026-12-03');
      expect(sent()['comment'], 'Llevar exámenes');
      expect(sent().containsKey('days'), isFalse);
      expect(sent()['version'], 2);
    });

    test('un reintento sin cambios devuelve changed false', () async {
      final api = apiReturning(200, {
        'status': 'ok',
        'changed': false,
        'reminder': recurrentJson(),
      });
      final result = await api.update(_phone, synced);
      expect(result.changed, isFalse);
      expect(result.reminder.version, 1);
    });

    test('409 conflict trae el recordatorio guardado en AMAIA', () async {
      final api = apiReturning(409, {
        'status': 'error',
        'error': 'conflict',
        'reminder': {...recurrentJson(), 'time': '07:00', 'version': 3},
      });
      await expectLater(
        api.update(_phone, synced),
        throwsA(isA<RemindersApiException>()
            .having((e) => e.error, 'error', 'conflict')
            .having((e) => e.reminder?.time, 'hora', '07:00')
            .having((e) => e.reminder?.version, 'version', 3)),
      );
    });
  });

  test('list envia solo el telefono y devuelve la lista', () async {
    final api = apiReturning(200, {
      'status': 'ok',
      'reminders': [recurrentJson(), oneTimeJson()],
    });
    final list = await api.list(_phone);

    expect(sent(), {'action': 'list', 'phone': _phone});
    expect(list.map((r) => r.serverId), [188, 190]);
  });

  test('list vacia devuelve una lista vacia', () async {
    final api = apiReturning(200, {'status': 'ok', 'reminders': []});
    expect(await api.list(_phone), isEmpty);
  });

  for (final entry in {
    'pause': (RemindersApi api) => api.pause(_phone, 'u1'),
    'resume': (RemindersApi api) => api.resume(_phone, 'u1'),
    'delete': (RemindersApi api) => api.delete(_phone, 'u1'),
  }.entries) {
    test('${entry.key} envia telefono y uuid y devuelve el estado', () async {
      final api = apiReturning(200, {
        'status': 'ok',
        'reminder': {...recurrentJson(), 'state': 'paused', 'version': 2},
      });
      final result = await entry.value(api);
      expect(sent(), {'action': entry.key, 'phone': _phone, 'uuid': 'u1'});
      expect(result.state, ReminderState.pausado);
      expect(result.version, 2);
    });
  }

  for (final entry in {
    400: 'invalid_json',
    404: 'phone_not_enabled',
    405: 'method_not_allowed',
    409: 'conflict',
    413: 'body_too_large',
    500: 'internal_error',
  }.entries) {
    test('${entry.key} ${entry.value} lanza la excepcion con el codigo',
        () async {
      final api =
          apiReturning(entry.key, {'status': 'error', 'error': entry.value});
      await expectLater(
        api.pause(_phone, 'u1'),
        throwsA(isA<RemindersApiException>()
            .having((e) => e.status, 'status', entry.key)
            .having((e) => e.error, 'error', entry.value)
            .having((e) => e.isRetryable, 'reintentable', entry.key >= 500)),
      );
    });
  }

  for (final error in [
    'reminder_not_found',
    'uuid_in_use',
    'invalid_state',
    'already_passed',
  ]) {
    test('$error se distingue por su codigo', () async {
      final status = error == 'reminder_not_found' ? 404 : 409;
      final api = apiReturning(status, {'status': 'error', 'error': error});
      await expectLater(
        api.resume(_phone, 'u1'),
        throwsA(isA<RemindersApiException>()
            .having((e) => e.status, 'status', status)
            .having((e) => e.error, 'error', error)),
      );
    });
  }

  test('422 entrega el motivo por campo', () async {
    final api = apiReturning(422, {
      'status': 'error',
      'errors': {'time': 'Debe ser de 5 en 5', 'date': 'Ya pasó'},
    });
    await expectLater(
      api.create(_phone, reminder),
      throwsA(isA<RemindersApiException>()
          .having((e) => e.status, 'status', 422)
          .having((e) => e.fields, 'fields', {
        'time': 'Debe ser de 5 en 5',
        'date': 'Ya pasó'
      }).having((e) => e.isRetryable, 'reintentable', isFalse)),
    );
  });

  test('un cuerpo que no es JSON no rompe el manejo del error', () async {
    final api = apiReturning(500, '<html>error</html>');
    await expectLater(
      api.list(_phone),
      throwsA(
          isA<RemindersApiException>().having((e) => e.status, 'status', 500)),
    );
  });

  test('una falla de red es una excepcion de red', () async {
    final api = RemindersApi(
      client: MockClient((_) async => throw http.ClientException('sin red')),
      url: _url,
    );
    await expectLater(
      api.list(_phone),
      throwsA(isA<RemindersApiException>()
          .having((e) => e.isNetwork, 'red', isTrue)
          .having((e) => e.isRetryable, 'reintentable', isTrue)),
    );
  });

  test('un tiempo de espera agotado es una excepcion de red', () async {
    final api = RemindersApi(
      client: MockClient((_) => Completer<http.Response>().future),
      url: _url,
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(
      api.list(_phone),
      throwsA(isA<RemindersApiException>()
          .having((e) => e.isNetwork, 'red', isTrue)),
    );
  });

  test('una URL vacia no hace la solicitud', () async {
    requests = [];
    final api = RemindersApi(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('', 200);
      }),
      url: '',
    );
    await expectLater(api.list(_phone), throwsA(isA<RemindersApiException>()));
    expect(requests, isEmpty);
  });
}
