import 'package:amaia/services/push/push_message.dart';
import 'package:amaia/services/push/push_notification_item.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('una push con recordatorio_id es un recordatorio', () {
    final message = PushMessage.fromData(
        {'id': 'n1', 'group': 'g1', 'recordatorio_id': '188'});
    expect(message!.reminderId, 188);
    expect(message.type, PushNotificationType.reminder);
  });

  test('recordatorio_id numerico tambien se reconoce', () {
    final message = PushMessage.fromData({'id': 'n1', 'recordatorio_id': 188});
    expect(message!.reminderId, 188);
  });

  test('una push sin recordatorio_id es informativa', () {
    final message = PushMessage.fromData({'id': 'n2', 'group': 'g2'});
    expect(message!.reminderId, isNull);
    expect(message.type, PushNotificationType.info);
  });

  test('un recordatorio_id invalido se trata como informativa', () {
    final message =
        PushMessage.fromData({'id': 'n3', 'recordatorio_id': 'abc'});
    expect(message!.type, PushNotificationType.info);
  });
}
