import 'dart:convert';

import 'package:amaia/db/database_helper.dart';
import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_api.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/services/reminders/reminders_store.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:logger/logger.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const String testPhone = '+56912345678';

class FakeAmaia {
  final Map<String, Map<String, dynamic>> stored = {};
  final List<Map<String, dynamic>> requests = [];
  bool offline = false;
  int? failStatus;
  String? failError;
  Map<String, String>? failFields;
  int _nextId = 100;

  late final RemindersApi api = RemindersApi(
    client: MockClient(_handle),
    url: 'https://www.api.test/recordatorios',
  );

  List<String> get actions =>
      requests.map((request) => request['action'] as String).toList();

  Map<String, dynamic> seed(Reminder reminder, {String origin = 'web'}) {
    final json = {
      'id': _nextId++,
      'uuid': reminder.uuid,
      'category': reminder.category.wire,
      'recurrence': reminder.kind.wire,
      'title': reminder.title,
      'comment': reminder.comment,
      'date': reminder.date,
      'time': reminder.time,
      'days': ReminderDays.toWire(reminder.days),
      'state': reminder.state.wire,
      'origin': origin,
      'version': 1,
    };
    stored[reminder.uuid] = json;
    return json;
  }

  void failNext(int status, {String? error, Map<String, String>? fields}) {
    failStatus = status;
    failError = error;
    failFields = fields;
  }

  Future<http.Response> _handle(http.Request request) async {
    if (offline) throw http.ClientException('sin red');
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    requests.add(body);
    final status = failStatus;
    if (status != null) {
      final error = failError;
      final fields = failFields;
      failStatus = null;
      failError = null;
      failFields = null;
      return _json(status, {
        'status': 'error',
        if (error != null) 'error': error,
        if (fields != null) 'errors': fields,
      });
    }
    final uuid = body['uuid'] as String?;
    switch (body['action']) {
      case 'list':
        return _json(200, {
          'status': 'ok',
          'reminders': stored.values
              .where((json) =>
                  json['state'] == 'active' || json['state'] == 'paused')
              .toList(),
        });
      case 'create':
        final duplicate = stored.containsKey(uuid);
        if (!duplicate) {
          stored[uuid!] = {
            'id': _nextId++,
            'uuid': uuid,
            ..._content(body),
            'state': 'active',
            'origin': 'app',
            'version': 1,
          };
        }
        return _json(200, {
          'status': 'ok',
          'saved': true,
          'duplicate': duplicate,
          'reminder': stored[uuid],
        });
      case 'update':
        final json = stored[uuid];
        if (json == null) {
          return _json(404, {'status': 'error', 'error': 'reminder_not_found'});
        }
        if (json['state'] == 'deleted' || json['state'] == 'completed') {
          return _json(409, {'status': 'error', 'error': 'invalid_state'});
        }
        final version = body['version'];
        final content = _content(body);
        final same = content.entries
            .every((e) => jsonEncode(json[e.key]) == jsonEncode(e.value));
        if (same) {
          return _json(
              200, {'status': 'ok', 'changed': false, 'reminder': json});
        }
        if (version != null && version != json['version']) {
          return _json(
              409, {'status': 'error', 'error': 'conflict', 'reminder': json});
        }
        json
          ..addAll(content)
          ..['version'] = (json['version'] as int) + 1;
        return _json(200, {'status': 'ok', 'changed': true, 'reminder': json});
      default:
        final json = stored[uuid];
        if (json == null) {
          return _json(404, {'status': 'error', 'error': 'reminder_not_found'});
        }
        json['state'] = switch (body['action']) {
          'pause' => 'paused',
          'resume' => 'active',
          _ => 'deleted',
        };
        json['version'] = (json['version'] as int) + 1;
        return _json(200, {'status': 'ok', 'reminder': json});
    }
  }

  Map<String, dynamic> _content(Map<String, dynamic> body) {
    final title = body['title'] as String;
    final once = body['recurrence'] == 'once';
    return {
      'category': body['category'],
      'recurrence': body['recurrence'],
      'title': body['category'] == 'medication' &&
              !title.toLowerCase().startsWith('tomar')
          ? 'Tomar $title'
          : title,
      'comment': once ? body['comment'] : null,
      'date': once ? body['date'] : null,
      'time': body['time'],
      'days': once ? [] : body['days'] ?? [],
    };
  }

