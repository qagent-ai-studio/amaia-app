import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/schedule_conflicts.dart';
import 'package:amaia/services/video_calls/video_call.dart';
import 'package:flutter_test/flutter_test.dart';

import '../video_calls/video_calls_fakes.dart';

final DateTime _now = DateTime(2027, 1, 1, 12);

Reminder _once(
  String uuid, {
  String date = '2027-01-05',
  String time = '10:00',
  ReminderCategory category = ReminderCategory.medico,
  ReminderState state = ReminderState.activo,
  ReminderSync sync = ReminderSync.synced,
}) =>
    Reminder(
      uuid: uuid,
      category: category,
      kind: ReminderKind.unico,
      title: uuid,
      date: date,
      time: time,
      state: state,
      sync: sync,
    );

Reminder _weekly(
  String uuid,
  List<String> days, {
  String time = '10:00',
  ReminderCategory category = ReminderCategory.otro,
}) =>
    Reminder(
      uuid: uuid,
      category: category,
      kind: ReminderKind.recurrente,
      title: uuid,
      time: time,
      days: days,
      sync: ReminderSync.synced,
    );

List<String> _find(
  Reminder draft, {
  List<Reminder> reminders = const [],
  List<VideoCall> calls = const [],
}) =>
    findScheduleConflicts(
      draft: draft,
      reminders: reminders,
      videoCalls: calls,
      now: _now,
    ).map((conflict) => conflict.title).toList();

void main() {
  group('entre recordatorios', () {
    final draft = _once('nuevo');

    for (final (name, draft, other, matches) in [
      ('unicos a la misma hora', draft, _once('a'), true),
      ('unicos en otro dia', draft, _once('a', date: '2027-01-06'), false),
      ('cinco minutos despues', draft, _once('a', time: '10:05'), false),
      ('unico y repetido ese dia', draft, _weekly('a', ['mar']), true),
      ('unico y repetido otro dia', draft, _weekly('a', ['lun']), false),
      ('repetido y unico', _weekly('n', ['mar']), _once('a'), true),
      (
        'repetidos con un dia en comun',
        _weekly('n', ['lun', 'mie']),
        _weekly('a', ['mie', 'vie']),
        true
      ),
      (
        'repetidos sin dias en comun',
        _weekly('n', ['lun']),
        _weekly('a', ['mar']),
        false
      ),
      ('pausado', draft, _once('a', state: ReminderState.pausado), false),
      ('rechazado', draft, _once('a', sync: ReminderSync.rejected), false),
      ('pendiente', draft, _once('a', sync: ReminderSync.pending), true),
      ('el mismo uuid', draft, _once('nuevo'), false),
      (
        'uno que ya paso',
        _weekly('n', ['vie']),
        _once('a', date: '2027-01-01'),
        false
      ),
      (
        'dos medicamentos',
        _weekly('n', ['mar'], category: ReminderCategory.medicamento),
        _weekly('a', ['mar'], category: ReminderCategory.medicamento),
        false
      ),
      (
        'medicamento y cita',
        draft,
        _weekly('a', ['mar'], category: ReminderCategory.medicamento),
        true
      ),
    ]) {
      test('$name: ${matches ? 'coincide' : 'no coincide'}', () {
        expect(_find(draft, reminders: [other]), matches ? ['a'] : isEmpty);
      });
    }

    test('un borrador pausado no coincide con nada', () {
      expect(
        _find(_once('n', state: ReminderState.pausado),
            reminders: [_once('a')]),
        isEmpty,
      );
    });
  });

  group('con videollamadas', () {
    VideoCall call(DateTime start) => videoCall('v', title: 'v', start: start);

    for (final (time, matches) in [
      ('09:30', false),
      ('09:31', true),
      ('09:45', true),
      ('10:00', true),
      ('10:15', true),
      ('10:29', true),
      ('10:30', false),
    ]) {
      test('a las $time con una llamada a las 10:00', () {
        final calls = [call(DateTime(2027, 1, 5, 10))];
        final expected = matches ? ['v'] : isEmpty;
        expect(_find(_once('n', time: time), calls: calls), expected);
        expect(
            _find(_weekly('n', ['mar'], time: time), calls: calls), expected);
      });
    }

    test('un repetido de otro dia no coincide', () {
      expect(
        _find(_weekly('n', ['lun']), calls: [call(DateTime(2027, 1, 5, 10))]),
        isEmpty,
      );
    });

    test('un repetido coincide cruzando la medianoche', () {
      expect(
        _find(_weekly('n', ['lun'], time: '23:50'),
            calls: [call(DateTime(2027, 1, 5, 0, 10))]),
        ['v'],
      );
      expect(
        _find(_weekly('n', ['mie'], time: '00:05'),
            calls: [call(DateTime(2027, 1, 5, 23, 50))]),
        ['v'],
      );
    });

    test('compara en hora local una fecha que llega en UTC', () {
      final start = DateTime(2027, 1, 5, 10).toUtc().toIso8601String();
      final parsed =
          VideoCall.fromJson({'uuid': 'v', 'title': 'v', 'date': start})!;
      expect(parsed.start.isUtc, isTrue);
      expect(_find(_once('n'), calls: [parsed]), ['v']);
    });

    test('una llamada que ya paso no coincide', () {
      expect(
        _find(_weekly('n', ['vie']), calls: [call(DateTime(2027, 1, 1, 10))]),
        isEmpty,
      );
    });

    test('tambien cuenta para los medicamentos', () {
      expect(
        _find(_weekly('n', ['mar'], category: ReminderCategory.medicamento),
            calls: [call(DateTime(2027, 1, 5, 10))]),
        ['v'],
      );
    });
  });

  test('ordena las coincidencias por hora', () {
    expect(
      _find(
        _once('n'),
        reminders: [_once('b'), _once('a')],
        calls: [
          videoCall('v', title: 'antes', start: DateTime(2027, 1, 5, 9, 40)),
        ],
      ),
      ['antes', 'a', 'b'],
    );
  });
}
