import 'package:amaia/services/push/push_notification_item.dart';

class PushMessage {
  const PushMessage({
    required this.id,
    required this.group,
    this.title,
    this.body,
    this.reminderId,
  });

  final String id;
  final String group;
  final String? title;
  final String? body;
  final int? reminderId;

  PushNotificationType get type => reminderId == null
      ? PushNotificationType.info
      : PushNotificationType.reminder;

  static PushMessage? fromData(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    final id = data['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    final group = data['group']?.toString() ?? '';
    final reminderId = int.tryParse(data['recordatorio_id']?.toString() ?? '');
    return PushMessage(
      id: id,
      group: group.isEmpty ? id : group,
      title: title ?? data['title']?.toString(),
      body: body ?? data['body']?.toString(),
      reminderId: reminderId,
    );
  }
}
