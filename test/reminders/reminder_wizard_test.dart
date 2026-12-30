import 'dart:async';

import 'package:amaia/pages/reminders/reminder_category_style.dart';
import 'package:amaia/pages/reminders/reminder_wizard_page.dart';
import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../accessibility/a11y_harness.dart';
import '../video_calls/video_calls_fakes.dart';
import 'reminders_fakes.dart';
import 'reminders_page_test.dart' show synced, themed;

final DateTime _now = DateTime(2026, 11, 22, 10, 0);

Widget wizard(FakeReminders source, {VideoCallsSource? videoCalls}) =>
    themed(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ReminderWizardPage(
                source: source,
                videoCalls: videoCalls,
                now: () => _now,
              ),
            )),
            child: const Text('abrir'),
          ),
        ),
      ),
    ));

Future<void> open(WidgetTester tester, FakeReminders source,
    {VideoCallsSource? videoCalls}) async {
  await tester.pumpWidget(wizard(source, videoCalls: videoCalls));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await tester.pumpAndSettle();
}

Future<void> next(WidgetTester tester) =>
    tapText(tester, ReminderWizardPage.nextLabel);

Future<void> tapTooltip(WidgetTester tester, String tooltip,
    {int times = 1}) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byTooltip(tooltip));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

String label(ReminderCategory category) =>
    ReminderCategoryStyle.of(category).label;

FilledButton primaryButton(WidgetTester tester, String text) =>
    tester.widget<FilledButton>(find.ancestor(
        of: find.text(text), matching: find.byType(FilledButton)));

class _SlowVideoCalls extends FakeVideoCalls {
  @override
  Future<void> sync() => Completer<void>().future;
}

Reminder _tomorrow(String uuid, String title) => synced(
      appointment(uuid, date: '2026-11-23', time: '09:00'),
      title: title,
    );

