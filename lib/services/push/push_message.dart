class PushMessage {
  const PushMessage({
    required this.id,
    required this.group,
    this.title,
    this.body,
  });

  final String id;
  final String group;
  final String? title;
  final String? body;

  static PushMessage? fromData(
    Map<String, dynamic> data, {
    String? title,
    String? body,
  }) {
    final id = data['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    final group = data['group']?.toString() ?? '';
    return PushMessage(
      id: id,
      group: group.isEmpty ? id : group,
      title: title ?? data['title']?.toString(),
      body: body ?? data['body']?.toString(),
    );
  }
}
