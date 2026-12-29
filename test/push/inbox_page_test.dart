import 'package:amaia/pages/home_page.dart';
import 'package:amaia/pages/inbox_page.dart';
import 'package:amaia/services/push/push_notification_item.dart';
import 'package:amaia/services/push/push_service.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../accessibility/a11y_harness.dart';

class FakeInbox implements InboxSource {
  FakeInbox({List<PushNotificationItem>? items, this.offline = false})
      : items = items ?? [];

  List<PushNotificationItem> items;
  bool offline;
  int loads = 0;
  final List<String> readIds = [];

  final ValueNotifier<int> version = ValueNotifier(0);
  final ValueNotifier<String?> opened = ValueNotifier(null);
  final ValueNotifier<int> unread = ValueNotifier(0);

  @override
  ValueListenable<int> get inboxVersion => version;

  @override
  ValueListenable<String?> get openedNotification => opened;

  @override
  ValueListenable<int> get unreadCount => unread;

  @override
  Future<InboxResult> loadInbox() async {
    loads++;
    return InboxResult(items: List.of(items), offline: offline);
  }

  @override
  Future<void> markRead(String id) async {
    readIds.add(id);
  }

  @override
  void consumeOpenedNotification() {
    opened.value = null;
  }
}

PushNotificationItem item(String id,
        {bool read = false,
        String? body,
        DateTime? sentAt,
        PushNotificationType type = PushNotificationType.info}) =>
    PushNotificationItem(
      id: id,
      title: 'Recordatorio $id',
      body: body ?? 'Tomar el medicamento de la mañana',
      sentAt: sentAt ?? DateTime(2026, 11, 16, 9, 30),
      read: read,
      type: type,
    );

Widget themed(Widget home) => MaterialApp(
      theme: AppTheme.light,
      builder: AppTheme.builder,
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: home,
    );

Widget inboxPage(InboxSource source) =>
    themed(Scaffold(body: InboxPage(source: source)));

