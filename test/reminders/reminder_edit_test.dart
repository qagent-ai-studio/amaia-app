import 'dart:ui' show Tristate;

import 'package:amaia/pages/reminders/reminder_wizard_page.dart';
import 'package:amaia/pages/reminders/reminders_page.dart';
import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../accessibility/a11y_harness.dart';
import 'reminder_wizard_test.dart' show label, next, tapText, tapTooltip;
import 'reminders_fakes.dart';
import 'reminders_page_test.dart' show remindersPage, synced, themed;

final DateTime _now = DateTime(2026, 11, 22, 10, 0);

Reminder _web(Reminder reminder) => Reminder(
      uuid: reminder.uuid,
      serverId: 40,
      category: reminder.category,
      kind: reminder.kind,
      title: reminder.title,
      comment: reminder.comment,
      date: reminder.date,
      time: reminder.time,
      days: reminder.days,
      state: reminder.state,
      origin: ReminderOrigin.web,
      version: 3,
      sync: ReminderSync.synced,
    );

Reminder _daily() => synced(
      const Reminder(
        uuid: 'd1',
        category: ReminderCategory.medicamento,
        kind: ReminderKind.recurrente,
        title: 'Tomar Losartán',
        time: '08:00',
        days: ReminderDays.all,
      ),
    );

Reminder _plants() => synced(
      const Reminder(
        uuid: 'o1',
        category: ReminderCategory.otro,
        kind: ReminderKind.recurrente,
        title: 'Regar las plantas',
        time: '07:30',
        days: ReminderDays.all,
      ),
    );

