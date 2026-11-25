import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminder_uuid.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> recurrentJson() => {
      'id': 188,
      'uuid': 'a91d0e44-2c7b-4f15-8d3a-6e5b9c1f2a30',
      'category': 'medication',
      'recurrence': 'weekly',
      'title': 'Tomar Losartán',
      'comment': null,
      'date': null,
      'time': '08:00',
      'days': ['fri', 'mon', 'wed'],
      'state': 'active',
      'origin': 'app',
      'version': 1,
      'updated_at': '2026-11-23 10:07:00',
    };

Map<String, dynamic> oneTimeJson() => {
      'id': 190,
      'uuid': '5c0e7b12-0000-4000-8000-000000000001',
      'category': 'medical',
      'recurrence': 'once',
      'title': 'Hora al Dr. Munizaga',
      'comment': 'Llevar exámenes',
      'date': '2026-12-03',
      'time': '10:30',
      'days': [],
      'state': 'paused',
      'origin': 'web',
      'version': 2,
    };

void main() {
  group('Reminder', () {
    test('fromJson interpreta un recurrente y ordena los dias', () {
      final reminder = Reminder.fromJson(recurrentJson());
      expect(reminder.serverId, 188);
      expect(reminder.category, ReminderCategory.medicamento);
      expect(reminder.kind, ReminderKind.recurrente);
      expect(reminder.title, 'Tomar Losartán');
      expect(reminder.days, ['lun', 'mie', 'vie']);
      expect(reminder.state, ReminderState.activo);
      expect(reminder.sync, ReminderSync.synced);
      expect(reminder.dateTime, isNull);
    });

    test('fromJson interpreta un unico de la ficha', () {
      final reminder = Reminder.fromJson(oneTimeJson());
      expect(reminder.isOneTime, isTrue);
      expect(reminder.isPaused, isTrue);
      expect(reminder.origin, ReminderOrigin.web);
      expect(reminder.comment, 'Llevar exámenes');
      expect(reminder.dateTime, DateTime(2026, 12, 3, 10, 30));
    });

    test('ida y vuelta por la base conserva un recurrente', () {
      final reminder = Reminder.fromJson(recurrentJson());
      final back = Reminder.fromRow(reminder.toRow());
      expect(back.toRow(), reminder.toRow());
      expect(back.days, ['lun', 'mie', 'vie']);
    });

    test('ida y vuelta por la base conserva un unico pendiente', () {
      final reminder =
          Reminder.fromJson(oneTimeJson()).copyWith(sync: ReminderSync.pending);
      final back = Reminder.fromRow(reminder.toRow());
      expect(back.toRow(), reminder.toRow());
      expect(back.sync, ReminderSync.pending);
      expect(back.days, isEmpty);
    });

    test('fromJson reconoce deleted y completed como terminados', () {
      for (final state in ['deleted', 'completed']) {
        final reminder =
            Reminder.fromJson({...recurrentJson(), 'state': state});
        expect(reminder.state.isGone, isTrue);
      }
      expect(
          Reminder.fromJson({...recurrentJson(), 'state': 'completed'}).state,
          ReminderState.cumplido);
    });

    test('ida y vuelta API, modelo y fila conserva un recurrente', () {
      final reminder =
          Reminder.fromRow(Reminder.fromJson(recurrentJson()).toRow());
      final json = reminder.toApiJson('+56912345678');
      expect(json['category'], 'medication');
      expect(json['recurrence'], 'weekly');
      expect(json['days'], ['mon', 'wed', 'fri']);
      expect(reminder.toRow()['dias'], 'lun,mie,vie');
    });

    test('ida y vuelta API, modelo y fila conserva un unico', () {
      final reminder =
          Reminder.fromRow(Reminder.fromJson(oneTimeJson()).toRow());
      final json = reminder.toApiJson('+56912345678');
      expect(json['category'], 'medical');
      expect(json['recurrence'], 'once');
      expect(json['date'], '2026-12-03');
      expect(json['comment'], 'Llevar exámenes');
      expect(reminder.toRow()['categoria'], 'medico');
    });

    test('toApiJson de un recurrente lleva days y no date ni comment', () {
      final json = const Reminder(
        uuid: 'u1',
        category: ReminderCategory.medicamento,
        kind: ReminderKind.recurrente,
        title: 'Losartán',
        time: '08:00',
        days: ['lun', 'mie', 'vie'],
        comment: 'no va',
      ).toApiJson('+56912345678');
      expect(json, {
        'action': 'create',
        'phone': '+56912345678',
        'uuid': 'u1',
        'category': 'medication',
        'recurrence': 'weekly',
        'title': 'Losartán',
        'time': '08:00',
        'days': ['mon', 'wed', 'fri'],
      });
    });

    test('toApiJson de un unico lleva date y comment', () {
      final json = const Reminder(
        uuid: 'u2',
        category: ReminderCategory.medico,
        kind: ReminderKind.unico,
        title: 'Control',
        time: '10:30',
        date: '2026-12-03',
        comment: 'Llevar exámenes',
      ).toApiJson('+56912345678');
      expect(json['recurrence'], 'once');
      expect(json['date'], '2026-12-03');
      expect(json['comment'], 'Llevar exámenes');
      expect(json.containsKey('days'), isFalse);
    });

    test('un unico sin comentario no envia el campo', () {
      final json = const Reminder(
        uuid: 'u3',
        category: ReminderCategory.otro,
        kind: ReminderKind.unico,
        title: 'Pagar la luz',
        time: '09:00',
        date: '2026-12-10',
        comment: '',
      ).toApiJson('+56912345678');
      expect(json.containsKey('comment'), isFalse);
    });
  });

  group('generateReminderUuid', () {
    final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');

    test('genera un UUID v4 de 36 caracteres', () {
      final uuid = generateReminderUuid();
      expect(uuid.length, 36);
      expect(uuid, matches(pattern));
    });

    test('no se repite en 1000 generaciones', () {
      final uuids = {for (var i = 0; i < 1000; i++) generateReminderUuid()};
      expect(uuids.length, 1000);
      expect(uuids, everyElement(matches(pattern)));
    });
  });
}
