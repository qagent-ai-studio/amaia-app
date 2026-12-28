enum PushNotificationType {
  reminder('reminder'),
  info('info');

  const PushNotificationType(this.value);

  final String value;

  static PushNotificationType fromValue(Object? value) =>
      value?.toString() == reminder.value ? reminder : info;
}

class PushNotificationItem {
  const PushNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.sentAt,
    required this.read,
    this.type = PushNotificationType.info,
  });

  final String id;
  final String title;
  final String body;
  final DateTime sentAt;
  final bool read;
  final PushNotificationType type;

  factory PushNotificationItem.fromJson(Map<String, dynamic> json) {
    return PushNotificationItem(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      sentAt: DateTime.parse(json['sent_at'].toString()).toLocal(),
      read: json['read'] == true,
      type: PushNotificationType.fromValue(json['type']),
    );
  }

  factory PushNotificationItem.fromRow(Map<String, Object?> row) {
    return PushNotificationItem(
      id: row['id'] as String,
      title: row['title'] as String,
      body: row['body'] as String,
      sentAt: DateTime.fromMillisecondsSinceEpoch(row['sent_at'] as int),
      read: row['read'] == 1,
      type: PushNotificationType.fromValue(row['type']),
    );
  }

  Map<String, Object?> toRow() => {
        'id': id,
        'title': title,
        'body': body,
        'sent_at': sentAt.millisecondsSinceEpoch,
        'read': read ? 1 : 0,
        'type': type.value,
      };

  PushNotificationItem copyWith({bool? read}) => PushNotificationItem(
        id: id,
        title: title,
        body: body,
        sentAt: sentAt,
        read: read ?? this.read,
        type: type,
      );
}
