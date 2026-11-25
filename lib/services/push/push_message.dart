import 'package:amaia/services/push/push_notification_item.dart';

enum PushMessageType {
  reminder('reminder'),
  info('info'),
  remindersChange('reminders_change');

  const PushMessageType(this.value);

  final String value;

  static PushMessageType fromValue(Object? value) => values.firstWhere(
        (type) => type.value == value?.toString(),
        orElse: () => info,
      );
}

class PushMessage {
  const PushMessage({
    required this.id,
    required this.group,
    this.kind = PushMessageType.info,
    this.title,
    this.body,
    this.reminderId,
  });

  const PushMessage.remindersChange()
      : id = '',
        group = '',
        kind = PushMessageType.remindersChange,
        title = null,
        body = null,
        reminderId = null;

  final String id;
  final String group;
  final PushMessageType kind;
  final String? title;
  final String? body;
  final int? reminderId;

  bool get isRemindersChange => kind == PushMessageType.remindersChange;

  PushNotificationType get type => kind == PushMessageType.reminder
      ? PushNotificationType.reminder
      : PushNotificationType.info;

  static PushMessage? fromData(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    final kind = PushMessageType.fromValue(data['type']);
    if (kind == PushMessageType.remindersChange) {
      return const PushMessage.remindersChange();
    }
    final id = data['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    final group = data['group']?.toString() ?? '';
    final reminderId = int.tryParse(data['reminder_id']?.toString() ?? '');
    return PushMessage(
      id: id,
      group: group.isEmpty ? id : group,
      kind: kind,
      title: title ?? data['title']?.toString(),
      body: body ?? data['body']?.toString(),
      reminderId: kind == PushMessageType.reminder ? reminderId : null,
    );
  }
}
