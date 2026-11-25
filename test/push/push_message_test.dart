import 'package:amaia/services/push/push_message.dart';
import 'package:amaia/services/push/push_notification_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('el push reminder del contrato v2 es un recordatorio', () {
    final message = PushMessage.fromData(
      {
        'type': 'reminder',
        'id': 'r-310',
        'group': 'r-310',
        'reminder_id': '188',
        'occurrence_id': '310',
        'time': '08:00',
        'attempt': '1',
      },
      title: 'Tomar Losartán',
      body: 'Son las 08:00. Toca para confirmar que lo viste.',
    );
    expect(message!.kind, PushMessageType.reminder);
    expect(message.type, PushNotificationType.reminder);
    expect(message.reminderId, 188);
    expect(message.id, 'r-310');
    expect(message.group, 'r-310');
    expect(message.title, 'Tomar Losartán');
  });

  test('reminder_id numerico tambien se reconoce', () {
    final message = PushMessage.fromData(
        {'type': 'reminder', 'id': 'r-1', 'reminder_id': 188});
    expect(message!.reminderId, 188);
  });

  test('el push info del contrato v2 es informativo', () {
    final message = PushMessage.fromData({
      'type': 'info',
      'id': 'm-15',
      'group': 'm-15',
      'message_id': '15',
      'category': 'campaign',
      'test': '0',
    });
    expect(message!.kind, PushMessageType.info);
    expect(message.type, PushNotificationType.info);
    expect(message.reminderId, isNull);
  });

  test('el push reminders_change no necesita id', () {
    final message = PushMessage.fromData({'type': 'reminders_change'});
    expect(message, isNotNull);
    expect(message!.isRemindersChange, isTrue);
    expect(message.type, PushNotificationType.info);
  });

  test('un type desconocido se trata como informativo', () {
    final message = PushMessage.fromData({'type': 'otro', 'id': 'x-1'});
    expect(message!.kind, PushMessageType.info);
    expect(message.type, PushNotificationType.info);
  });

  test('sin type se trata como informativo', () {
    final message = PushMessage.fromData({'id': 'n2', 'group': 'g2'});
    expect(message!.kind, PushMessageType.info);
  });

  test('recordatorio_id ya no se lee', () {
    final message = PushMessage.fromData(
        {'type': 'reminder', 'id': 'r-2', 'recordatorio_id': '188'});
    expect(message!.reminderId, isNull);
  });

  test('un info con reminder_id no se asocia a un recordatorio', () {
    final message = PushMessage.fromData(
        {'type': 'info', 'id': 'm-1', 'reminder_id': '188'});
    expect(message!.reminderId, isNull);
  });

  test('un push sin id que no es reminders_change se descarta', () {
    expect(PushMessage.fromData({'type': 'info'}), isNull);
  });
}
