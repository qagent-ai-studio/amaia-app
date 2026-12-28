class VideoCall {
  const VideoCall({
    required this.uuid,
    required this.title,
    required this.start,
    this.comment = '',
  });

  static VideoCall? fromJson(Map<String, dynamic> json) {
    final uuid = json['uuid']?.toString().trim() ?? '';
    final start = DateTime.tryParse(json['date']?.toString() ?? '');
    if (uuid.isEmpty || start == null) return null;
    final title = json['title']?.toString().trim() ?? '';
    return VideoCall(
      uuid: uuid,
      title: title.isEmpty ? defaultTitle : title,
      start: start.toUtc(),
      comment: json['comment']?.toString().trim() ?? '',
    );
  }

  static const String defaultTitle = 'Videollamada';

  final String uuid;
  final String title;
  final DateTime start;
  final String comment;

  DateTime get localStart => start.toLocal();
}
