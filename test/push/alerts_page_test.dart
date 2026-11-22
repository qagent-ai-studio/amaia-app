import 'package:amaia/pages/alerts_page.dart';
import 'package:amaia/pages/home_page.dart';
import 'package:amaia/pages/inbox_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../accessibility/a11y_harness.dart';
import 'inbox_page_test.dart' show FakeInbox, item, themed;

const String _remindersContent = 'Contenido de recordatorios';

Widget alertsPage(FakeInbox inbox) => themed(Scaffold(
      body: AlertsPage(
        inbox: inbox,
        reminders: const Center(child: Text(_remindersContent)),
      ),
    ));

Widget shell(FakeInbox inbox) => themed(HomeShell(
      inbox: inbox,
      pages: [
        const Center(child: Text('Contenido')),
        const SizedBox.shrink(),
        const SizedBox.shrink(),
        AlertsPage(
          inbox: inbox,
          reminders: const Center(child: Text(_remindersContent)),
        ),
      ],
    ));

void main() {
  setUpAll(loadTestEnv);

  group('AlertsPage', () {
    testWidgets('abre en Mis recordatorios', (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(alertsPage(FakeInbox(items: [item('1')])));
      await tester.pump();

      expect(find.text(AlertsPage.title), findsOneWidget);
      expect(find.text(AlertsPage.remindersTab), findsOneWidget);
      expect(find.text(AlertsPage.notificationsTab), findsOneWidget);
      expect(find.text(_remindersContent), findsOneWidget);
      expect(find.text('Recordatorio 1'), findsNothing);
    });

    testWidgets('la pestaña Notificaciones muestra la bandeja', (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(alertsPage(FakeInbox(items: [item('1')])));
      await tester.pump();

      await tester.tap(find.text(AlertsPage.notificationsTab));
      await tester.pumpAndSettle();

      expect(find.text('Recordatorio 1'), findsOneWidget);
      expect(find.byTooltip(InboxPage.refreshLabel), findsOneWidget);
    });

    testWidgets('la pestaña Notificaciones muestra las no leidas',
        (tester) async {
      configureScreen(tester);
      final inbox = FakeInbox()..unread.value = 4;
      await tester.pumpWidget(alertsPage(inbox));
      await tester.pump();
      expect(find.text('4'), findsOneWidget);

      inbox.unread.value = 0;
      await tester.pump();
      expect(find.text('4'), findsNothing);
    });

    testWidgets('una notificacion abierta cambia a la pestaña Notificaciones',
        (tester) async {
      configureScreen(tester);
      final inbox = FakeInbox(items: [item('1')]);
      await tester.pumpWidget(alertsPage(inbox));
      await tester.pump();
      expect(find.text(_remindersContent), findsOneWidget);

      inbox.opened.value = '1';
      await tester.pumpAndSettle();

      expect(find.text('Recordatorio 1'), findsOneWidget);
      expect(inbox.opened.value, isNull);
    });

    testWidgets('etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(
          tester, () => alertsPage(FakeInbox()..unread.value = 2));
    });

    testWidgets('la pestaña Notificaciones a escala', (tester) async {
      await expectScreenAccessible(
        tester,
        () => alertsPage(FakeInbox(items: [item('1')])..unread.value = 12),
        prepare: (tester) async {
          await tester.tap(find.text(AlertsPage.notificationsTab));
          await tester.pumpAndSettle();
        },
      );
    });

    testWidgets('el titulo y las pestañas se leen antes del contenido',
        (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(alertsPage(FakeInbox()));
      await tester.pump();
      final order = readingOrder(tester);
      final title = indexOfLabel(order, AlertsPage.title);
      final tab = indexOfLabel(order, AlertsPage.remindersTab);
      final content = indexOfLabel(order, _remindersContent);
      expect(title, isNonNegative);
      expect(tab, greaterThan(title));
      expect(content, greaterThan(tab));
      handle.dispose();
    });
  });

  group('HomeShell con Alertas', () {
    testWidgets('el destino Alertas muestra las no leidas', (tester) async {
      configureScreen(tester);
      final inbox = FakeInbox()..unread.value = 3;
      await tester.pumpWidget(shell(inbox));
      await tester.pump();
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('tocar una notificacion abre Alertas en Notificaciones',
        (tester) async {
      configureScreen(tester);
      final inbox = FakeInbox(items: [item('1')]);
      await tester.pumpWidget(shell(inbox));
      await tester.pump();
      expect(find.text('Contenido'), findsOneWidget);

      inbox.opened.value = '1';
      await tester.pumpAndSettle();

      expect(find.text('Recordatorio 1'), findsOneWidget);
      expect(find.text(_remindersContent), findsNothing);
    });

    testWidgets('elegir Alertas abre Mis recordatorios', (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(shell(FakeInbox()));
      await tester.pump();

      await tester.tap(find.text(AlertsPage.title));
      await tester.pumpAndSettle();

      expect(find.text(_remindersContent), findsOneWidget);
    });
  });
}