void main() {
  setUpAll(loadTestEnv);

  group('horario ocupado', () {
    Future<void> toConfirm(WidgetTester tester) async {
      await tapText(tester, label(ReminderCategory.medico));
      await tester.enterText(find.byType(TextField), 'Dentista');
      await tester.pump();
      await next(tester);
      await tapText(tester, ReminderWizardPage.skipLabel);
      await tapText(tester, ReminderWizardPage.tomorrowLabel);
      await next(tester);
      await next(tester);
    }

    Future<void> save(WidgetTester tester, FakeReminders source,
        {VideoCallsSource? videoCalls}) async {
      configureScreen(tester);
      await open(tester, source, videoCalls: videoCalls);
      await toConfirm(tester);
      await tapText(tester, ReminderWizardPage.saveLabel);
    }

    testWidgets('avisa que coincide y guarda igual una sola vez',
        (tester) async {
      final source = FakeReminders([_tomorrow('a', 'Control médico')]);
      await save(tester, source);

      expect(find.text(ReminderWizardPage.conflictTitle), findsOneWidget);
      expect(find.text('Control médico'), findsOneWidget);
      expect(find.text('Lunes 23 de noviembre · 09:00'), findsOneWidget);
      expect(source.calls, isEmpty);

      await tapText(tester, ReminderWizardPage.saveAnywayLabel);
      expect(source.calls, ['crear Dentista']);
      expect(find.text(ReminderWizardPage.savedTitle), findsOneWidget);
    });

    testWidgets('cambiar hora vuelve a la hora sin perder las respuestas',
        (tester) async {
      final source = FakeReminders([_tomorrow('a', 'Control médico')]);
      await save(tester, source);
      await tapText(tester, ReminderWizardPage.changeTimeLabel);

      expect(find.byTooltip(ReminderWizardPage.hourUpLabel), findsOneWidget);
      expect(source.calls, isEmpty);

      await tapTooltip(tester, ReminderWizardPage.hourUpLabel);
      await next(tester);
      await tapText(tester, ReminderWizardPage.saveLabel);

      expect(find.text(ReminderWizardPage.conflictTitle), findsNothing);
      final saved = source.reminders.value!.last;
      expect(saved.title, 'Dentista');
      expect(saved.date, '2026-11-23');
      expect(saved.time, '10:00');
    });

    testWidgets('atras cierra el aviso y sigue en la confirmacion',
        (tester) async {
      final source = FakeReminders([_tomorrow('a', 'Control médico')]);
      await save(tester, source);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text(ReminderWizardPage.conflictTitle), findsNothing);
      expect(primaryButton(tester, ReminderWizardPage.saveLabel).onPressed,
          isNotNull);
      expect(source.calls, isEmpty);
    });

    testWidgets('con cinco coincidencias muestra tres y cuenta el resto',
        (tester) async {
      await save(
        tester,
        FakeReminders([
          for (final n in [1, 2, 3, 4, 5]) _tomorrow('$n', 'Cita $n'),
        ]),
      );

      expect(find.textContaining('Cita '), findsNWidgets(3));
      expect(find.text('y 2 más'), findsOneWidget);
    });

    testWidgets('avisa por una videollamada cercana', (tester) async {
      final calls = FakeVideoCalls([
        videoCall('v', start: DateTime(2026, 11, 23, 9, 15)),
      ]);
      await save(tester, FakeReminders([]), videoCalls: calls);

      expect(calls.syncs, 1);
      expect(find.text('Reserva de Videollamada'), findsOneWidget);
      expect(find.text('Lunes 23 de noviembre · 09:15'), findsOneWidget);
    });

    testWidgets('no espera las videollamadas para guardar', (tester) async {
      final source = FakeReminders([]);
      await save(tester, source, videoCalls: _SlowVideoCalls());

      expect(find.text(ReminderWizardPage.conflictTitle), findsNothing);
      expect(source.calls, ['crear Dentista']);
    });

    testWidgets('el aviso se lee en orden', (tester) async {
      final handle = tester.ensureSemantics();
      await save(tester, FakeReminders([_tomorrow('a', 'Control médico')]));
      final order = readingOrder(tester);
      final title = order.indexOf(ReminderWizardPage.conflictTitle);
      final item = indexOfLabel(order, 'Control médico');
      final change = order.indexOf(ReminderWizardPage.changeTimeLabel);
      final anyway = order.indexOf(ReminderWizardPage.saveAnywayLabel);
      expect(title, isNonNegative);
      expect(order[item], contains('09:00'));
      expect(item, greaterThan(title));
      expect(change, greaterThan(item));
      expect(anyway, greaterThan(change));
      handle.dispose();
    });

    testWidgets('el aviso cumple etiquetas, contraste y escala',
        (tester) async {
      await expectScreenAccessible(
        tester,
        () => wizard(FakeReminders([
          for (final n in [1, 2, 3, 4, 5]) _tomorrow('$n', 'Cita $n'),
        ])),
        prepare: (tester) async {
          await tester.tap(find.text('abrir'));
          await tester.pumpAndSettle();
          await toConfirm(tester);
          await tapText(tester, ReminderWizardPage.saveLabel);
          expect(find.text(ReminderWizardPage.conflictTitle), findsOneWidget);
        },
      );
    });
  });

  testWidgets('cita medica: titulo, comentario, fecha, hora y confirmacion',
      (tester) async {
    configureScreen(tester);
    final source = FakeReminders([]);
    await open(tester, source);

    expect(find.text('Paso 1 de 6'), findsOneWidget);
    await tapText(tester, label(ReminderCategory.medico));
    expect(find.text('Paso 2 de 6'), findsOneWidget);
    expect(
        primaryButton(tester, ReminderWizardPage.nextLabel).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Control con el Dr. Rojas');
    await tester.pump();
    await next(tester);

    await tester.enterText(find.byType(TextField), 'Llevar exámenes');
    await next(tester);

    expect(
        primaryButton(tester, ReminderWizardPage.nextLabel).onPressed, isNull);
    await tapText(tester, ReminderWizardPage.tomorrowLabel);
    expect(find.text('Elegiste: Lunes 23 de noviembre'), findsOneWidget);
    await next(tester);

    await tapTooltip(tester, ReminderWizardPage.hourUpLabel);
    await tapTooltip(tester, ReminderWizardPage.minuteUpLabel, times: 6);
    await next(tester);

    expect(find.text('¿Está todo bien?'), findsOneWidget);
    expect(find.text('Lunes 23 de noviembre a las 10:30'), findsOneWidget);
    await tapText(tester, ReminderWizardPage.saveLabel);

    expect(source.calls, ['crear Control con el Dr. Rojas']);
    final saved = source.reminders.value!.single;
    expect(saved.kind, ReminderKind.unico);
    expect(saved.category, ReminderCategory.medico);
    expect(saved.date, '2026-11-23');
    expect(saved.time, '10:30');
    expect(saved.comment, 'Llevar exámenes');
    expect(saved.uuid, hasLength(36));
    expect(find.text(ReminderWizardPage.savedTitle), findsOneWidget);
  });

  testWidgets('medicamento todos los dias con el titulo de AMAIA',
      (tester) async {
    configureScreen(tester);
    final source = FakeReminders([])
      ..savedTitle = (draft) => 'Tomar ${draft.title}';
    await open(tester, source);

    await tapText(tester, label(ReminderCategory.medicamento));
    await tester.enterText(find.byType(TextField), 'Losartán');
    await tester.pump();
    await next(tester);

    expect(find.text('08'), findsOneWidget);
    await tapText(tester, '20:00');
    await next(tester);
    await tapText(tester, ReminderWizardPage.everyDayLabel);

    expect(find.text('Todos los días a las 20:00'), findsOneWidget);
    await tapText(tester, ReminderWizardPage.saveLabel);

    final saved = source.reminders.value!.single;
    expect(saved.kind, ReminderKind.recurrente);
    expect(saved.days, ReminderDays.all);
    expect(saved.date, isNull);
    expect(find.text('Tomar Losartán'), findsOneWidget);
  });

  testWidgets('medicamento algunos dias exige al menos uno', (tester) async {
    configureScreen(tester);
    final source = FakeReminders([]);
    await open(tester, source);

    await tapText(tester, label(ReminderCategory.medicamento));
    await tester.enterText(find.byType(TextField), 'Aspirina');
    await tester.pump();
    await next(tester);
    await next(tester);
    await tapText(tester, ReminderWizardPage.someDaysLabel);

    expect(find.text('Paso 5 de 6'), findsOneWidget);
    expect(
        primaryButton(tester, ReminderWizardPage.nextLabel).onPressed, isNull);
    await tapText(tester, 'Viernes');
    await tapText(tester, 'Lunes');
    await next(tester);

    expect(find.text('Los lunes y viernes a las 08:00'), findsOneWidget);
    await tapText(tester, ReminderWizardPage.saveLabel);
    expect(source.reminders.value!.single.days, ['lun', 'vie']);
  });

  testWidgets('otra cosa pregunta si se repite y sigue con hora y dias',
      (tester) async {
    configureScreen(tester);
    final source = FakeReminders([]);
    await open(tester, source);

    await tapText(tester, label(ReminderCategory.otro));
    await tester.enterText(find.byType(TextField), 'Regar las plantas');
    await tester.pump();
    await next(tester);

    expect(find.text('¿Esto pasa una sola vez o se repite?'), findsOneWidget);
    await tapText(tester, ReminderWizardPage.recurringLabel);
    expect(find.text('¿A qué hora te lo recuerdo?'), findsOneWidget);
    await next(tester);
    expect(find.text('¿Se repite todos los días?'), findsOneWidget);
    await tapText(tester, ReminderWizardPage.everyDayLabel);
    await tapText(tester, ReminderWizardPage.saveLabel);

    final saved = source.reminders.value!.single;
    expect(saved.category, ReminderCategory.otro);
    expect(saved.kind, ReminderKind.recurrente);
  });

  testWidgets('volver no pierde lo que ya respondio', (tester) async {
    configureScreen(tester);
    await open(tester, FakeReminders([]));

    await tapText(tester, label(ReminderCategory.medico));
    await tester.enterText(find.byType(TextField), 'Dentista');
    await tester.pump();
    await next(tester);
    await tapTooltip(tester, ReminderWizardPage.backLabel);

    expect(find.text('Dentista'), findsOneWidget);
    await tapTooltip(tester, ReminderWizardPage.backLabel);
    expect(find.text('Paso 1 de 6'), findsOneWidget);
    await tapTooltip(tester, ReminderWizardPage.backLabel);
    expect(find.byType(ReminderWizardPage), findsNothing);
  });

  testWidgets('una hora que ya paso hoy no deja avanzar', (tester) async {
    configureScreen(tester);
    await open(tester, FakeReminders([]));

    await tapText(tester, label(ReminderCategory.medico));
    await tester.enterText(find.byType(TextField), 'Examen');
    await tester.pump();
    await next(tester);
    await tapText(tester, ReminderWizardPage.skipLabel);
    await tapText(tester, ReminderWizardPage.todayLabel);
    await next(tester);

    expect(find.text(ReminderWizardPage.pastTimeMessage), findsOneWidget);
    expect(
        primaryButton(tester, ReminderWizardPage.nextLabel).onPressed, isNull);

    await tapTooltip(tester, ReminderWizardPage.hourUpLabel, times: 2);
    expect(find.text(ReminderWizardPage.pastTimeMessage), findsNothing);
    expect(primaryButton(tester, ReminderWizardPage.nextLabel).onPressed,
        isNotNull);
  });

  testWidgets('los minutos cambian de 5 en 5 y la hora da la vuelta',
      (tester) async {
    configureScreen(tester);
    await open(tester, FakeReminders([]));
    await tapText(tester, label(ReminderCategory.medicamento));
    await tester.enterText(find.byType(TextField), 'Vitamina');
    await tester.pump();
    await next(tester);

    await tapTooltip(tester, ReminderWizardPage.minuteDownLabel);
    expect(find.text('55'), findsOneWidget);
    await tapTooltip(tester, ReminderWizardPage.hourDownLabel, times: 9);
    expect(find.text('23'), findsOneWidget);
  });

  testWidgets('el calendario no permite dias pasados', (tester) async {
    configureScreen(tester, size: const Size(360, 1000));
    await open(tester, FakeReminders([]));
    await tapText(tester, label(ReminderCategory.medico));
    await tester.enterText(find.byType(TextField), 'Control');
    await tester.pump();
    await next(tester);
    await tapText(tester, ReminderWizardPage.skipLabel);

    final day21 = find.descendant(
        of: find.byType(CalendarDatePicker), matching: find.text('21'));
    await tester.tap(day21);
    await tester.pumpAndSettle();
    expect(find.textContaining('Elegiste'), findsNothing);

    await tester.tap(find.descendant(
        of: find.byType(CalendarDatePicker), matching: find.text('28')));
    await tester.pumpAndSettle();
    expect(find.text('Elegiste: Sábado 28 de noviembre'), findsOneWidget);
  });

  testWidgets('sin conexion avisa que se enviara despues', (tester) async {
    configureScreen(tester);
    final source = FakeReminders([])
      ..createOutcome = ReminderCreateOutcome.queued;
    await open(tester, source);
    await tapText(tester, label(ReminderCategory.medicamento));
    await tester.enterText(find.byType(TextField), 'Losartán');
    await tester.pump();
    await next(tester);
    await next(tester);
    await tapText(tester, ReminderWizardPage.everyDayLabel);
    await tapText(tester, ReminderWizardPage.saveLabel);

    expect(find.text(ReminderWizardPage.queuedTitle), findsOneWidget);
  });

  testWidgets('crear otro reinicia el asistente con un uuid nuevo',
      (tester) async {
    configureScreen(tester);
    final source = FakeReminders([]);
    await open(tester, source);
    for (final title in ['Losartán', 'Aspirina']) {
      await tapText(tester, label(ReminderCategory.medicamento));
      await tester.enterText(find.byType(TextField), title);
      await tester.pump();
      await next(tester);
      await next(tester);
      await tapText(tester, ReminderWizardPage.everyDayLabel);
      await tapText(tester, ReminderWizardPage.saveLabel);
      if (title == 'Losartán') {
        await tapText(tester, ReminderWizardPage.anotherLabel);
        expect(find.text('Paso 1 de 6'), findsOneWidget);
      } else {
        expect(find.text(ReminderWizardPage.conflictTitle), findsOneWidget);
        await tapText(tester, ReminderWizardPage.saveAnywayLabel);
      }
    }
    final uuids = source.reminders.value!.map((r) => r.uuid).toSet();
    expect(uuids, hasLength(2));

    await tapText(tester, ReminderWizardPage.doneLabel);
    expect(find.byType(ReminderWizardPage), findsNothing);
  });

  group('accesibilidad', () {
    Future<void> toStep(WidgetTester tester, String step) async {
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
      if (step == 'categoria') return;
      final category = step == 'dias' || step == 'frecuencia'
          ? ReminderCategory.medicamento
          : ReminderCategory.medico;
      await tapText(tester, label(category));
      if (step == 'titulo') return;
      await tester.enterText(
          find.byType(TextField), 'Control con el Dr. Rojas');
      await tester.pump();
      await next(tester);
      if (category == ReminderCategory.medicamento) {
        await next(tester);
        if (step == 'frecuencia') return;
        await tapText(tester, ReminderWizardPage.someDaysLabel);
        return;
      }
      if (step == 'comentario') return;
      await tapText(tester, ReminderWizardPage.skipLabel);
      await tapText(tester, ReminderWizardPage.tomorrowLabel);
      if (step == 'fecha') return;
      await next(tester);
      if (step == 'hora') return;
      await next(tester);
      if (step == 'confirmar') return;
      await tapText(tester, ReminderWizardPage.saveLabel);
    }

    for (final step in [
      'categoria',
      'titulo',
      'comentario',
      'fecha',
      'hora',
      'frecuencia',
      'dias',
      'confirmar',
      'guardado',
    ]) {
      testWidgets('paso $step: etiquetas, contraste y escala', (tester) async {
        await expectScreenAccessible(
          tester,
          () => wizard(FakeReminders([])),
          prepare: (tester) => toStep(tester, step),
        );
      });
    }

    testWidgets('el paso y los botones de hora se anuncian', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(wizard(FakeReminders([])));
      await toStep(tester, 'hora');
      final order = readingOrder(tester);
      expect(indexOfLabel(order, 'Paso 5 de 6'), isNonNegative);
      for (final tooltip in [
        ReminderWizardPage.hourUpLabel,
        ReminderWizardPage.hourDownLabel,
        ReminderWizardPage.minuteUpLabel,
        ReminderWizardPage.minuteDownLabel,
      ]) {
        expect(indexOfLabel(order, tooltip), isNonNegative);
      }
      expect(indexOfLabel(order, 'Hora elegida 09:00'), isNonNegative);
      handle.dispose();
    });
  });
}
