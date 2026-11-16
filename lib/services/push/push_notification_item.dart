class PushNotificationItem {
  const PushNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.sentAt,
    required this.read,
  });

  final String id;
  final String title;
  final String body;
  final DateTime sentAt;
  final bool read;

  factory PushNotificationItem.fromJson(Map<String, dynamic> json) {
    return PushNotificationItem(
      id: json['id'].toString(),
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      sentAt: DateTime.parse(json['sent_at'].toString()).toLocal(),
      read: json['read'] == true,
    );
  }

  factory PushNotificationItem.fromRow(Map<String, Object?> row) {
    return PushNotificationItem(
      id: row['id'] as String,
      title: row['title'] as String,
      body: row['body'] as String,
      sentAt: DateTime.fromMillisecondsSinceEpoch(row['sent_at'] as int),
      read: row['read'] == 1,
    );
  }

  Map<String, Object?> toRow() => {
        'id': id,
        'title': title,
        'body': body,
        'sent_at': sentAt.millisecondsSinceEpoch,
        'read': read ? 1 : 0,
      };

  PushNotificationItem copyWith({bool? read}) => PushNotificationItem(
        id: id,
        title: title,
        body: body,
        sentAt: sentAt,
        read: read ?? this.read,
      );
}
