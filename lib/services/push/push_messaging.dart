import 'package:amaia/services/push/push_message.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

abstract class PushMessaging {
  Future<void> register();

  Stream<String> get onRegistered;

  Stream<PushMessage> get onMessage;

  Stream<PushMessage> get onMessageOpenedApp;

  Future<PushMessage?> getInitialMessage();

  Future<void> requestPermission();
}

PushMessage? pushMessageFromRemote(RemoteMessage message) {
  return PushMessage.fromData(
    message.data,
    title: message.notification?.title,
    body: message.notification?.body,
  );
}

class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging(this._messaging);

  final FirebaseMessaging _messaging;

  Future<void> configureForegroundPresentation() {
    return _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      sound: true,
      badge: true,
    );
  }

  @override
  Future<void> register() => _messaging.register();

  @override
  Stream<String> get onRegistered => _messaging.onRegistered;

  @override
  Stream<PushMessage> get onMessage => _mapped(FirebaseMessaging.onMessage);

  @override
  Stream<PushMessage> get onMessageOpenedApp =>
      _mapped(FirebaseMessaging.onMessageOpenedApp);

  @override
  Future<PushMessage?> getInitialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : pushMessageFromRemote(message);
  }

  @override
  Future<void> requestPermission() async {
    await _messaging.requestPermission(alert: true, sound: true, badge: true);
  }

  Stream<PushMessage> _mapped(Stream<RemoteMessage> source) => source
      .map(pushMessageFromRemote)
      .where((message) => message != null)
      .cast<PushMessage>();
}

class DisabledPushMessaging implements PushMessaging {
  const DisabledPushMessaging();

  @override
  Future<void> register() async {}

  @override
  Stream<String> get onRegistered => const Stream.empty();

  @override
  Stream<PushMessage> get onMessage => const Stream.empty();

  @override
  Stream<PushMessage> get onMessageOpenedApp => const Stream.empty();

  @override
  Future<PushMessage?> getInitialMessage() async => null;

  @override
  Future<void> requestPermission() async {}
}
