import 'dart:async';

import 'package:amaia/pages/reminders/reminder_category_style.dart';
import 'package:amaia/pages/reminders/reminder_format.dart';
import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminder_uuid.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/services/reminders/schedule_conflicts.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum ReminderWizardStep {
  category,
  title,
  kind,
  comment,
  date,
  time,
  frequency,
  days,
  confirm,
}

enum _ConflictChoice { changeTime, saveAnyway }

class ReminderWizardPage extends StatefulWidget {
  const ReminderWizardPage({
    super.key,
    required this.source,
    this.videoCalls,
    this.initial,
    this.now,
  });

  static const String nextLabel = 'Siguiente';
  static const String backLabel = 'Volver';
  static const String skipLabel = 'Omitir';
  static const String saveLabel = 'Guardar recordatorio';
  static const String saveChangesLabel = 'Guardar cambios';
  static const String cancelEditLabel = 'Cancelar';
  static const String editOfflineMessage =
      'Sin conexión. No se pudo guardar el cambio. Intenta de nuevo.';
  static const String editFailedMessage =
      'No se pudo guardar el cambio. Intenta de nuevo.';
  static const String anotherLabel = 'Crear otro recordatorio';
  static const String doneLabel = 'Volver a mis recordatorios';
  static const String todayLabel = 'Hoy';
  static const String tomorrowLabel = 'Mañana';
  static const String hourUpLabel = 'Subir hora';
  static const String hourDownLabel = 'Bajar hora';
  static const String minuteUpLabel = 'Subir minutos';
  static const String minuteDownLabel = 'Bajar minutos';
  static const String oneTimeLabel = 'Una sola vez';
  static const String recurringLabel = 'Se repite';
  static const String everyDayLabel = 'Sí, todos los días';
  static const String someDaysLabel = 'No, solo algunos días';
  static const String conflictTitle = 'Ya tienes algo agendado';
  static const String changeTimeLabel = 'Cambiar hora';
  static const String saveAnywayLabel = 'Guardar igual';
  static const int maxConflictsShown = 3;
  static const String pastTimeMessage =
      'Esa hora ya pasó. Elige una más tarde.';
  static const String savedTitle = '¡Listo!';
  static const String queuedTitle = 'Guardado en el teléfono';
  static const String rejectedTitle = 'No se pudo guardar';
  static const List<String> quickTimes = ['08:00', '12:00', '16:00', '20:00'];
  static const int titleMaxLength = 120;
  static const int commentMaxLength = 500;

  final RemindersSource source;
  final VideoCallsSource? videoCalls;
  final Reminder? initial;
  final DateTime Function()? now;

  @override
  State<ReminderWizardPage> createState() => _ReminderWizardPageState();
}

