import 'dart:io';

import 'package:amaia/db/database_helper.dart';
import 'package:amaia/firebase_options.dart';
import 'package:amaia/services/push/push_api.dart';
import 'package:amaia/services/push/push_message.dart';
import 'package:amaia/services/push/push_messaging.dart';
import 'package:amaia/services/push/push_preferences.dart';
import 'package:amaia/services/push/push_presenter.dart';
import 'package:amaia/services/push/push_service.dart';
import 'package:amaia/services/push/push_store.dart';
import 'package:amaia/services/reminders/reminders_bootstrap.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';

PushService? pushService;

const MethodChannel _sharedConfigChannel =
    MethodChannel('com.mistatas.amaia.shared');

enum PushBackgroundAction { syncReminders, reportDelivered, none }

PushBackgroundAction pushBackgroundAction(
  Map<String, dynamic> data, {
  required bool isIOS,
}) {
  final message = PushMessage.fromData(data);
  if (message == null) return PushBackgroundAction.none;
  if (message.isRemindersChange) return PushBackgroundAction.syncReminders;
  return isIOS
      ? PushBackgroundAction.none
      : PushBackgroundAction.reportDelivered;
}

@pragma('vm:entry-point')
Future<void> pushBackgroundHandler(RemoteMessage message) async {
  final action = pushBackgroundAction(message.data, isIOS: Platform.isIOS);
  if (action == PushBackgroundAction.none) return;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await dotenv.load(fileName: '.env');
  if (action == PushBackgroundAction.syncReminders) {
    await syncReminders(createRemindersRepository());
    return;
  }
  final phone = await SharedPushPreferences().phone();
  await reportDeliveredInBackground(
    message: pushMessageFromRemote(message),
    api: PushApi.fromEnv(),
    phone: phone,
    isIOS: false,
  );
}

Future<PushService> createPushService() async {
  final logger = Logger();
  PushMessaging messaging = const DisabledPushMessaging();
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    final firebase = FirebasePushMessaging(FirebaseMessaging.instance);
    FirebaseMessaging.onBackgroundMessage(pushBackgroundHandler);
    if (Platform.isIOS) await firebase.configureForegroundPresentation();
    messaging = firebase;
  } catch (error) {
    logger.w('Firebase no está disponible: $error');
  }

  final service = PushService(
    messaging: messaging,
    api: PushApi.fromEnv(),
    store: PushStore(() => DatabaseHelper().database),
    preferences: SharedPushPreferences(),
    isIOS: Platform.isIOS,
    presenter: Platform.isIOS
        ? null
        : LocalNotificationsPresenter(FlutterLocalNotificationsPlugin()),
    syncSharedConfig: Platform.isIOS
        ? () => _sharedConfigChannel.invokeMethod<void>('syncSharedConfig')
        : null,
    onRemindersChange: () async {
      await syncReminders(remindersRepository);
      await syncVideoCalls(videoCallsRepository);
    },
    logger: logger,
  );
  pushService = service;
  return service;
}

Future<void> startPushService(PushService service) async {
  try {
    await service.start();
  } catch (error) {
    Logger().w('No se pudo iniciar el servicio de notificaciones: $error');
  }
}