  http.Response _json(int status, Object body) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);
}

Future<Database> openTestDatabase() {
  sqfliteFfiInit();
  return databaseFactoryFfi.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: DatabaseHelper.version,
      singleInstance: false,
      onCreate: DatabaseHelper.onCreate,
      onUpgrade: DatabaseHelper.onUpgrade,
    ),
  );
}

RemindersRepository testRepository(
  FakeAmaia amaia,
  Database db, {
  String? phone = testPhone,
}) =>
    RemindersRepository(
      api: amaia.api,
      store: RemindersStore(() async => db),
      phone: () async => phone,
      logger: Logger(level: Level.off),
    );

Reminder medication(String uuid, {String title = 'Losartán'}) => Reminder(
      uuid: uuid,
      category: ReminderCategory.medicamento,
      kind: ReminderKind.recurrente,
      title: title,
      time: '08:00',
      days: const ['lun', 'mie', 'vie'],
    );

Reminder appointment(String uuid,
        {String date = '2027-03-10', String time = '10:30'}) =>
    Reminder(
      uuid: uuid,
      category: ReminderCategory.medico,
      kind: ReminderKind.unico,
      title: 'Control con el Dr. Rojas',
      comment: 'Llevar exámenes',
      date: date,
      time: time,
    );

class FakeReminders implements RemindersSource {
  FakeReminders([List<Reminder>? items]) : _reminders = ValueNotifier(items);

  final ValueNotifier<List<Reminder>?> _reminders;
  final ValueNotifier<bool> _offline = ValueNotifier(false);
  final List<String> calls = [];
  final List<Reminder> edited = [];
  ReminderChangeOutcome changeOutcome = ReminderChangeOutcome.done;
  ReminderCreateOutcome createOutcome = ReminderCreateOutcome.saved;
  String Function(Reminder draft)? savedTitle;
  int syncs = 0;

  set offlineValue(bool value) => _offline.value = value;

  set items(List<Reminder>? value) => _reminders.value = value;

  @override
  ValueListenable<List<Reminder>?> get reminders => _reminders;

  @override
  ValueListenable<bool> get offline => _offline;

  @override
  Future<void> sync() async {
    syncs++;
    _reminders.value ??= [];
  }

  @override
  Future<ReminderCreateResult> create(Reminder draft) async {
    calls.add('crear ${draft.title}');
    final title = savedTitle?.call(draft) ?? draft.title;
    final saved = Reminder(
      uuid: draft.uuid,
      category: draft.category,
      kind: draft.kind,
      title: title,
      comment: draft.comment,
      date: draft.date,
      time: draft.time,
      days: draft.days,
      sync: createOutcome == ReminderCreateOutcome.saved
          ? ReminderSync.synced
          : ReminderSync.pending,
    );
    _reminders.value = [...?_reminders.value, saved];
    return ReminderCreateResult(createOutcome, saved);
  }

  @override
  Future<ReminderChangeOutcome> pause(Reminder reminder) async {
    calls.add('pausar ${reminder.uuid}');
    return changeOutcome;
  }

  @override
  Future<ReminderChangeOutcome> resume(Reminder reminder) async {
    calls.add('reanudar ${reminder.uuid}');
    return changeOutcome;
  }

  @override
  Future<ReminderChangeOutcome> update(Reminder reminder) async {
    calls.add('editar ${reminder.uuid} ${reminder.time}');
    edited.add(reminder);
    if (changeOutcome == ReminderChangeOutcome.done) {
      _reminders.value = [
        for (final item in _reminders.value ?? const <Reminder>[])
          item.uuid == reminder.uuid ? reminder : item,
      ];
    }
    return changeOutcome;
  }

  @override
  Future<ReminderChangeOutcome> delete(Reminder reminder) async {
    calls.add('borrar ${reminder.uuid}');
    if (changeOutcome == ReminderChangeOutcome.done) {
      _reminders.value = _reminders.value
          ?.where((item) => item.uuid != reminder.uuid)
          .toList();
    }
    return changeOutcome;
  }
}
