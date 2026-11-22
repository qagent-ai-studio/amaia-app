enum ReminderCategory {
  medico('medico'),
  medicamento('medicamento'),
  otro('otro');

  const ReminderCategory(this.value);

  final String value;

  static ReminderCategory fromValue(Object? value) => values.firstWhere(
        (category) => category.value == value?.toString(),
        orElse: () => otro,
      );
}

enum ReminderKind {
  unico('unico'),
  recurrente('recurrente');

  const ReminderKind(this.value);

  final String value;

  static ReminderKind fromValue(Object? value) =>
      value?.toString() == recurrente.value ? recurrente : unico;
}

enum ReminderState {
  activo('activo'),
  pausado('pausado'),
  borrado('borrado'),
  cumplido('cumplido');

  const ReminderState(this.value);

  final String value;

  bool get isGone => this == borrado || this == cumplido;

  static ReminderState fromValue(Object? value) => values.firstWhere(
        (state) => state.value == value?.toString(),
        orElse: () => activo,
      );
}

enum ReminderOrigin {
  app('app'),
  web('web');

  const ReminderOrigin(this.value);

  final String value;

  static ReminderOrigin fromValue(Object? value) =>
      value?.toString() == web.value ? web : app;
}

enum ReminderSync {
  synced('synced'),
  pending('pending'),
  rejected('rejected');

  const ReminderSync(this.value);

  final String value;

  static ReminderSync fromValue(Object? value) => values.firstWhere(
        (sync) => sync.value == value?.toString(),
        orElse: () => synced,
      );
}

abstract final class ReminderDays {
  static const List<String> all = [
    'lun',
    'mar',
    'mie',
    'jue',
    'vie',
    'sab',
    'dom'
  ];

  static List<String> sorted(Iterable<String> days) =>
      all.where(days.contains).toList();
}

class Reminder {
  const Reminder({
    required this.uuid,
    required this.category,
    required this.kind,
    required this.title,
    required this.time,
    this.serverId,
    this.comment,
    this.date,
    this.days = const [],
    this.state = ReminderState.activo,
    this.origin = ReminderOrigin.app,
    this.version = 0,
    this.sync = ReminderSync.pending,
  });

  final String uuid;
  final int? serverId;
  final ReminderCategory category;
  final ReminderKind kind;
  final String title;
  final String? comment;
  final String? date;
  final String time;
  final List<String> days;
  final ReminderState state;
  final ReminderOrigin origin;
  final int version;
  final ReminderSync sync;

  bool get isPaused => state == ReminderState.pausado;

  bool get isOneTime => kind == ReminderKind.unico;

  DateTime? get dateTime {
    final value = date;
    if (value == null) return null;
    return DateTime.tryParse('${value}T$time:00');
  }

  factory Reminder.fromJson(Map<String, dynamic> json) {
    final days = json['dias'];
    return Reminder(
      uuid: json['uuid'].toString(),
      serverId: _toInt(json['id']),
      category: ReminderCategory.fromValue(json['categoria']),
      kind: ReminderKind.fromValue(json['tipo']),
      title: json['titulo']?.toString() ?? '',
      comment: _emptyToNull(json['comentario']),
      date: _emptyToNull(json['fecha']),
      time: json['hora']?.toString() ?? '',
      days: days is List
          ? ReminderDays.sorted(days.map((day) => day.toString()))
          : const [],
      state: ReminderState.fromValue(json['estado']),
      origin: ReminderOrigin.fromValue(json['origen']),
      version: _toInt(json['version']) ?? 0,
      sync: ReminderSync.synced,
    );
  }

  factory Reminder.fromRow(Map<String, Object?> row) {
    final days = row['dias'] as String? ?? '';
    return Reminder(
      uuid: row['uuid'] as String,
      serverId: row['server_id'] as int?,
      category: ReminderCategory.fromValue(row['categoria']),
      kind: ReminderKind.fromValue(row['tipo']),
      title: row['titulo'] as String,
      comment: row['comentario'] as String?,
      date: row['fecha'] as String?,
      time: row['hora'] as String,
      days: days.isEmpty ? const [] : days.split(','),
      state: ReminderState.fromValue(row['estado']),
      origin: ReminderOrigin.fromValue(row['origen']),
      version: row['version'] as int? ?? 0,
      sync: ReminderSync.fromValue(row['sync']),
    );
  }

  Map<String, Object?> toCreateJson(String phone) => {
        'accion': 'crear',
        'phone': phone,
        'uuid': uuid,
        'categoria': category.value,
        'tipo': kind.value,
        'titulo': title,
        'hora': time,
        if (isOneTime) 'fecha': date,
        if (!isOneTime) 'dias': days,
        if (isOneTime && comment != null && comment!.isNotEmpty)
          'comentario': comment,
      };

  Map<String, Object?> toRow() => {
        'uuid': uuid,
        'server_id': serverId,
        'categoria': category.value,
        'tipo': kind.value,
        'titulo': title,
        'comentario': comment,
        'fecha': date,
        'hora': time,
        'dias': days.join(','),
        'estado': state.value,
        'origen': origin.value,
        'version': version,
        'sync': sync.value,
      };

  Reminder copyWith({ReminderSync? sync}) => Reminder(
        uuid: uuid,
        serverId: serverId,
        category: category,
        kind: kind,
        title: title,
        comment: comment,
        date: date,
        time: time,
        days: days,
        state: state,
        origin: origin,
        version: version,
        sync: sync ?? this.sync,
      );

  static int? _toInt(Object? value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static String? _emptyToNull(Object? value) {
    final text = value?.toString();
    return text == null || text.isEmpty ? null : text;
  }
}
