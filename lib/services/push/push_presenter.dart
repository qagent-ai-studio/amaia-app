import 'package:amaia/services/push/push_message.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const String pushChannelId = 'avisos_recordatorios';
const String pushChannelName = 'Avisos y recordatorios';

const int pushNotificationId = 0;

abstract class PushPresenter {
  Future<void> initialize(void Function(String id) onTap);

  Future<String?> launchPayload();

  Future<void> show(PushMessage message);
}

class LocalNotificationsPresenter implements PushPresenter {
  LocalNotificationsPresenter(this._plugin);

  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    pushChannelId,
    pushChannelName,
    description: 'Avisos y recordatorios enviados por la central',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _plugin;

  @override
  Future<void> initialize(void Function(String id) onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = response.payload;
        if (id != null && id.isNotEmpty) onTap(id);
      },
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return null;
    return details?.notificationResponse?.payload;
  }

  @override
  Future<void> show(PushMessage message) {
    return _plugin.show(
      id: pushNotificationId,
      title: message.title,
      body: message.body,
      payload: message.id,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high,
          tag: message.group,
          styleInformation: BigTextStyleInformation(message.body ?? ''),
        ),
      ),
    );
  }
}
