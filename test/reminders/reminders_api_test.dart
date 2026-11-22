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
      'guardado': true,
      'repetido': false,
      'recordatorio': recurrentJson(),
    });
    final result = await api.create(_phone, reminder);

    expect(requests.single.method, 'POST');
    expect(requests.single.url.toString(), _url);
    expect(requests.single.headers['Content-Type'],
        startsWith('application/json'));
    expect(sent()['accion'], 'crear');
    expect(sent()['phone'], _phone);
    expect(sent()['dias'], ['lun', 'mie', 'vie']);
    expect(result.saved, isTrue);
    expect(result.repeated, isFalse);
    expect(result.reminder.title, 'Tomar Losartán');
    expect(result.reminder.serverId, 188);
  });

  test('create repetido devuelve lo que ya estaba guardado', () async {
    final api = apiReturning(200, {
      'status': 'ok',
      'guardado': true,
      'repetido': true,
      'recordatorio': recurrentJson(),
    });
    final result = await api.create(_phone, reminder);
    expect(result.repeated, isTrue);
    expect(result.saved, isTrue);
  });

  test('list envia solo el telefono y devuelve la lista', () async {
    final api = apiReturning(200, {
      'status': 'ok',
      'recordatorios': [recurrentJson(), oneTimeJson()],
    });
    final list = await api.list(_phone);

    expect(sent(), {'accion': 'listar', 'phone': _phone});
    expect(list.map((r) => r.serverId), [188, 190]);
  });

  test('list vacia devuelve una lista vacia', () async {
    final api = apiReturning(200, {'status': 'ok', 'recordatorios': []});
    expect(await api.list(_phone), isEmpty);
  });

  for (final entry in {
    'pausar': (RemindersApi api) => api.pause(_phone, 'u1'),
    'reanudar': (RemindersApi api) => api.resume(_phone, 'u1'),
    'borrar': (RemindersApi api) => api.delete(_phone, 'u1'),
  }.entries) {
    test('${entry.key} envia telefono y uuid y devuelve el estado', () async {
      final api = apiReturning(200, {
        'status': 'ok',
        'recordatorio': {...recurrentJson(), 'estado': 'pausado', 'version': 2},
      });
      final result = await entry.value(api);
      expect(sent(), {'accion': entry.key, 'phone': _phone, 'uuid': 'u1'});
      expect(result.state, ReminderState.pausado);
      expect(result.version, 2);
    });
  }

  for (final entry in {
    400: 'json_invalido',
    404: 'telefono_no_habilitado',
    405: 'metodo_no_permitido',
    409: 'conflicto',
    413: 'cuerpo_muy_grande',
    500: 'error_interno',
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
    'recordatorio_no_encontrado',
    'uuid_en_uso',
    'estado_invalido',
    'ya_paso',
  ]) {
    test('$error se distingue por su codigo', () async {
      final status = error == 'recordatorio_no_encontrado' ? 404 : 409;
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
      'errores': {'hora': 'Debe ser de 5 en 5', 'fecha': 'Ya pasó'},
    });
    await expectLater(
      api.create(_phone, reminder),
      throwsA(isA<RemindersApiException>()
          .having((e) => e.status, 'status', 422)
          .having((e) => e.fields, 'fields', {
        'hora': 'Debe ser de 5 en 5',
        'fecha': 'Ya pasó'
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