class _ReminderWizardPageState extends State<ReminderWizardPage> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _comment = TextEditingController();
  String _uuid = generateReminderUuid();
  ReminderWizardStep _step = ReminderWizardStep.category;
  ReminderCategory? _category;
  ReminderKind? _kind;
  DateTime? _date;
  int _hour = 9;
  int _minute = 0;
  bool _timeChosen = false;
  bool? _everyDay;
  final Set<String> _days = {};
  bool _saving = false;
  ReminderCreateResult? _result;
  String? _editError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) _load(initial);
    _title.addListener(_refresh);
    unawaited(syncVideoCalls(widget.videoCalls));
  }

  @override
  void dispose() {
    _title.removeListener(_refresh);
    _title.dispose();
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return PopScope(
      canPop: result != null || _step == ReminderWizardStep.category,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(gradient: AppColors.pageGradient),
          child: SafeArea(
            child: result == null ? _wizard() : _finished(result),
          ),
        ),
      ),
    );
  }

  DateTime get _now => widget.now?.call() ?? DateTime.now();

  bool get _editing => widget.initial != null;

  List<ReminderWizardStep> get _steps => [
        ReminderWizardStep.category,
        ReminderWizardStep.title,
        if (_category == ReminderCategory.otro) ReminderWizardStep.kind,
        if (_kind != ReminderKind.recurrente) ...[
          ReminderWizardStep.comment,
          ReminderWizardStep.date,
          ReminderWizardStep.time,
        ] else ...[
          ReminderWizardStep.time,
          ReminderWizardStep.frequency,
          if (_everyDay == false) ReminderWizardStep.days,
        ],
        ReminderWizardStep.confirm,
      ];

  DateTime? get _dateTime {
    final date = _date;
    if (date == null) return null;
    return DateTime(date.year, date.month, date.day, _hour, _minute);
  }

  bool get _timeInPast {
    if (_kind != ReminderKind.unico) return false;
    final dateTime = _dateTime;
    return dateTime != null && !dateTime.isAfter(_now);
  }

  Reminder get _draft {
    final recurring = _kind == ReminderKind.recurrente;
    final initial = widget.initial;
    return Reminder(
      uuid: _uuid,
      serverId: initial?.serverId,
      state: initial?.state ?? ReminderState.activo,
      origin: initial?.origin ?? ReminderOrigin.app,
      version: initial?.version ?? 0,
      sync: initial?.sync ?? ReminderSync.pending,
      category: _category ?? ReminderCategory.otro,
      kind: _kind ?? ReminderKind.unico,
      title: _title.text.trim(),
      comment: recurring || _comment.text.trim().isEmpty
          ? null
          : _comment.text.trim(),
      date: recurring || _date == null ? null : ReminderFormat.isoDate(_date!),
      time: ReminderFormat.time(_hour, _minute),
      days: recurring
          ? (_everyDay == true ? ReminderDays.all : ReminderDays.sorted(_days))
          : const [],
    );
  }

  Widget _wizard() {
    final steps = _steps;
    final index = steps.indexOf(_step);
    final progressLabel = 'Paso ${index + 1} de ${steps.length}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
          child: Row(
            children: [
              IconButton(
                tooltip: ReminderWizardPage.backLabel,
                icon:
                    const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                onPressed: _saving ? null : _back,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  progressLabel,
                  style: AppTextStyles.bodyStrong
                      .copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ExcludeSemantics(
            child: LinearProgressIndicator(
              value: (index + 1) / steps.length,
              color: AppColors.accent,
              backgroundColor: AppColors.accentTint,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _body(),
            ),
          ),
        ),
        ..._footer(),
      ],
    );
  }

  List<Widget> _body() => switch (_step) {
        ReminderWizardStep.category => _categoryStep(),
        ReminderWizardStep.title => _titleStep(),
        ReminderWizardStep.kind => _kindStep(),
        ReminderWizardStep.comment => _commentStep(),
        ReminderWizardStep.date => _dateStep(),
        ReminderWizardStep.time => _timeStep(),
        ReminderWizardStep.frequency => _frequencyStep(),
        ReminderWizardStep.days => _daysStep(),
        ReminderWizardStep.confirm => _confirmStep(),
      };

  List<Widget> _footer() {
    final buttons = switch (_step) {
      ReminderWizardStep.category ||
      ReminderWizardStep.kind ||
      ReminderWizardStep.frequency =>
        <Widget>[],
      ReminderWizardStep.title => [
          _primary(ReminderWizardPage.nextLabel,
              _title.text.trim().isEmpty ? null : _next),
        ],
      ReminderWizardStep.comment => [
          _primary(ReminderWizardPage.nextLabel, _next),
          _secondary(ReminderWizardPage.skipLabel, () {
            _comment.clear();
            _next();
          }),
        ],
      ReminderWizardStep.date => [
          _primary(ReminderWizardPage.nextLabel, _date == null ? null : _next)
        ],
      ReminderWizardStep.time => [
          _primary(ReminderWizardPage.nextLabel, _timeInPast ? null : _next)
        ],
      ReminderWizardStep.days => [
          _primary(ReminderWizardPage.nextLabel, _days.isEmpty ? null : _next)
        ],
      ReminderWizardStep.confirm => _editing
          ? [
              _primary(ReminderWizardPage.saveChangesLabel,
                  _saving ? null : _saveChanges),
              _secondary(ReminderWizardPage.cancelEditLabel,
                  () => Navigator.of(context).pop()),
            ]
          : [
              _primary(ReminderWizardPage.saveLabel, _saving ? null : _save),
            ],
    };
    if (buttons.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: buttons,
        ),
      ),
    ];
  }

  List<Widget> _categoryStep() => [
        _question('¿Qué quieres recordar?', 'Toca una opción.'),
        for (final category in ReminderCategory.values)
          _option(
            icon: ReminderCategoryIcon(category: category),
            label: ReminderCategoryStyle.of(category).label,
            hint: ReminderCategoryStyle.of(category).hint,
            selected: _category == category,
            onTap: () => _chooseCategory(category),
          ),
      ];

  List<Widget> _titleStep() {
    final (question, example) = switch (_category) {
      ReminderCategory.medico => (
          '¿Cómo se llama tu cita?',
          'Por ejemplo: Hora al Dr. Munizaga'
        ),
      ReminderCategory.medicamento => (
          '¿Qué medicamento te tienes que tomar?',
          'Por ejemplo: Losartán'
        ),
      _ => ('¿Qué quieres recordar?', 'Por ejemplo: Pagar la cuenta de la luz'),
    };
    return [
      _question(question, example),
      TextField(
        controller: _title,
        autofocus: true,
        maxLength: ReminderWizardPage.titleMaxLength,
        maxLines: 1,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[\n\r]'))],
        onSubmitted: (_) {
          if (_title.text.trim().isNotEmpty) _next();
        },
        style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
        decoration: _inputDecoration(question),
      ),
    ];
  }

  List<Widget> _kindStep() => [
        _question('¿Esto pasa una sola vez o se repite?', 'Toca una opción.'),
        _option(
          icon: const _OptionIcon(Icons.event_outlined),
          label: ReminderWizardPage.oneTimeLabel,
          hint: 'Un trámite, un cumpleaños, una visita',
          selected: _kind == ReminderKind.unico,
          onTap: () => _chooseKind(ReminderKind.unico),
        ),
        _option(
          icon: const _OptionIcon(Icons.repeat_rounded),
          label: ReminderWizardPage.recurringLabel,
          hint: 'Regar las plantas, sacar la basura',
          selected: _kind == ReminderKind.recurrente,
          onTap: () => _chooseKind(ReminderKind.recurrente),
        ),
      ];

  List<Widget> _commentStep() => [
        _question(
          '¿Quieres anotar algo para no olvidarlo?',
          'Por ejemplo: llevar los exámenes anteriores. Es opcional.',
        ),
        TextField(
          controller: _comment,
          maxLength: ReminderWizardPage.commentMaxLength,
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
          decoration: _inputDecoration('Nota'),
        ),
      ];

  List<Widget> _dateStep() {
    final today = DateUtils.dateOnly(_now);
    final tomorrow = today.add(const Duration(days: 1));
    final last = DateTime(today.year + 2, today.month, today.day - 1);
    final selected = _date;
    return [
      _question(
        _category == ReminderCategory.medico
            ? '¿Qué día es?'
            : '¿Qué día te lo recuerdo?',
        'Toca un atajo o elige en el calendario.',
      ),
      Row(
        spacing: 8,
        children: [
          Expanded(child: _dayShortcut(ReminderWizardPage.todayLabel, today)),
          Expanded(
              child: _dayShortcut(ReminderWizardPage.tomorrowLabel, tomorrow)),
        ],
      ),
      const SizedBox(height: 12),
      Card(
        elevation: 0,
        color: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: CalendarDatePicker(
          key: ValueKey(selected),
          initialDate: selected,
          currentDate: today,
          firstDate: today,
          lastDate: last,
          onDateChanged: (date) => setState(() => _date = date),
        ),
      ),
      if (selected != null)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(
              'Elegiste: ${ReminderFormat.longDate(selected)}',
              style: AppTextStyles.bodyStrong
                  .copyWith(color: AppColors.textPrimary),
            ),
          ),
        ),
    ];
  }

  List<Widget> _timeStep() {
    final question = switch ((_category, _kind)) {
      (ReminderCategory.medicamento, _) =>
        '¿A qué hora te lo tienes que tomar?',
      (ReminderCategory.medico, _) => '¿A qué hora es?',
      _ => '¿A qué hora te lo recuerdo?',
    };
    final time = ReminderFormat.time(_hour, _minute);
    return [
      _question(question, 'Usa las flechas o toca una hora rápida.'),
      Semantics(
        container: true,
        liveRegion: true,
        label: 'Hora elegida $time',
        child: Card(
          elevation: 0,
          color: AppColors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _spinner(
                    value: _hour.toString().padLeft(2, '0'),
                    upLabel: ReminderWizardPage.hourUpLabel,
                    downLabel: ReminderWizardPage.hourDownLabel,
                    onUp: () => _changeHour(1),
                    onDown: () => _changeHour(-1),
                  ),
                  ExcludeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        ':',
                        style: AppTextStyles.displayLarge
                            .copyWith(color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                  _spinner(
                    value: _minute.toString().padLeft(2, '0'),
                    upLabel: ReminderWizardPage.minuteUpLabel,
                    downLabel: ReminderWizardPage.minuteDownLabel,
                    onUp: () => _changeMinute(5),
                    onDown: () => _changeMinute(-5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final quick in ReminderWizardPage.quickTimes)
            ChoiceChip(
              label: Text(quick),
              labelStyle: AppTextStyles.bodyStrong.copyWith(
                color: quick == time ? AppColors.onFill : AppColors.textPrimary,
              ),
              selected: quick == time,
              selectedColor: AppColors.brandFill,
              backgroundColor: AppColors.white,
              checkmarkColor: AppColors.onFill,
              onSelected: (_) => _setQuickTime(quick),
            ),
        ],
      ),
      if (_timeInPast)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(
              ReminderWizardPage.pastTimeMessage,
              style: AppTextStyles.bodyStrong.copyWith(color: AppColors.danger),
            ),
          ),
        ),
    ];
  }

  List<Widget> _frequencyStep() => [
        _question(
          _category == ReminderCategory.medicamento
              ? '¿Te lo tomas todos los días?'
              : '¿Se repite todos los días?',
          'Toca una opción.',
        ),
        _option(
          icon: const _OptionIcon(Icons.calendar_month_outlined),
          label: ReminderWizardPage.everyDayLabel,
          hint: 'De lunes a domingo',
          selected: _everyDay == true,
          onTap: () => _chooseEveryDay(true),
        ),
        _option(
          icon: const _OptionIcon(Icons.touch_app_outlined),
          label: ReminderWizardPage.someDaysLabel,
          hint: 'Te preguntaré cuáles',
          selected: _everyDay == false,
          onTap: () => _chooseEveryDay(false),
        ),
      ];

  List<Widget> _daysStep() => [
        _question('¿Qué días?', 'Marca uno o más días.'),
        Card(
          elevation: 0,
          color: AppColors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              for (final day in ReminderDays.all)
                CheckboxListTile(
                  value: _days.contains(day),
                  onChanged: (_) => _toggleDay(day),
                  activeColor: AppColors.brandFill,
                  title: Text(
                    ReminderFormat.longDays[day]!,
                    style: AppTextStyles.body
                        .copyWith(color: AppColors.textPrimary),
                  ),
                ),
            ],
          ),
        ),
      ];

  List<Widget> _confirmStep() {
    final draft = _draft;
    final comment = draft.comment;
    final error = _editError;
    return [
      _question('¿Está todo bien?', 'Revisa antes de guardar.'),
      _summary(draft, comment),
      if (error != null)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: AppTextStyles.bodyStrong.copyWith(color: AppColors.danger),
            ),
          ),
        ),
    ];
  }

  Widget _summary(Reminder draft, String? comment) {
    final schedule = draft.isOneTime
        ? '${ReminderFormat.longDate(draft.dateTime!)} a las ${draft.time}'
        : '${ReminderFormat.longFrequency(draft.days)} a las ${draft.time}';
    return MergeSemantics(
      child: Card(
        elevation: 0,
        color: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ReminderCategoryIcon(category: draft.category),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draft.title,
                      style: AppTextStyles.titleSmall
                          .copyWith(color: AppColors.textPrimary),
                    ),
                    if (comment != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        comment,
                        style: AppTextStyles.body
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      schedule,
                      style: AppTextStyles.bodyStrong
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _finished(ReminderCreateResult result) {
    final (icon, color, title, message) = switch (result.outcome) {
      ReminderCreateOutcome.saved => (
          Icons.check_circle_rounded,
          AppColors.success,
          ReminderWizardPage.savedTitle,
          'Tu recordatorio quedó guardado. Te avisaremos a la hora.',
        ),
      ReminderCreateOutcome.queued => (
          Icons.cloud_off_rounded,
          AppColors.warning,
          ReminderWizardPage.queuedTitle,
          'No hay conexión. Lo enviaremos apenas vuelva la conexión.',
        ),
      ReminderCreateOutcome.rejected => (
          Icons.error_outline_rounded,
          AppColors.danger,
          ReminderWizardPage.rejectedTitle,
          'No se aceptó la fecha o la hora. Bórralo y créalo de nuevo.',
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExcludeSemantics(child: Icon(icon, size: 64, color: color)),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.display
                        .copyWith(color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body
                      .copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                _summary(result.reminder, result.reminder.comment),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              _primary(ReminderWizardPage.anotherLabel, _restart),
              _secondary(ReminderWizardPage.doneLabel,
                  () => Navigator.of(context).pop()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _question(String question, String hint) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              question,
              style:
                  AppTextStyles.display.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hint,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _option({
    required Widget icon,
    required String label,
    required String hint,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.accent : AppColors.divider,
          width: selected ? 2 : 1,
        ),
      ),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    icon,
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: AppTextStyles.titleSmall
                                .copyWith(color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            hint,
                            style: AppTextStyles.secondary
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const ExcludeSemantics(
                      child: Icon(Icons.chevron_right_rounded,
                          color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dayShortcut(String label, DateTime date) {
    final selected = _date != null && DateUtils.isSameDay(_date, date);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: selected ? AppColors.brandFill : AppColors.white,
        foregroundColor: selected ? AppColors.onFill : AppColors.textPrimary,
        side: BorderSide(
            color: selected ? AppColors.brandFill : AppColors.divider),
      ),
      onPressed: () => setState(() => _date = date),
      child: Text(label),
    );
  }

  Widget _spinner({
    required String value,
    required String upLabel,
    required String downLabel,
    required VoidCallback onUp,
    required VoidCallback onDown,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: upLabel,
          iconSize: 32,
          onPressed: onUp,
          icon: const Icon(Icons.keyboard_arrow_up_rounded),
        ),
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              value,
              style: AppTextStyles.displayLarge
                  .copyWith(color: AppColors.textPrimary),
            ),
          ),
        ),
        IconButton.filledTonal(
          tooltip: downLabel,
          iconSize: 32,
          onPressed: onDown,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
      ],
    );
  }

  Widget _primary(String label, VoidCallback? onPressed) {
    return FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: AppColors.brandFill,
        foregroundColor: AppColors.onFill,
      ),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
  }

  Widget _secondary(String label, VoidCallback onPressed) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.accent,
      ),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.never,
      filled: true,
      fillColor: AppColors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  void _refresh() => setState(() {});

  void _load(Reminder reminder) {
    final parts = reminder.time.split(':');
    final recurring = reminder.kind == ReminderKind.recurrente;
    _uuid = reminder.uuid;
    _category = reminder.category;
    _kind = reminder.kind;
    _title.text = reminder.title;
    _comment.text = reminder.comment ?? '';
    _date = recurring ? null : DateTime.tryParse(reminder.date ?? '');
    _hour = int.tryParse(parts.first) ?? 9;
    _minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    _timeChosen = true;
    if (recurring) {
      _everyDay = reminder.days.length == ReminderDays.all.length;
      _days.addAll(reminder.days);
    }
  }

  void _next() {
    final steps = _steps;
    final index = steps.indexOf(_step);
    if (index < steps.length - 1) {
      setState(() => _step = steps[index + 1]);
    }
  }

  void _back() {
    final steps = _steps;
    final index = steps.indexOf(_step);
    if (index <= 0) {
      Navigator.of(context).maybePop();
      return;
    }
    setState(() => _step = steps[index - 1]);
  }

  void _chooseCategory(ReminderCategory category) {
    setState(() {
      if (_category != category) {
        _kind = switch (category) {
          ReminderCategory.medico => ReminderKind.unico,
          ReminderCategory.medicamento => ReminderKind.recurrente,
          ReminderCategory.otro => null,
        };
        _timeChosen = false;
      }
      _category = category;
      _prepareDefaultTime();
    });
    _next();
  }

  void _chooseKind(ReminderKind kind) {
    setState(() => _kind = kind);
    _next();
  }

  void _chooseEveryDay(bool everyDay) {
    setState(() => _everyDay = everyDay);
    _next();
  }

  void _toggleDay(String day) {
    setState(() {
      if (!_days.remove(day)) _days.add(day);
    });
  }

  void _changeHour(int delta) {
    setState(() {
      _hour = (_hour + delta + 24) % 24;
      _timeChosen = true;
    });
  }

  void _changeMinute(int delta) {
    setState(() {
      _minute = (_minute + delta + 60) % 60;
      _timeChosen = true;
    });
  }

  void _setQuickTime(String time) {
    final parts = time.split(':');
    setState(() {
      _hour = int.parse(parts[0]);
      _minute = int.parse(parts[1]);
      _timeChosen = true;
    });
  }

  void _prepareDefaultTime() {
    if (_timeChosen) return;
    _hour = _category == ReminderCategory.medicamento ? 8 : 9;
    _minute = 0;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    if (!await _acceptSchedule()) return;
    final result = await widget.source.create(_draft);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _result = result;
    });
  }

  Future<void> _saveChanges() async {
    setState(() {
      _saving = true;
      _editError = null;
    });
    if (!await _acceptSchedule()) return;
    final outcome = await widget.source.update(_draft);
    if (!mounted) return;
    switch (outcome) {
      case ReminderChangeOutcome.offline:
        setState(() {
          _saving = false;
          _editError = ReminderWizardPage.editOfflineMessage;
        });
      case ReminderChangeOutcome.failed:
      case ReminderChangeOutcome.expired:
        setState(() {
          _saving = false;
          _editError = ReminderWizardPage.editFailedMessage;
        });
      case ReminderChangeOutcome.done:
      case ReminderChangeOutcome.conflict:
      case ReminderChangeOutcome.modifiedElsewhere:
      case ReminderChangeOutcome.stale:
        Navigator.of(context).pop(outcome);
    }
  }

  Future<bool> _acceptSchedule() async {
    final draft = _draft;
    final initial = widget.initial;
    if (initial != null && hasSameSchedule(initial, draft)) return true;
    final conflicts = findScheduleConflicts(
      draft: draft,
      reminders: widget.source.reminders.value ?? const [],
      videoCalls: widget.videoCalls?.calls.value ?? const [],
      now: _now,
    );
    if (conflicts.isEmpty) return true;
    final choice = await _showConflicts(conflicts);
    if (!mounted) return false;
    if (choice == _ConflictChoice.saveAnyway) return true;
    setState(() {
      _saving = false;
      if (choice == _ConflictChoice.changeTime) {
        _step = ReminderWizardStep.time;
      }
    });
    return false;
  }

  Future<_ConflictChoice?> _showConflicts(List<ScheduleConflict> conflicts) {
    final hidden = conflicts.length - ReminderWizardPage.maxConflictsShown;
    return showDialog<_ConflictChoice>(
      context: context,
      barrierLabel: ReminderWizardPage.backLabel,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text(ReminderWizardPage.conflictTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final conflict
                in conflicts.take(ReminderWizardPage.maxConflictsShown))
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conflict.title,
                      style: AppTextStyles.bodyStrong
                          .copyWith(color: AppColors.textPrimary),
                    ),
                    Text(
                      _conflictSchedule(conflict),
                      style: AppTextStyles.body
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
            if (hidden > 0)
              Text(
                'y $hidden más',
                style:
                    AppTextStyles.body.copyWith(color: AppColors.textPrimary),
              ),
          ],
        ),
        actions: [
          AppDialogActions(
            children: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, _ConflictChoice.saveAnyway),
                child: const Text(ReminderWizardPage.saveAnywayLabel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandFill,
                  foregroundColor: AppColors.onFill,
                ),
                onPressed: () =>
                    Navigator.pop(context, _ConflictChoice.changeTime),
                child: const Text(ReminderWizardPage.changeTimeLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _conflictSchedule(ScheduleConflict conflict) {
    final reminder = conflict.reminder;
    return reminder != null
        ? ReminderFormat.schedule(reminder)
        : ReminderFormat.moment(conflict.videoCall!.localStart);
  }

  void _restart() {
    setState(() {
      _uuid = generateReminderUuid();
      _title.clear();
      _comment.clear();
      _step = ReminderWizardStep.category;
      _category = null;
      _kind = null;
      _date = null;
      _timeChosen = false;
      _everyDay = null;
      _days.clear();
      _result = null;
      _prepareDefaultTime();
    });
  }
}

class _OptionIcon extends StatelessWidget {
  const _OptionIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.accentTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.accent, size: 22),
      ),
    );
  }
}
