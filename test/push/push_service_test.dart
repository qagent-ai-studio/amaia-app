import 'dart:convert';

import 'package:amaia/services/push/push_bootstrap.dart';
import 'package:amaia/services/push/push_message.dart';
import 'package:amaia/services/push/push_presenter.dart';
import 'package:amaia/services/push/push_notification_item.dart';
import 'package:amaia/services/push/push_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';

import 'push_fakes.dart';

void main() {
  late FakeMessaging messaging;
  late FakePreferences preferences;
  late FakePresenter presenter;
  late FakeServer server;

  setUp(() {
    messaging = FakeMessaging();
    preferences = FakePreferences(storedPhone: '+56911111111');
    presenter = FakePresenter();
    server = FakeServer();
  });

  Future<PushService> service({
    bool isIOS = false,
    Future<void> Function()? onRemindersChange,
    Duration registrationRetryDelay = Duration.zero,
  }) async =>
      PushService(
        messaging: messaging,
        api: server.api(),
        store: await memoryStore(),
        preferences: preferences,
        isIOS: isIOS,
        presenter: isIOS ? null : presenter,
        onRemindersChange: onRemindersChange,
        logger: Logger(level: Level.off),
        registrationRetryDelay: registrationRetryDelay,
      );

  const message = PushMessage(
      id: 'n1', group: 'recordatorio-7', title: 'Recordatorio', body: 'Hoy');

  group('registro del dispositivo', () {
    test('al abrir la app registra el identificador guardado y pide uno nuevo',
        () async {
      preferences.storedRegistrationId = 'fid-guardado';
      final push = await service();
      await push.start();

      expect(server.tokenBodies.first, {
        'phone': '+56911111111',
        'fid': 'fid-guardado',
        'platform': 'android',
      });
      expect(messaging.registerCalls, 1);
    });

    test('un identificador nuevo se guarda y se registra con el telefono',
        () async {
      messaging.idOnRegister = 'fid-nuevo';
      final push = await service(isIOS: true);
      await push.start();
      await pumpEventQueue();

      expect(preferences.storedRegistrationId, 'fid-nuevo');
      expect(server.tokenBodies.last,
          {'phone': '+56911111111', 'fid': 'fid-nuevo', 'platform': 'ios'});
    });

    test('no repite un registro que ya salio bien en la misma sesion',
        () async {
      preferences.storedRegistrationId = 'fid-1';
      messaging.idOnRegister = 'fid-1';
      final push = await service();
      await push.start();
      await pumpEventQueue();
      expect(server.tokenBodies, hasLength(1));

      messaging.registered.add('fid-2');
      await pumpEventQueue();
      expect(server.tokenBodies.last['fid'], 'fid-2');
      expect(server.tokenBodies, hasLength(2));
    });

    test('sin telefono validado no envia nada', () async {
      preferences.storedPhone = null;
      messaging.idOnRegister = 'fid-1';
      final push = await service();
      await push.start();
      await pumpEventQueue();

      expect(server.tokenBodies, isEmpty);
      expect(preferences.storedRegistrationId, 'fid-1');
    });

    test('al validar el telefono registra el identificador ya obtenido',
        () async {
      preferences.storedPhone = null;
      messaging.idOnRegister = 'fid-1';
      final push = await service();
      await push.start();
      await pumpEventQueue();

      preferences.storedPhone = '+56922222222';
      await push.onPhoneValidated();
      await pumpEventQueue();

      expect(server.tokenBodies.first['phone'], '+56922222222');
      expect(server.tokenBodies.first['fid'], 'fid-1');
    });

    test(
        'si el registro y su reintento fallan se reintenta en el siguiente '
        'arranque', () async {
      preferences.storedRegistrationId = 'fid-1';
      server.online = false;
      final first = await service();
      await first.start();
      await pumpEventQueue();
      expect(server.tokenBodies, isEmpty);

      server.online = true;
      final second = await service();
      await second.start();
      expect(server.tokenBodies.single['fid'], 'fid-1');
    });
  });

  group('reintento del registro', () {
    Future<void> waitForRetry() =>
        Future<void>.delayed(const Duration(milliseconds: 100));

    test('si el primer envio falla, el reintento lo registra', () async {
      preferences.storedRegistrationId = 'fid-1';
      server.tokenFailures = 1;
      final push = await service(
          registrationRetryDelay: const Duration(milliseconds: 20));
      await push.start();
      expect(server.tokenBodies, hasLength(1));

      await waitForRetry();
      expect(server.tokenBodies, hasLength(2));
      expect(server.tokenBodies.last['fid'], 'fid-1');

      await push.registerDevice();
      expect(server.tokenBodies, hasLength(2));
    });

    test('si el envio y el reintento fallan no hay un tercer envio', () async {
      preferences.storedRegistrationId = 'fid-1';
      server.tokenFailures = 5;
      final push = await service(
          registrationRetryDelay: const Duration(milliseconds: 20));
      await push.start();
      await waitForRetry();
      await waitForRetry();

      expect(server.tokenBodies, hasLength(2));
    });

    test('si el primer envio sale bien no hay reintento', () async {
      preferences.storedRegistrationId = 'fid-1';
      final push = await service(
          registrationRetryDelay: const Duration(milliseconds: 20));
      await push.start();
      await waitForRetry();

      expect(server.tokenBodies, hasLength(1));
    });

    test('no reintenta si otro envio ya registro la misma clave', () async {
      preferences.storedRegistrationId = 'fid-1';
      server.tokenFailures = 1;
      final push = await service(
          registrationRetryDelay: const Duration(milliseconds: 50));
      await push.start();
      await push.registerDevice();
      expect(server.tokenBodies, hasLength(2));

      await waitForRetry();
      expect(server.tokenBodies, hasLength(2));
    });

    test('no reintenta con un FID que Firebase ya reemplazo', () async {
      preferences.storedRegistrationId = 'fid-1';
      server.tokenFailures = 2;
      final push = await service(
          registrationRetryDelay: const Duration(milliseconds: 50));
      await push.start();
      messaging.registered.add('fid-2');
      await pumpEventQueue();

      await waitForRetry();
      final fids = server.tokenBodies.map((body) => body['fid']).toList();
      expect(fids, ['fid-1', 'fid-2', 'fid-2']);
    });

    test(
        'al validar el telefono no espera el reintento para registrarse en '
        'Firebase', () async {
      preferences.storedPhone = null;
      preferences.storedRegistrationId = 'fid-1';
      final push =
          await service(registrationRetryDelay: const Duration(hours: 1));
      await push.start();
      final registerCallsBefore = messaging.registerCalls;

      preferences.storedPhone = '+56922222222';
      server.online = false;
      await push.onPhoneValidated().timeout(const Duration(seconds: 2));

      expect(messaging.registerCalls, registerCallsBefore + 1);
    });
  });

  test('al validar el telefono comparte la configuracion con la extension',
      () async {
    var syncs = 0;
    final push = PushService(
      messaging: messaging,
      api: server.api(),
      store: await memoryStore(),
      preferences: preferences,
      isIOS: true,
      syncSharedConfig: () async => syncs++,
      logger: Logger(level: Level.off),
    );
    await push.onPhoneValidated();
    expect(syncs, 1);
  });

  group('permiso de notificaciones', () {
    test('se pide al validar el telefono', () async {
      final push = await service();
      await push.onPhoneValidated();
      expect(messaging.permissionRequests, 1);
      expect(preferences.requested, isTrue);
    });

    test('se pide una vez a los usuarios existentes al abrir la app', () async {
      final push = await service();
      await push.start();
      await push.start();
      expect(messaging.permissionRequests, 1);
    });

    test('rechazarlo no impide registrar el dispositivo', () async {
      preferences.storedRegistrationId = 'fid-1';
      final push = await service();
      await push.onPhoneValidated();
      expect(server.tokenBodies.single['fid'], 'fid-1');
    });
  });

  group('cantidad de no leidas', () {
    Map<String, Object?> notice(String id, {bool read = false}) => {
          'id': id,
          'title': 'Aviso $id',
          'body': 'Texto $id',
          'sent_at': '2026-11-26T15:00:00Z',
          'read': read,
        };

    test('una push en primer plano actualiza la marca sin abrir la bandeja',
        () async {
      final push = await service();
      server.notifications = [notice('n1'), notice('n0', read: true)];
      await push.handleForegroundMessage(message);
      expect(push.unreadCount.value, 1);
    });

    test('al arrancar la marca refleja las no leidas del servidor', () async {
      server.notifications = [notice('a'), notice('b')];
      final push = await service();
      await push.start();
      expect(push.unreadCount.value, 2);
    });

    test('no cuenta las que tienen un leido pendiente de informar', () async {
      server.notifications = [notice('a'), notice('b')];
      final push = await service();
      server.online = false;
      await push.markRead('a');
      server.online = true;
      server.notifications = [notice('a'), notice('b')];
      await push.refreshUnreadCount();
      expect(push.unreadCount.value, 1);
    });

    test('sin conexion usa la copia local', () async {
      final push = await service();
      server.online = false;
      await push.refreshUnreadCount();
      expect(push.unreadCount.value, 0);
    });
  });

  group('presentacion y entregado', () {
    test('en Android muestra la notificacion e informa entregado', () async {
      final push = await service();
      await push.handleForegroundMessage(message);

      expect(presenter.shown.single.id, 'n1');
      expect(server.statusBodies.single,
          {'phone': '+56911111111', 'id': 'n1', 'status': 'delivered'});
      expect(push.inboxVersion.value, 1);
    });

    test('en iOS Flutter no muestra ni informa entregado', () async {
      final push = await service(isIOS: true);
      await push.handleForegroundMessage(message);

      expect(presenter.shown, isEmpty);
      expect(server.statusBodies, isEmpty);
      expect(push.inboxVersion.value, 1);
    });

    test('si falla la red la notificacion se muestra igual', () async {
      server.online = false;
      final push = await service();
      await push.handleForegroundMessage(message);
      expect(presenter.shown.single.id, 'n1');
    });

    test(
        'usa el mismo identificador que Firebase para que el group decida el reemplazo',
        () {
      expect(pushNotificationId, 0);
    });

    test('el handler de segundo plano informa entregado solo en Android',
        () async {
      expect(
        await reportDeliveredInBackground(
            message: message,
            api: server.api(),
            phone: '+56911111111',
            isIOS: false),
        isTrue,
      );
      expect(
        await reportDeliveredInBackground(
            message: message,
            api: server.api(),
            phone: '+56911111111',
            isIOS: true),
        isFalse,
      );
      expect(
        await reportDeliveredInBackground(
            message: message, api: server.api(), phone: null, isIOS: false),
        isFalse,
      );
      expect(server.statusBodies.single['status'], 'delivered');
    });
  });

  group('cambio silencioso de recordatorios', () {
    for (final isIOS in [false, true]) {
      test(
          'reminders_change sincroniza sin mostrar ni tocar la bandeja '
          '(${isIOS ? 'iOS' : 'Android'})', () async {
        var syncs = 0;
        final push = await service(
          isIOS: isIOS,
          onRemindersChange: () async => syncs++,
        );
        await push.handleForegroundMessage(const PushMessage.remindersChange());

        expect(syncs, 1);
        expect(presenter.shown, isEmpty);
        expect(server.statusBodies, isEmpty);
        expect(push.inboxVersion.value, 0);
        expect(push.unreadCount.value, 0);
      });
    }

    test('una falla al sincronizar no rompe el manejo del push', () async {
      final push = await service(
        onRemindersChange: () async => throw Exception('sin red'),
      );
      await push.handleForegroundMessage(const PushMessage.remindersChange());
      expect(presenter.shown, isEmpty);
    });

    test('reminders_change que llega por el stream de Firebase sincroniza',
        () async {
      var syncs = 0;
      final push = await service(onRemindersChange: () async => syncs++);
      await push.start();
      messaging.messages.add(const PushMessage.remindersChange());
      await pumpEventQueue();

      expect(syncs, 1);
      expect(presenter.shown, isEmpty);
    });
  });

  group('handler de segundo plano', () {
    test('reminders_change sincroniza en Android y en iOS', () {
      for (final isIOS in [false, true]) {
        expect(
          pushBackgroundAction({'type': 'reminders_change'}, isIOS: isIOS),
          PushBackgroundAction.syncReminders,
        );
      }
    });

    test('reminder e info informan entregado solo en Android', () {
      for (final type in ['reminder', 'info']) {
        final data = {'type': type, 'id': 'x-1', 'reminder_id': '1'};
        expect(pushBackgroundAction(data, isIOS: false),
            PushBackgroundAction.reportDelivered);
        expect(
            pushBackgroundAction(data, isIOS: true), PushBackgroundAction.none);
      }
    });

    test('un push sin id ni tipo conocido no hace nada', () {
      expect(pushBackgroundAction({}, isIOS: false), PushBackgroundAction.none);
    });
  });

  group('leido al tocar', () {
    test('la notificacion que abrio la app se marca como leida', () async {
      messaging.initial = message;
      final push = await service();
      await push.start();

      expect(push.openedNotification.value, 'n1');
      expect(server.statusBodies.last,
          {'phone': '+56911111111', 'id': 'n1', 'status': 'read'});
    });

    test('tocar con la app en segundo plano la marca como leida', () async {
      final push = await service(isIOS: true);
      await push.start();
      messaging.opened.add(message);
      await pumpEventQueue();

      expect(push.openedNotification.value, 'n1');
      expect(server.statusBodies.last['status'], 'read');
    });

    test('tocar una notificacion local de Android la marca como leida',
        () async {
      final push = await service();
      await push.start();
      presenter.onTap!('n1');
      await pumpEventQueue();

      expect(push.openedNotification.value, 'n1');
      expect(server.statusBodies.last['status'], 'read');
    });

    test('la notificacion local que abrio la app se marca como leida',
        () async {
      presenter.payload = 'n9';
      final push = await service();
      await push.start();
      expect(push.openedNotification.value, 'n9');
    });

    test('consumir la apertura limpia el valor', () async {
      final push = await service();
      await push.openNotification('n1');
      push.consumeOpenedNotification();
      expect(push.openedNotification.value, isNull);
    });
  });

  group('leidos pendientes', () {
    test('un leido que falla queda pendiente y se envia despues', () async {
      final push = await service();
      server.online = false;
      await push.markRead('n1');
      expect(server.statusBodies, isEmpty);

      server.online = true;
      await push.flushPendingReads();
      expect(server.statusBodies.single,
          {'phone': '+56911111111', 'id': 'n1', 'status': 'read'});

      await push.flushPendingReads();
      expect(server.statusBodies, hasLength(1));
    });
  });

  group('bandeja', () {
    Map<String, Object?> item(String id, String sentAt, {bool read = false}) =>
        {
          'id': id,
          'title': 'Aviso $id',
          'body': 'Texto $id',
          'sent_at': sentAt,
          'read': read,
        };

    test('con conexion usa el servidor, ordena y cuenta no leidos', () async {
      server.notifications = [
        item('a', '2026-11-10T10:00:00Z', read: true),
        item('b', '2026-11-16T10:00:00Z'),
      ];
      final push = await service();
      final result = await push.loadInbox();

      expect(result.offline, isFalse);
      expect(result.items.map((i) => i.id), ['b', 'a']);
      expect(push.unreadCount.value, 1);
    });

    test('pide por separado las no leidas y las leidas, con limite',
        () async {
      server.notifications = [
        item('a', '2026-11-10T10:00:00Z', read: true),
        item('b', '2026-11-16T10:00:00Z'),
      ];
      final push = await service();
      await push.loadInbox();

      final bodies = server.requests
          .where((r) => r.url.path == '/notifications')
          .map((r) => jsonDecode(r.body) as Map<String, dynamic>)
          .toList();
      expect(bodies.map((b) => b['read']), unorderedEquals([false, true]));
      expect(bodies.every((b) => b['limit'] == 30), isTrue);
      expect(bodies.every((b) => b['phone'] == bodies.first['phone']), isTrue);
    });

    test('sin conexion muestra la ultima copia guardada', () async {
      server.notifications = [item('a', '2026-11-16T10:00:00Z')];
      final push = await service();
      await push.loadInbox();

      server.online = false;
      final result = await push.loadInbox();
      expect(result.offline, isTrue);
      expect(result.items.single.id, 'a');
    });

    test('la copia guardada conserva el tipo de cada notificacion', () async {
      server.notifications = [
        {...item('a', '2026-11-16T10:00:00Z'), 'type': 'reminder'},
        item('b', '2026-11-15T10:00:00Z'),
      ];
      final push = await service();
      await push.loadInbox();

      server.online = false;
      final result = await push.loadInbox();
      expect(result.items.map((i) => i.type),
          [PushNotificationType.reminder, PushNotificationType.info]);
    });

    test('un leido pendiente se muestra como leido', () async {
      server.notifications = [item('a', '2026-11-16T10:00:00Z')];
      final push = await service();
      await push.loadInbox();

      server.online = false;
      await push.markRead('a');
      final offline = await push.loadInbox();
      expect(offline.items.single.read, isTrue);
      expect(push.unreadCount.value, 0);
    });

    test('al abrir la bandeja se reenvian los leidos pendientes', () async {
      final push = await service();
      server.online = false;
      await push.markRead('a');
      server.online = true;
      await push.loadInbox();
      expect(server.statusBodies.single['id'], 'a');
    });
  });
}