void main() {
  setUpAll(loadTestEnv);

  group('InboxPage', () {
    testWidgets('muestra titulo, texto, fecha y estado de cada aviso',
        (tester) async {
      configureScreen(tester);
      final source = FakeInbox(items: [item('1'), item('2', read: true)]);
      await tester.pumpWidget(inboxPage(source));
      await tester.pump();

      expect(find.text('Recordatorio 1'), findsOneWidget);
      expect(find.text('Tomar el medicamento de la mañana'), findsNWidgets(2));
      expect(find.text('16/11/2026 09:30'), findsNWidgets(2));
      expect(find.text(InboxPage.unreadLabel), findsOneWidget);
      expect(find.text(InboxPage.readLabel), findsOneWidget);
    });

    testWidgets('los recordatorios llevan calendario y el resto informacion',
        (tester) async {
      configureScreen(tester);
      final source = FakeInbox(items: [
        item('1', type: PushNotificationType.reminder),
        item('2'),
        item('3'),
      ]);
      await tester.pumpWidget(inboxPage(source));
      await tester.pump();

      expect(find.byIcon(Icons.calendar_month_rounded), findsOneWidget);
      expect(find.byIcon(Icons.info_outline_rounded), findsNWidgets(2));
    });

    testWidgets('cada aviso se anuncia como un solo elemento', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(inboxPage(FakeInbox(items: [item('1')])));
      await tester.pump();

      final node = semanticsInReadingOrder(tester)
          .firstWhere((data) => data.label.contains('Recordatorio 1'));
      expect(node.label, contains('Tomar el medicamento de la mañana'));
      expect(node.label, contains('16/11/2026 09:30'));
      expect(node.label, contains(InboxPage.unreadLabel));
      handle.dispose();
    });

    testWidgets('sin avisos muestra el mensaje de bandeja vacia',
        (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(inboxPage(FakeInbox()));
      await tester.pump();
      expect(find.text(InboxPage.emptyMessage), findsOneWidget);
    });

    testWidgets('sin conexion con copia muestra la copia y el aviso',
        (tester) async {
      configureScreen(tester);
      await tester
          .pumpWidget(inboxPage(FakeInbox(items: [item('1')], offline: true)));
      await tester.pump();
      expect(find.text(InboxPage.offlineBanner), findsOneWidget);
      expect(find.text('Recordatorio 1'), findsOneWidget);
    });

    testWidgets('sin conexion y sin copia permite reintentar', (tester) async {
      configureScreen(tester);
      final source = FakeInbox(offline: true);
      await tester.pumpWidget(inboxPage(source));
      await tester.pump();
      expect(find.text(InboxPage.offlineEmptyMessage), findsOneWidget);

      source
        ..offline = false
        ..items = [item('1')];
      await tester.tap(find.text(InboxPage.retryLabel));
      await tester.pump();
      expect(find.text('Recordatorio 1'), findsOneWidget);
    });

    testWidgets('el boton actualizar vuelve a cargar la lista', (tester) async {
      configureScreen(tester);
      final source = FakeInbox();
      await tester.pumpWidget(inboxPage(source));
      await tester.pump();
      source.items = [item('9')];
      await tester.tap(find.byTooltip(InboxPage.refreshLabel));
      await tester.pump();
      expect(find.text('Recordatorio 9'), findsOneWidget);
    });

    testWidgets('abrir un aviso no leido lo marca como leido', (tester) async {
      configureScreen(tester);
      final source = FakeInbox(items: [item('1')]);
      await tester.pumpWidget(inboxPage(source));
      await tester.pump();

      await tester.tap(find.text('Recordatorio 1'));
      await tester.pump();

      expect(source.readIds, ['1']);
      expect(find.text(InboxPage.readLabel), findsOneWidget);
      expect(find.text(InboxPage.unreadLabel), findsNothing);
    });

    testWidgets('un aviso que llega con la bandeja abierta aparece solo',
        (tester) async {
      configureScreen(tester);
      final source = FakeInbox(items: [item('1')]);
      await tester.pumpWidget(inboxPage(source));
      await tester.pump();

      source.items = [item('2'), item('1')];
      source.version.value++;
      await tester.pump();

      expect(find.text('Recordatorio 2'), findsOneWidget);
    });

    testWidgets('el aviso abierto desde una notificacion se consume',
        (tester) async {
      configureScreen(tester);
      final source = FakeInbox(items: [item('1')]);
      source.opened.value = '1';
      await tester.pumpWidget(inboxPage(source));
      await tester.pump();
      await tester.pump();
      expect(source.opened.value, isNull);
    });

    testWidgets('etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(
        tester,
        () => inboxPage(FakeInbox(items: [
          item('1',
              body: 'Recuerde su control médico del jueves a las 10:00 en el '
                  'consultorio municipal. Lleve su carnet y la receta.'),
          item('2', read: true),
        ])),
      );
    });

    testWidgets('estados vacio y sin conexion a escala', (tester) async {
      await expectScreenAccessible(tester, () => inboxPage(FakeInbox()));
      await expectScreenAccessible(
          tester, () => inboxPage(FakeInbox(offline: true)));
      await expectScreenAccessible(tester,
          () => inboxPage(FakeInbox(items: [item('1')], offline: true)));
    });
  });

  group('secciones', () {
    double top(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text)).dy;

    testWidgets('las no leidas van arriba con su cantidad y las leidas abajo',
        (tester) async {
      configureScreen(tester, size: const Size(360, 1400));
      await tester.pumpWidget(inboxPage(FakeInbox(items: [
        item('1', read: true),
        item('2'),
        item('3'),
      ])));
      await tester.pumpAndSettle();

      final unreadHeader = '${InboxPage.unreadSection} (2)';
      expect(find.text(unreadHeader), findsOneWidget);
      expect(
          top(tester, unreadHeader), lessThan(top(tester, 'Recordatorio 2')));
      expect(top(tester, 'Recordatorio 3'),
          lessThan(top(tester, InboxPage.readSection)));
      expect(top(tester, InboxPage.readSection),
          lessThan(top(tester, 'Recordatorio 1')));
    });

    testWidgets('los encabezados se anuncian como titulos', (tester) async {
      configureScreen(tester, size: const Size(360, 1400));
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
          inboxPage(FakeInbox(items: [item('1', read: true), item('2')])));
      await tester.pumpAndSettle();
      for (final header in [
        '${InboxPage.unreadSection} (1)',
        InboxPage.readSection
      ]) {
        expect(
          tester.getSemantics(find.text(header)),
          matchesSemantics(label: header, isHeader: true),
        );
      }
      handle.dispose();
    });

    testWidgets('sin no leidas avisa que no hay nuevas y muestra las leidas',
        (tester) async {
      configureScreen(tester, size: const Size(360, 1400));
      await tester
          .pumpWidget(inboxPage(FakeInbox(items: [item('1', read: true)])));
      await tester.pumpAndSettle();

      expect(find.text('${InboxPage.unreadSection} (0)'), findsOneWidget);
      expect(find.text(InboxPage.noUnreadMessage), findsOneWidget);
      expect(find.text(InboxPage.readSection), findsOneWidget);
      expect(find.text('Recordatorio 1'), findsOneWidget);
    });

    testWidgets('sin leidas no muestra la seccion Leidas', (tester) async {
      configureScreen(tester, size: const Size(360, 1400));
      await tester.pumpWidget(inboxPage(FakeInbox(items: [item('1')])));
      await tester.pumpAndSettle();
      expect(find.text(InboxPage.readSection), findsNothing);
    });

    testWidgets('al abrir una no leida pasa a Leidas', (tester) async {
      configureScreen(tester, size: const Size(360, 1400));
      final source = FakeInbox(items: [item('1'), item('2')]);
      await tester.pumpWidget(inboxPage(source));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Recordatorio 1'));
      await tester.pumpAndSettle();

      expect(source.readIds, ['1']);
      expect(find.text('${InboxPage.unreadSection} (1)'), findsOneWidget);
      expect(top(tester, InboxPage.readSection),
          lessThan(top(tester, 'Recordatorio 1')));
    });
  });

  group('HomeShell con bandeja', () {
    Widget shell(FakeInbox inbox) => themed(HomeShell(
          inbox: inbox,
          pages: [
            const Center(child: Text('Contenido')),
            InboxPage(source: inbox),
            const SizedBox.shrink(),
            const SizedBox.shrink(),
          ],
        ));

    testWidgets('el orden es Ayuda, Alertas, Info y Ajustes', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(shell(FakeInbox()));
      await tester.pump();
      final order = readingOrder(tester);
      final content = indexOfLabel(order, 'Contenido');
      final info = indexOfLabel(order, 'Info');
      final avisos = indexOfLabel(order, 'Alertas');
      final config = indexOfLabel(order, 'Ajustes');
      expect(content, isNonNegative);
      expect(indexOfLabel(order, 'Ayuda'), greaterThan(content));
      expect(avisos, greaterThan(indexOfLabel(order, 'Ayuda')));
      expect(info, greaterThan(avisos));
      expect(config, greaterThan(info));
      handle.dispose();
    });

    testWidgets('tocar una notificacion cambia a la bandeja', (tester) async {
      configureScreen(tester);
      final inbox = FakeInbox(items: [item('1')]);
      await tester.pumpWidget(shell(inbox));
      await tester.pump();
      expect(find.text('Contenido'), findsOneWidget);

      inbox.opened.value = '1';
      await tester.pump();
      await tester.pump();

      expect(find.text('Recordatorio 1'), findsOneWidget);
      expect(find.text('Contenido'), findsNothing);
    });

    testWidgets('la marca muestra la cantidad de no leidos', (tester) async {
      configureScreen(tester);
      final inbox = FakeInbox()..unread.value = 3;
      await tester.pumpWidget(shell(inbox));
      await tester.pump();
      expect(find.text('3'), findsOneWidget);

      inbox.unread.value = 0;
      await tester.pump();
      expect(find.text('3'), findsNothing);
    });

    testWidgets('cuatro destinos sin overflow a 100 % y 200 %', (tester) async {
      await expectScreenAccessible(tester, () => shell(FakeInbox()));
    });
  });
}
