import 'package:amaia/db/database_helper.dart';
import 'package:amaia/services/alive/alive_bootstrap.dart';
import 'package:amaia/services/alive/alive_keys.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:amaia/services/alive/alive_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'alive_fakes.dart';

void main() {
  Map<String, Object> sentAgo(Duration ago,
          [Map<String, Object>? values]) =>
      {
        ...(values ?? connectedValues()),
        AliveKeys.lastSentAt: fixtureNow.subtract(ago).millisecondsSinceEpoch,
      };

  group('periodic', () {
    test('envía si nunca se envió', () async {
      final harness = AliveHarness();
      final result = await (await harness.build()).send(AliveTrigger.periodic);
      expect(result.outcome, AliveOutcome.sent);
      expect(harness.bodies, hasLength(1));
    });

    test('envía a las 11 h 30 por la tolerancia', () async {
      final harness =
          AliveHarness(values: sentAgo(const Duration(hours: 11, minutes: 30)));
      final result = await (await harness.build()).send(AliveTrigger.periodic);
      expect(result.outcome, AliveOutcome.sent);
    });

    test('no envía a las 8 h', () async {
      final harness = AliveHarness(values: sentAgo(const Duration(hours: 8)));
      final result = await (await harness.build()).send(AliveTrigger.periodic);
      expect(result.outcome, AliveOutcome.skipped);
      expect(harness.bodies, isEmpty);
    });

    test('un immediate reciente frena el periodic', () async {
      final harness = AliveHarness(now: fixtureNow);
      final service = await harness.build();
      await service.send(AliveTrigger.immediate);
      harness.now = fixtureNow.add(const Duration(hours: 2));
      final result = await service.send(AliveTrigger.periodic);
      expect(result.outcome, AliveOutcome.skipped);
      expect(harness.bodies, hasLength(1));
    });

    test('un fallo no cuenta para el intervalo', () async {
      final harness = AliveHarness(statusCode: 500);
      final service = await harness.build();
      expect((await service.send(AliveTrigger.periodic)).outcome,
          AliveOutcome.failed);
      expect(harness.prefs.getInt(AliveKeys.lastSentAt), isNull);
      harness.statusCode = 200;
      expect((await service.send(AliveTrigger.periodic)).outcome,
          AliveOutcome.sent);
    });

    test('sin internet envía el SMS y cuenta como envío', () async {
      final harness = AliveHarness(online: false);
      final service = await harness.build();
      expect((await service.send(AliveTrigger.periodic)).outcome,
          AliveOutcome.sms);
      expect(harness.smsCount, 1);
      harness.now = fixtureNow.add(const Duration(hours: 4));
      expect((await service.send(AliveTrigger.periodic)).outcome,
          AliveOutcome.skipped);
      expect(harness.smsCount, 1);
    });

    test('sin teléfono no envía', () async {
      final values = connectedValues()..remove(AliveKeys.phone);
      final harness = AliveHarness(values: values);
      final result = await (await harness.build()).send(AliveTrigger.periodic);
      expect(result.outcome, AliveOutcome.skipped);
      expect(harness.bodies, isEmpty);
    });
  });

  group('immediate', () {
    test('envía siempre aunque se haya enviado hace 10 minutos', () async {
      final harness =
          AliveHarness(values: sentAgo(const Duration(minutes: 10)));
      final result = await (await harness.build()).send(AliveTrigger.immediate);
      expect(result.outcome, AliveOutcome.sent);
      expect(harness.bodies.single['trigger'], 'immediate');
    });

    test('sin internet no envía la señal ni el SMS', () async {
      final harness = AliveHarness(online: false);
      final result = await (await harness.build()).send(AliveTrigger.immediate);
      expect(result.outcome, AliveOutcome.offline);
      expect(harness.smsCount, 0);
      expect(harness.prefs.getInt(AliveKeys.lastSentAt), isNull);
    });

    test('un envío exitoso guarda la hora', () async {
      final harness = AliveHarness();
      await (await harness.build()).send(AliveTrigger.immediate);
      expect(harness.prefs.getInt(AliveKeys.lastSentAt),
          fixtureNow.millisecondsSinceEpoch);
    });
  });

  group('aviso de desconexión pendiente', () {
    Map<String, Object> pending(Duration ago) => {
          ...disconnectedValues(),
          AliveKeys.bleDisconnectPending: true,
          AliveKeys.bleDisconnectedSince:
              fixtureNow.subtract(ago).millisecondsSinceEpoch,
        };

    test('envía ble_disconnected si pasaron 2 minutos', () async {
      final harness = AliveHarness(values: pending(const Duration(minutes: 3)));
      final result = await (await harness.build()).sendPendingDisconnect();
      expect(result.outcome, AliveOutcome.sent);
      expect(harness.bodies.single['trigger'], 'ble_disconnected');
      expect(harness.prefs.getBool(AliveKeys.bleDisconnectPending), isNull);
    });

    test('no envía antes de los 2 minutos', () async {
      final harness =
          AliveHarness(values: pending(const Duration(seconds: 40)));
      final result = await (await harness.build()).sendPendingDisconnect();
      expect(result.outcome, AliveOutcome.skipped);
      expect(harness.prefs.getBool(AliveKeys.bleDisconnectPending), isTrue);
    });

    test('si ya se reconectó, borra la marca sin enviar', () async {
      final values = pending(const Duration(minutes: 5))
        ..[AliveKeys.bleConnected] = true;
      final harness = AliveHarness(values: values);
      final result = await (await harness.build()).sendPendingDisconnect();
      expect(result.outcome, AliveOutcome.skipped);
      expect(harness.bodies, isEmpty);
      expect(harness.prefs.getBool(AliveKeys.bleDisconnectPending), isNull);
    });

    test('si falla, la marca queda para el siguiente intento', () async {
      final harness = AliveHarness(
          values: pending(const Duration(minutes: 3)), online: false);
      final result = await (await harness.build()).sendPendingDisconnect();
      expect(result.outcome, AliveOutcome.offline);
      expect(harness.smsCount, 0);
      expect(harness.prefs.getBool(AliveKeys.bleDisconnectPending), isTrue);
    });
  });

  group('desactivación', () {
    test("status '0' desactiva la app con periodic", () async {
      final harness =
          AliveHarness(responseBody: '{"status":"0","message":"baja"}');
      final result = await (await harness.build()).send(AliveTrigger.periodic);
      expect(result.disabled, isTrue);
      expect(harness.disableCount, 1);
    });

    test("status '0' desactiva la app con immediate", () async {
      final harness = AliveHarness(responseBody: '{"status":0}');
      final result = await (await harness.build()).send(AliveTrigger.immediate);
      expect(result.disabled, isTrue);
      expect(harness.disableCount, 1);
    });

    test("status '1' no desactiva", () async {
      final harness = AliveHarness();
      final result = await (await harness.build()).send(AliveTrigger.immediate);
      expect(result.disabled, isFalse);
      expect(harness.disableCount, 0);
    });

    group('marca en la base', () {
      late DatabaseHelper db;

      setUpAll(() async {
        sqfliteFfiInit();
        databaseFactory = databaseFactoryFfiNoIsolate;
        await databaseFactory
            .deleteDatabase('${await getDatabasesPath()}/amaia.db');
      });

      setUp(() async {
        db = DatabaseHelper();
        final database = await db.database;
        await database.delete('information');
      });

      Future<int?> aliveValue() async =>
          (await db.getItems()).firstOrNull?['value'] as int?;

      test('markAliveDisabled deja value = 2', () async {
        await db.insertItem({'name': 'alive', 'value': 1});
        await markAliveDisabled(db);
        expect(await aliveValue(), 2);
      });

      test('la marca de un emisor nativo desactiva y se borra', () async {
        await db.insertItem({'name': 'alive', 'value': 1});
        SharedPreferences.setMockInitialValues({AliveKeys.disabled: true});
        final prefs = await SharedPreferences.getInstance();
        expect(await applyNativeAliveDisable(prefs, db), isTrue);
        expect(await aliveValue(), 2);
        expect(prefs.getBool(AliveKeys.disabled), isNull);
      });

      test('sin marca nativa no cambia nada', () async {
        await db.insertItem({'name': 'alive', 'value': 1});
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        expect(await applyNativeAliveDisable(prefs, db), isFalse);
        expect(await aliveValue(), 1);
      });
    });
  });
}
