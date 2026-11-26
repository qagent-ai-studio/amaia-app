import 'package:amaia/pages/reminders/reminder_wizard_page.dart';
import 'package:amaia/pages/reminders/reminders_page.dart';
import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../accessibility/a11y_harness.dart';
import 'reminders_fakes.dart';

Widget themed(Widget home) => MaterialApp(
      theme: AppTheme.light,
      builder: AppTheme.builder,
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: home,
    );

Widget remindersPage(FakeReminders source) =>
    themed(Scaffold(body: RemindersPage(source: source)));

Reminder synced(Reminder reminder,
        {ReminderState state = ReminderState.activo, String? title}) =>
    Reminder(
      uuid: reminder.uuid,
      serverId: 1,
      category: reminder.category,
      kind: reminder.kind,
      title: title ?? reminder.title,
      comment: reminder.comment,
      date: reminder.date,
      time: reminder.time,
      days: reminder.days,
      state: state,
      sync: ReminderSync.synced,
    );

List<Reminder> sample() => [
      synced(medication('m1'), title: 'Tomar Losartán'),
      synced(appointment('a2', date: '2027-03-10', time: '15:00')),
      synced(appointment('a1', date: '2027-03-10', time: '09:00')),
      synced(
        Reminder(
          uuid: 'm0',
          category: ReminderCategory.otro,
          kind: ReminderKind.recurrente,
          title: 'Regar las plantas',
          time: '07:30',
          days: ReminderDays.all,
        ),
        state: ReminderState.pausado,
      ),
    ];