void main() {
  setUpAll(loadTestEnv);

  late List<ReminderChangeOutcome?> popped;

  Widget editor(FakeReminders source, Reminder initial) {
    popped = [];
    return themed(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              popped.add(await Navigator.of(context)
                  .push(MaterialPageRoute<ReminderChangeOutcome>(
                builder: (_) => ReminderWizardPage(
                  source: source,
                  initial: initial,
                  now: () => _now,
                ),
              )));
            },
            child: const Text('editar'),
          ),
        ),
      ),
    ));
  }

  Future<void> openEditor(
      WidgetTester tester, FakeReminders source, Reminder initial) async {
    configureScreen(tester);
    await tester.pumpWidget(editor(source, initial));
    await tester.tap(find.text('editar'));
    await tester.pumpAndSettle();
  }

  Future<void> toTime(WidgetTester tester, Reminder reminder) async {
    await tapText(tester, label(reminder.category));
    await next(tester);
    if (reminder.category == ReminderCategory.otro) {
      await tapText(
          tester,
          reminder.isOneTime
              ? ReminderWizardPage.oneTimeLabel
              : ReminderWizardPage.recurringLabel);
    }
    if (reminder.isOneTime) {
      await next(tester);
      await next(tester);
    }
  }

  Future<void> fromTimeToConfirm(WidgetTester tester, Reminder reminder) async {
    await next(tester);
    if (reminder.isOneTime) return;
    final everyDay = reminder.days.length == ReminderDays.all.length;
    await tapText(
        tester,
        everyDay
            ? ReminderWizardPage.everyDayLabel
            : ReminderWizardPage.someDaysLabel);
    if (!everyDay) await next(tester);
  }

  Future<void> toConfirm(WidgetTester tester, Reminder reminder) async {
    await toTime(tester, reminder);
    await fromTimeToConfirm(tester, reminder);
  }

  group('horario ocupado al editar', () {
    Reminder busy(String time) => synced(Reminder(
          uuid: 'b1',
          category: ReminderCategory.medico,
          kind: ReminderKind.recurrente,
          title: 'Kinesiólogo',
          time: time,
          days: const ['lun'],
        ));

    Future<FakeReminders> moveOneHour(
        WidgetTester tester, Reminder initial) async {
      final source = FakeReminders([initial, busy('08:30')]);
      await openEditor(tester, source, initial);
      await toTime(tester, initial);
      await tapTooltip(tester, ReminderWizardPage.hourUpLabel);
      await fromTimeToConfirm(tester, initial);
      await tapText(tester, ReminderWizardPage.saveChangesLabel);
      return source;
    }

    testWidgets('avisa si se mueve a un horario ocupado', (tester) async {
      final source = await moveOneHour(tester, _plants());

      expect(find.text(ReminderWizardPage.conflictTitle), findsOneWidget);
      expect(source.edited, isEmpty);

      await tapText(tester, ReminderWizardPage.saveAnywayLabel);
      expect(source.edited.single.time, '08:30');
      expect(popped, [ReminderChangeOutcome.done]);
    });

    testWidgets('avisa si un medicamento se mueve a la hora de otro',
        (tester) async {
      final other = synced(const Reminder(
        uuid: 'd2',
        category: ReminderCategory.medicamento,
        kind: ReminderKind.recurrente,
        title: 'Tomar Aspirina',
        time: '09:00',
        days: ReminderDays.all,
      ));
      final source = FakeReminders([_daily(), other]);
      await openEditor(tester, source, _daily());
      await toTime(tester, _daily());
      await tapTooltip(tester, ReminderWizardPage.hourUpLabel);
      await fromTimeToConfirm(tester, _daily());
      await tapText(tester, ReminderWizardPage.saveChangesLabel);

      expect(find.text(ReminderWizardPage.conflictTitle), findsOneWidget);
      expect(find.text('Tomar Aspirina'), findsOneWidget);
      expect(source.edited, isEmpty);
    });

    testWidgets('no avisa si el horario no cambia', (tester) async {
      final source = FakeReminders([_plants(), busy('07:30')]);
      await openEditor(tester, source, _plants());
      await toConfirm(tester, _plants());
      await tapText(tester, ReminderWizardPage.saveChangesLabel);

      expect(find.text(ReminderWizardPage.conflictTitle), findsNothing);
      expect(source.edited, hasLength(1));
    });

    testWidgets('no avisa si esta pausado', (tester) async {
      final source = await moveOneHour(
          tester, synced(_plants(), state: ReminderState.pausado));

      expect(find.text(ReminderWizardPage.conflictTitle), findsNothing);
      expect(source.edited, hasLength(1));
    });
  });

  group('asistente en modo edicion', () {
    testWidgets('abre en el paso 1 con las respuestas actuales marcadas',
        (tester) async {
      final source = FakeReminders([_daily()]);
      await openEditor(tester, source, _daily());

      expect(find.text('Paso 1 de 5'), findsOneWidget);
      expect(find.text('¿Qué quieres recordar?'), findsOneWidget);
      final selected =
          tester.getSemantics(find.text(label(ReminderCategory.medicamento)));
      expect(selected.flagsCollection.isSelected, Tristate.isTrue);

      await tapText(tester, label(ReminderCategory.medicamento));
      expect(find.text('Paso 2 de 5'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'Tomar Losartán');
    });

    testWidgets('recorrer todo con Siguiente guarda lo mismo que habia',
        (tester) async {
      final initial = synced(appointment('a1'));
      final source = FakeReminders([initial]);
      await openEditor(tester, source, initial);

      await toConfirm(tester, initial);
      expect(find.text('¿Está todo bien?'), findsOneWidget);
      expect(find.text(ReminderWizardPage.saveChangesLabel), findsOneWidget);
      expect(find.text(ReminderWizardPage.saveLabel), findsNothing);
      await tapText(tester, ReminderWizardPage.saveChangesLabel);

      final edited = source.edited.single;
      expect(edited.toApiJson(testPhone), initial.toApiJson(testPhone));
    });

    testWidgets('cambiar la hora de un medicamento', (tester) async {
      final source = FakeReminders([_daily()]);
      await openEditor(tester, source, _daily());

      await toTime(tester, _daily());
      await tapTooltip(tester, ReminderWizardPage.hourUpLabel);
      await fromTimeToConfirm(tester, _daily());
      await tapText(tester, ReminderWizardPage.saveChangesLabel);

      final edited = source.edited.single;
      expect(edited.uuid, 'd1');
      expect(edited.time, '09:00');
      expect(edited.serverId, 1);
      expect(edited.sync, ReminderSync.synced);
      expect(edited.days, ReminderDays.all);
      expect(popped.single, ReminderChangeOutcome.done);
    });

    testWidgets('pasar un Otra cosa de semanal a una sola vez', (tester) async {
      final source = FakeReminders([_plants()]);
      await openEditor(tester, source, _plants());

      await tapText(tester, label(ReminderCategory.otro));
      await next(tester);
      await tapText(tester, ReminderWizardPage.oneTimeLabel);
      await tapText(tester, ReminderWizardPage.skipLabel);
      await tapText(tester, ReminderWizardPage.tomorrowLabel);
      await next(tester);
      await next(tester);
      await tapText(tester, ReminderWizardPage.saveChangesLabel);

      final edited = source.edited.single;
      expect(edited.kind, ReminderKind.unico);
      expect(edited.date, '2026-11-23');
      expect(edited.time, '07:30');
      expect(edited.days, isEmpty);
      expect(edited.toApiJson(testPhone).containsKey('days'), isFalse);
    });

    testWidgets('conserva el comentario al cambiar solo la hora',
        (tester) async {
      final initial = synced(appointment('a1'));
      final source = FakeReminders([initial]);
      await openEditor(tester, source, initial);

      await toTime(tester, initial);
      await tapTooltip(tester, ReminderWizardPage.hourUpLabel);
      await fromTimeToConfirm(tester, initial);
      await tapText(tester, ReminderWizardPage.saveChangesLabel);

      final edited = source.edited.single;
      expect(edited.time, '11:30');
      expect(edited.comment, 'Llevar exámenes');
      expect(edited.date, '2027-03-10');
    });

    testWidgets('un pausado sigue pausado y un web sigue web', (tester) async {
      final initial =
          _web(synced(medication('w1'), state: ReminderState.pausado));
      final source = FakeReminders([initial]);
      await openEditor(tester, source, initial);

      await toConfirm(tester, initial);
      await tapText(tester, ReminderWizardPage.saveChangesLabel);

      final edited = source.edited.single;
      expect(edited.state, ReminderState.pausado);
      expect(edited.days, ['lun', 'mie', 'vie']);
      expect(edited.origin, ReminderOrigin.web);
      expect(edited.version, 3);
      expect(edited.serverId, 40);
    });

    for (final entry in {
      ReminderChangeOutcome.offline: ReminderWizardPage.editOfflineMessage,
      ReminderChangeOutcome.failed: ReminderWizardPage.editFailedMessage,
    }.entries) {
      testWidgets('${entry.key.name} deja el asistente en el resumen',
          (tester) async {
        final source = FakeReminders([_daily()])..changeOutcome = entry.key;
        await openEditor(tester, source, _daily());

        await toConfirm(tester, _daily());
        await tapText(tester, ReminderWizardPage.saveChangesLabel);

        expect(find.byType(ReminderWizardPage), findsOneWidget);
        expect(find.text(entry.value), findsOneWidget);
        expect(popped, isEmpty);
        expect(
            tester
                .widget<FilledButton>(find.ancestor(
                    of: find.text(ReminderWizardPage.saveChangesLabel),
                    matching: find.byType(FilledButton)))
                .onPressed,
            isNotNull);
      });
    }

    testWidgets('Volver en el paso 1 sale sin editar', (tester) async {
      final source = FakeReminders([_daily()]);
      await openEditor(tester, source, _daily());

      await tapTooltip(tester, ReminderWizardPage.backLabel);

      expect(find.byType(ReminderWizardPage), findsNothing);
      expect(source.calls, isEmpty);
    });

    testWidgets('cancelar vuelve sin editar', (tester) async {
      final source = FakeReminders([_daily()]);
      await openEditor(tester, source, _daily());

      await toConfirm(tester, _daily());
      await tapText(tester, ReminderWizardPage.cancelEditLabel);

      expect(find.byType(ReminderWizardPage), findsNothing);
      expect(source.calls, isEmpty);
    });
  });

  group('accion Editar en la lista', () {
    testWidgets('aparece en los guardados, tambien los de la ficha',
        (tester) async {
      configureScreen(tester, size: const Size(360, 1400));
      await tester.pumpWidget(remindersPage(FakeReminders([
        synced(medication('m1')),
        _web(synced(appointment('a1'))),
        medication('p1').copyWith(sync: ReminderSync.pending),
        appointment('r1').copyWith(sync: ReminderSync.rejected),
      ])));
      await tester.pump();

      expect(find.text(RemindersPage.editLabel), findsNWidgets(2));
    });

    for (final entry in {
      ReminderChangeOutcome.done: RemindersPage.editedMessage,
      ReminderChangeOutcome.modifiedElsewhere:
          RemindersPage.modifiedElsewhereMessage,
      ReminderChangeOutcome.stale: RemindersPage.goneMessage,
    }.entries) {
      testWidgets('${entry.key.name} vuelve a la lista con su mensaje',
          (tester) async {
        configureScreen(tester);
        final source = FakeReminders([synced(medication('m1'))])
          ..changeOutcome = entry.key;
        await tester.pumpWidget(remindersPage(source));
        await tester.pump();

        await tapText(tester, RemindersPage.editLabel);
        expect(find.byType(ReminderWizardPage), findsOneWidget);
        await toConfirm(tester, synced(medication('m1')));
        await tapText(tester, ReminderWizardPage.saveChangesLabel);

        expect(find.byType(ReminderWizardPage), findsNothing);
        expect(find.text(entry.value), findsOneWidget);
        expect(source.calls, ['editar m1 08:00']);
      });
    }
  });

  group('accesibilidad', () {
    testWidgets('Editar se anuncia con el titulo del recordatorio',
        (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(remindersPage(FakeReminders([
        synced(medication('m1'), title: 'Tomar Losartán'),
      ])));
      await tester.pump();

      final order = readingOrder(tester);
      final card =
          order.firstWhere((label) => label.contains('Tomar Losartán'));
      expect(indexOfLabel(order, 'Editar Tomar Losartán'),
          greaterThan(order.indexOf(card)));
      handle.dispose();
    });

    testWidgets('resumen de edicion: etiquetas, contraste y escala',
        (tester) async {
      final initial = synced(appointment('a1'));
      await expectScreenAccessible(
        tester,
        () => editor(FakeReminders([initial]), initial),
        prepare: (tester) async {
          await tester.tap(find.text('editar'));
          await tester.pumpAndSettle();
          await toConfirm(tester, initial);
          expect(
              find.text(ReminderWizardPage.saveChangesLabel), findsOneWidget);
        },
      );
    });

    testWidgets('error de edicion a escala', (tester) async {
      final initial = synced(appointment('a1'));
      await expectScreenAccessible(
        tester,
        () => editor(
            FakeReminders([initial])
              ..changeOutcome = ReminderChangeOutcome.offline,
            initial),
        prepare: (tester) async {
          await tester.tap(find.text('editar'));
          await tester.pumpAndSettle();
          await toConfirm(tester, initial);
          await tapText(tester, ReminderWizardPage.saveChangesLabel);
          expect(
              find.text(ReminderWizardPage.editOfflineMessage), findsOneWidget);
        },
      );
    });

    testWidgets('lista con la accion Editar a escala', (tester) async {
      await expectScreenAccessible(
        tester,
        () => remindersPage(FakeReminders([
          synced(medication('m1'), title: 'Tomar Losartán'),
          _web(synced(appointment('a1'))),
        ])),
      );
    });
  });
}