void main() {
  setUpAll(loadTestEnv);

  testWidgets('agrupa citas y recurrentes y los ordena', (tester) async {
    configureScreen(tester, size: const Size(360, 1400));
    await tester.pumpWidget(remindersPage(FakeReminders(sample())));
    await tester.pump();

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top(RemindersPage.oneTimeSection),
        lessThan(top(RemindersPage.recurringSection)));
    expect(find.textContaining('09:00'), findsOneWidget);
    expect(find.text('Llevar exámenes'), findsNWidgets(2));
    final appointments = find.text('Control con el Dr. Rojas');
    expect(appointments, findsNWidgets(2));
    expect(tester.getTopLeft(find.textContaining('· 09:00')).dy,
        lessThan(tester.getTopLeft(find.textContaining('· 15:00')).dy));
    expect(top('Regar las plantas'), lessThan(top('Tomar Losartán')));
    expect(find.text('07:30 · Todos los días'), findsOneWidget);
    expect(find.text('08:00 · Lun, Mié y Vie'), findsOneWidget);
  });

  testWidgets('un pausado se marca con texto y ofrece reanudar',
      (tester) async {
    configureScreen(tester, size: const Size(360, 1400));
    await tester.pumpWidget(remindersPage(FakeReminders(sample())));
    await tester.pump();

    expect(find.text(RemindersPage.pausedLabel), findsOneWidget);
    expect(find.text(RemindersPage.resumeLabel), findsOneWidget);
    expect(find.text(RemindersPage.pauseLabel), findsNWidgets(3));
  });

  testWidgets('pendientes y no guardados solo se pueden borrar',
      (tester) async {
    configureScreen(tester);
    await tester.pumpWidget(remindersPage(FakeReminders([
      medication('p1').copyWith(sync: ReminderSync.pending),
      appointment('r1').copyWith(sync: ReminderSync.rejected),
    ])));
    await tester.pump();

    expect(find.text(RemindersPage.pendingLabel), findsOneWidget);
    expect(find.text(RemindersPage.rejectedLabel), findsOneWidget);
    expect(find.text(RemindersPage.pauseLabel), findsNothing);
    expect(find.text(RemindersPage.deleteLabel), findsNWidgets(2));
  });

  testWidgets('sin recordatorios muestra el mensaje y el boton de crear',
      (tester) async {
    configureScreen(tester);
    await tester.pumpWidget(remindersPage(FakeReminders([])));
    await tester.pump();

    expect(find.text(RemindersPage.emptyTitle), findsOneWidget);
    expect(find.text(RemindersPage.newLabel), findsOneWidget);
  });

  testWidgets('sin conexion muestra el aviso', (tester) async {
    configureScreen(tester);
    final source = FakeReminders(sample())..offlineValue = true;
    await tester.pumpWidget(remindersPage(source));
    await tester.pump();
    expect(find.text(RemindersPage.offlineBanner), findsOneWidget);
  });

  testWidgets('al abrir sincroniza con AMAIA', (tester) async {
    configureScreen(tester);
    final source = FakeReminders();
    await tester.pumpWidget(remindersPage(source));
    await tester.pump();
    expect(source.syncs, 1);
    expect(find.text(RemindersPage.emptyTitle), findsOneWidget);
  });

  testWidgets('pausar llama a la fuente y confirma', (tester) async {
    configureScreen(tester);
    final source = FakeReminders([synced(medication('m1'))]);
    await tester.pumpWidget(remindersPage(source));
    await tester.pump();

    await tester.tap(find.text(RemindersPage.pauseLabel));
    await tester.pump();

    expect(source.calls, ['pausar m1']);
    expect(find.text('Recordatorio pausado.'), findsOneWidget);
  });

  testWidgets('pausar sin conexion avisa que no se pudo', (tester) async {
    configureScreen(tester);
    final source = FakeReminders([synced(medication('m1'))])
      ..changeOutcome = ReminderChangeOutcome.offline;
    await tester.pumpWidget(remindersPage(source));
    await tester.pump();

    await tester.tap(find.text(RemindersPage.pauseLabel));
    await tester.pump();

    expect(find.text('Sin conexión. No se pudo pausar el recordatorio.'),
        findsOneWidget);
  });

  testWidgets('reanudar un unico vencido explica que ya paso', (tester) async {
    configureScreen(tester);
    final source =
        FakeReminders([synced(appointment('a1'), state: ReminderState.pausado)])
          ..changeOutcome = ReminderChangeOutcome.expired;
    await tester.pumpWidget(remindersPage(source));
    await tester.pump();

    await tester.tap(find.text(RemindersPage.resumeLabel));
    await tester.pump();

    expect(source.calls, ['reanudar a1']);
    expect(find.textContaining('ya pasó'), findsOneWidget);
  });

  testWidgets('borrar pide confirmacion y cancelar no borra', (tester) async {
    configureScreen(tester);
    final source = FakeReminders([synced(medication('m1'))]);
    await tester.pumpWidget(remindersPage(source));
    await tester.pump();

    await tester.tap(find.text(RemindersPage.deleteLabel));
    await tester.pumpAndSettle();
    expect(find.text(RemindersPage.deleteQuestion), findsOneWidget);

    await tester.tap(find.text(RemindersPage.cancelLabel));
    await tester.pumpAndSettle();
    expect(source.calls, isEmpty);
    expect(find.text('Losartán'), findsOneWidget);
  });

  testWidgets('confirmar el borrado lo quita de la lista', (tester) async {
    configureScreen(tester);
    final source = FakeReminders([synced(medication('m1'))]);
    await tester.pumpWidget(remindersPage(source));
    await tester.pump();

    await tester.tap(find.text(RemindersPage.deleteLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(RemindersPage.deleteLabel)));
    await tester.pumpAndSettle();

    expect(source.calls, ['borrar m1']);
    expect(find.text('Losartán'), findsNothing);
    expect(find.text('Recordatorio borrado.'), findsOneWidget);
  });

  testWidgets('el boton nuevo abre el asistente', (tester) async {
    configureScreen(tester);
    await tester.pumpWidget(remindersPage(FakeReminders([])));
    await tester.pump();

    await tester.tap(find.text(RemindersPage.newLabel));
    await tester.pumpAndSettle();

    expect(find.byType(ReminderWizardPage), findsOneWidget);
  });

  group('accesibilidad', () {
    testWidgets('cada recordatorio anuncia titulo, horario, estado y acciones',
        (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(remindersPage(FakeReminders([
        synced(medication('m1'),
            title: 'Tomar Losartán', state: ReminderState.pausado),
      ])));
      await tester.pump();

      final order = readingOrder(tester);
      final card =
          order.firstWhere((label) => label.contains('Tomar Losartán'));
      expect(card, contains('08:00 · Lun, Mié y Vie'));
      expect(card, contains(RemindersPage.pausedLabel));
      expect(indexOfLabel(order, 'Reanudar Tomar Losartán'),
          greaterThan(order.indexOf(card)));
      expect(indexOfLabel(order, 'Borrar Tomar Losartán'),
          greaterThan(order.indexOf(card)));
      handle.dispose();
    });

    testWidgets('lista: etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(tester, () {
        final items = sample()
          ..add(medication('p1', title: 'Paracetamol')
              .copyWith(sync: ReminderSync.pending))
          ..add(appointment('r1').copyWith(sync: ReminderSync.rejected));
        return remindersPage(FakeReminders(items));
      });
    });

    testWidgets('vacio y sin conexion a escala', (tester) async {
      await expectScreenAccessible(
          tester, () => remindersPage(FakeReminders([])..offlineValue = true));
    });

    testWidgets('dialogo de borrado a escala', (tester) async {
      await expectScreenAccessible(
        tester,
        () => remindersPage(FakeReminders([synced(appointment('a1'))])),
        prepare: (tester) async {
          await tester.ensureVisible(find.text(RemindersPage.deleteLabel));
          await tester.pumpAndSettle();
          await tester.tap(find.text(RemindersPage.deleteLabel));
          await tester.pumpAndSettle();
          expect(find.text(RemindersPage.deleteQuestion), findsOneWidget);
        },
      );
    });
  });

  group('acciones de la tarjeta', () {
    Future<List<Offset>> actions(WidgetTester tester, double scale,
        {double width = 384}) async {
      configureScreen(tester, scale: scale, size: Size(width, 1400));
      await tester.pumpWidget(remindersPage(FakeReminders(
          [synced(appointment('a1', date: '2027-03-10', time: '09:00'))])));
      await tester.pump();
      return [
        for (final label in [
          RemindersPage.pauseLabel,
          RemindersPage.editLabel,
          RemindersPage.deleteLabel,
        ])
          tester.getCenter(find.text(label)),
      ];
    }

    testWidgets('van en una fila si caben', (tester) async {
      final centers = await actions(tester, 1.0, width: 720);
      expect(centers.map((c) => c.dy).toSet(), hasLength(1));
    });

    for (final scale in [1.35, 2.0]) {
      testWidgets('van en vertical si no caben, a escala $scale',
          (tester) async {
        final centers = await actions(tester, scale);
        expect(centers[0].dy, lessThan(centers[1].dy));
        expect(centers[1].dy, lessThan(centers[2].dy));
      });
    }
  });
}
