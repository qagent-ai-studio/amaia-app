import 'dart:async';

import 'package:amaia/pages/reminders/reminder_category_style.dart';
import 'package:amaia/pages/reminders/reminder_format.dart';
import 'package:amaia/pages/reminders/reminder_wizard_page.dart';
import 'package:amaia/services/call_booking_service.dart';
import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/services/video_calls/video_call.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:flutter/material.dart';

class RemindersPage extends StatefulWidget {
  const RemindersPage({
    super.key,
    required this.source,
    this.videoCalls,
    this.callBooking,
  });

  static const String newLabel = 'Nuevo recordatorio';
  static const String bookCallLabel = 'Agendar videollamada';
  static const String bookingNoPhoneMessage =
      'Primero valida tu teléfono para agendar una videollamada.';
  static const String bookingUnavailableMessage =
      'El agendamiento de videollamadas no está disponible.';
  static const String bookingFailedMessage =
      'No se pudo abrir el agendamiento. Intenta de nuevo.';
  static const String videoCallsSection = 'Videollamadas';
  static const String oneTimeSection = 'Citas y fechas';
  static const String recurringSection = 'Se repiten';
  static const String emptyTitle = 'No tienes recordatorios';
  static const String emptyMessage =
      'Crea uno para que te avisemos de tus citas y medicamentos.';
  static const String emptyOneTime = 'No tienes citas agendadas.';
  static const String emptyRecurring =
      'No tienes recordatorios que se repitan.';
  static const String offlineBanner =
      'Sin conexión. Los recordatorios pueden no estar actualizados.';
  static const String loadingLabel = 'Cargando recordatorios';
  static const String pausedLabel = 'Pausado';
  static const String pendingLabel = 'Pendiente de guardar';
  static const String rejectedLabel = 'No se pudo guardar';
  static const String pauseLabel = 'Pausar';
  static const String editLabel = 'Editar';
  static const String editedMessage = 'Cambios guardados.';
  static const String modifiedElsewhereMessage =
      'Este recordatorio fue modificado en la ficha. Te mostramos cómo quedó; '
      'puedes volver a editarlo.';
  static const String goneMessage =
      'Este recordatorio ya no existe. La lista se actualizó.';
  static const String resumeLabel = 'Reanudar';
  static const String deleteLabel = 'Borrar';
  static const String cancelLabel = 'Cancelar';
  static const String deleteQuestion = '¿Borrar este recordatorio?';
  static const String cancelCallLabel = 'Cancelar llamada';
  static const String cancelCallQuestion = '¿Cancelar la videollamada?';
  static const String backLabel = 'Volver';
  static const String callCancelledMessage = 'Videollamada cancelada.';
  static const String callGoneMessage =
      'Esta videollamada ya no existe. La lista se actualizó.';
  static const String callLockedMessage =
      'Esta videollamada ya no se puede cancelar. La lista se actualizó.';
  static const String callOfflineMessage =
      'Sin conexión. No se pudo cancelar la videollamada.';
  static const String callFailedMessage =
      'No se pudo cancelar la videollamada. Intenta de nuevo.';

  static String cancelCallMessage(VideoCall call) {
    final start = call.localStart;
    final day = ReminderFormat.longDate(start);
    return 'La central no te llamará el '
        '${day[0].toLowerCase()}${day.substring(1)} a las '
        '${ReminderFormat.time(start.hour, start.minute)}.';
  }

  final RemindersSource source;
  final VideoCallsSource? videoCalls;
  final CallBookingService? callBooking;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    unawaited(widget.source.sync());
    unawaited(syncVideoCalls(widget.videoCalls));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ValueListenableBuilder<List<Reminder>?>(
            valueListenable: widget.source.reminders,
            builder: (context, reminders, _) => _content(reminders),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: AppColors.infoFill,
                  foregroundColor: AppColors.onFill,
                ),
                onPressed: _bookCall,
                icon: const Icon(Icons.video_call_outlined),
                label: const Text(RemindersPage.bookCallLabel),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: AppColors.brandFill,
                  foregroundColor: AppColors.onFill,
                ),
                onPressed: _openWizard,
                icon: const Icon(Icons.add),
                label: const Text(RemindersPage.newLabel),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content(List<Reminder>? reminders) {
    if (reminders == null) {
      return const Center(
        child: CircularProgressIndicator(
            semanticsLabel: RemindersPage.loadingLabel),
      );
    }
    final oneTime = reminders.where((r) => r.isOneTime).toList()
      ..sort((a, b) => '${a.date}${a.time}'.compareTo('${b.date}${b.time}'));
    final recurring = reminders.where((r) => !r.isOneTime).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ValueListenableBuilder<bool>(
        valueListenable: widget.source.offline,
        builder: (context, offline, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          children: [
            if (offline) _offlineBanner(),
            _videoCallsSection(),
            if (reminders.isEmpty)
              _empty()
            else ...[
              _section(RemindersPage.oneTimeSection, oneTime,
                  RemindersPage.emptyOneTime),
              const SizedBox(height: 8),
              _section(RemindersPage.recurringSection, recurring,
                  RemindersPage.emptyRecurring),
            ],
          ],
        ),
      ),
    );
  }

  Widget _videoCallsSection() {
    final source = widget.videoCalls;
    if (source == null) return const SizedBox.shrink();
    return ValueListenableBuilder<List<VideoCall>>(
      valueListenable: source.calls,
      builder: (context, calls, _) {
        if (calls.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionTitle(RemindersPage.videoCallsSection),
              for (final call in calls)
                _VideoCallCard(
                  call: call,
                  busy: _busy.contains(call.uuid),
                  onCancel: () => _confirmCancelCall(call),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style:
              AppTextStyles.titleSmall.copyWith(color: AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _section(String title, List<Reminder> items, String emptyText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(title),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              emptyText,
              style:
                  AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
          ),
        for (final reminder in items)
          _ReminderCard(
            reminder: reminder,
            busy: _busy.contains(reminder.uuid),
            onPause: () => _run(reminder, _Action.pause),
            onResume: () => _run(reminder, _Action.resume),
            onEdit: () => _openEditor(reminder),
            onDelete: () => _confirmDelete(reminder),
          ),
      ],
    );
  }

  Widget _empty() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
      child: Column(
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.notifications_none_rounded,
                size: 48, color: AppColors.accent),
          ),
          const SizedBox(height: 12),
          Text(
            RemindersPage.emptyTitle,
            textAlign: TextAlign.center,
            style:
                AppTextStyles.titleSmall.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            RemindersPage.emptyMessage,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _offlineBanner() {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.warningTint,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          RemindersPage.offlineBanner,
          style: AppTextStyles.body.copyWith(color: AppColors.warning),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    await Future.wait([
      widget.source.sync(),
      syncVideoCalls(widget.videoCalls),
    ]);
  }

  Future<void> _openWizard() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ReminderWizardPage(
        source: widget.source,
        videoCalls: widget.videoCalls,
      ),
    ));
  }

  Future<void> _bookCall() async {
    final service = widget.callBooking ?? CallBookingService.fromEnv();
    final result = await service.open();
    if (!mounted) return;
    final message = switch (result) {
      CallBookingResult.opened => null,
      CallBookingResult.noPhone => RemindersPage.bookingNoPhoneMessage,
      CallBookingResult.notConfigured =>
        RemindersPage.bookingUnavailableMessage,
      CallBookingResult.failed => RemindersPage.bookingFailedMessage,
    };
    if (message != null) _showMessage(message, ok: false);
  }

  Future<void> _openEditor(Reminder reminder) async {
    final outcome = await Navigator.of(context)
        .push(MaterialPageRoute<ReminderChangeOutcome>(
      builder: (_) => ReminderWizardPage(
        source: widget.source,
        videoCalls: widget.videoCalls,
        initial: reminder,
      ),
    ));
    if (!mounted || outcome == null) return;
    final message = switch (outcome) {
      ReminderChangeOutcome.done => RemindersPage.editedMessage,
      ReminderChangeOutcome.modifiedElsewhere ||
      ReminderChangeOutcome.conflict =>
        RemindersPage.modifiedElsewhereMessage,
      _ => RemindersPage.goneMessage,
    };
    _showMessage(message, ok: outcome == ReminderChangeOutcome.done);
  }

  Future<void> _confirmDelete(Reminder reminder) async {
    final confirmed = await _confirm(
      question: RemindersPage.deleteQuestion,
      message: '${reminder.title}\n${ReminderFormat.schedule(reminder)}',
      dismissLabel: RemindersPage.cancelLabel,
      confirmLabel: RemindersPage.deleteLabel,
    );
    if (confirmed) await _run(reminder, _Action.delete);
  }

  Future<void> _confirmCancelCall(VideoCall call) async {
    final source = widget.videoCalls;
    if (source == null) return;
    final confirmed = await _confirm(
      question: RemindersPage.cancelCallQuestion,
      message: RemindersPage.cancelCallMessage(call),
      dismissLabel: RemindersPage.backLabel,
      confirmLabel: RemindersPage.cancelCallLabel,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy.add(call.uuid));
    final outcome = await source.cancel(call);
    if (!mounted) return;
    setState(() => _busy.remove(call.uuid));
    final message = switch (outcome) {
      VideoCallCancelOutcome.done => RemindersPage.callCancelledMessage,
      VideoCallCancelOutcome.gone => RemindersPage.callGoneMessage,
      VideoCallCancelOutcome.locked => RemindersPage.callLockedMessage,
      VideoCallCancelOutcome.offline => RemindersPage.callOfflineMessage,
      VideoCallCancelOutcome.failed => RemindersPage.callFailedMessage,
    };
    _showMessage(message, ok: outcome == VideoCallCancelOutcome.done);
  }

  Future<bool> _confirm({
    required String question,
    required String message,
    required String dismissLabel,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierLabel: dismissLabel,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(question),
        content: Text(
          message,
          style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
        ),
        actions: [
          AppDialogActions(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(dismissLabel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.dangerFill,
                  foregroundColor: AppColors.onFill,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: Text(confirmLabel),
              ),
            ],
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _run(Reminder reminder, _Action action) async {
    setState(() => _busy.add(reminder.uuid));
    final outcome = switch (action) {
      _Action.pause => await widget.source.pause(reminder),
      _Action.resume => await widget.source.resume(reminder),
      _Action.delete => await widget.source.delete(reminder),
    };
    if (!mounted) return;
    setState(() => _busy.remove(reminder.uuid));
    _showOutcome(action, outcome);
  }

  void _showOutcome(_Action action, ReminderChangeOutcome outcome) {
    final message = switch (outcome) {
      ReminderChangeOutcome.done => action.doneMessage,
      ReminderChangeOutcome.offline =>
        'Sin conexión. No se pudo ${action.verb} el recordatorio.',
      ReminderChangeOutcome.conflict ||
      ReminderChangeOutcome.modifiedElsewhere =>
        'El recordatorio cambió en la ficha. La lista se actualizó.',
      ReminderChangeOutcome.expired =>
        'La fecha de este recordatorio ya pasó. No se puede reanudar.',
      ReminderChangeOutcome.stale =>
        'El recordatorio ya no estaba vigente. La lista se actualizó.',
      ReminderChangeOutcome.failed =>
        'No se pudo ${action.verb} el recordatorio. Intenta de nuevo.',
    };
    _showMessage(message, ok: outcome == ReminderChangeOutcome.done);
  }

  void _showMessage(String message, {required bool ok}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: ok ? AppColors.surfaceDark : AppColors.dangerFill,
    ));
  }
}

enum _Action {
  pause('pausar', 'Recordatorio pausado.'),
  resume('reanudar', 'Recordatorio reanudado.'),
  delete('borrar', 'Recordatorio borrado.');

  const _Action(this.verb, this.doneMessage);

  final String verb;
  final String doneMessage;
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.reminder,
    required this.busy,
    required this.onPause,
    required this.onResume,
    required this.onEdit,
    required this.onDelete,
  });

  final Reminder reminder;
  final bool busy;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final synced = reminder.sync == ReminderSync.synced;
    final status = _status();
    final comment = reminder.isOneTime ? reminder.comment : null;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ReminderCategoryIcon(category: reminder.category),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reminder.title,
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: reminder.isPaused
                                  ? AppColors.textSecondary
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (comment != null && comment.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              comment,
                              style: AppTextStyles.secondary
                                  .copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            ReminderFormat.schedule(reminder),
                            style: AppTextStyles.secondaryStrong
                                .copyWith(color: AppColors.textSecondary),
                          ),
                          if (status != null) ...[
                            const SizedBox(height: 8),
                            status,
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 4,
              children: [
                if (synced && reminder.isPaused)
                  _action(
                    icon: Icons.play_arrow_rounded,
                    label: RemindersPage.resumeLabel,
                    color: AppColors.success,
                    onPressed: onResume,
                  ),
                if (synced && !reminder.isPaused)
                  _action(
                    icon: Icons.pause_rounded,
                    label: RemindersPage.pauseLabel,
                    color: AppColors.accent,
                    onPressed: onPause,
                  ),
                if (synced)
                  _action(
                    icon: Icons.edit_outlined,
                    label: RemindersPage.editLabel,
                    color: AppColors.accent,
                    onPressed: onEdit,
                  ),
                _action(
                  icon: Icons.delete_outline_rounded,
                  label: RemindersPage.deleteLabel,
                  color: AppColors.danger,
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget? _status() {
    return switch (reminder.sync) {
      ReminderSync.pending => _chip(
          RemindersPage.pendingLabel, AppColors.warning, AppColors.warningTint),
      ReminderSync.rejected => _chip(
          RemindersPage.rejectedLabel, AppColors.danger, AppColors.white,
          border: AppColors.danger),
      ReminderSync.synced => reminder.isPaused
          ? _chip(RemindersPage.pausedLabel, AppColors.warning,
              AppColors.warningTint)
          : null,
    };
  }

  Widget _chip(String text, Color color, Color background, {Color? border}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: border == null ? null : Border.all(color: border),
        ),
        child: Text(
          text,
          style: AppTextStyles.secondaryStrong.copyWith(color: color),
        ),
      ),
    );
  }

  Widget _action({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(48, 48),
      ),
      onPressed: busy ? null : onPressed,
      icon: Icon(icon),
      label: Text(label, semanticsLabel: '$label ${reminder.title}'),
    );
  }
}

class _VideoCallCard extends StatelessWidget {
  const _VideoCallCard({
    required this.call,
    required this.busy,
    required this.onCancel,
  });

  final VideoCall call;
  final bool busy;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.warningTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.video_call_outlined,
                            color: AppColors.warning, size: 22),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            call.title,
                            style: AppTextStyles.bodyStrong
                                .copyWith(color: AppColors.textPrimary),
                          ),
                          if (call.comment.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              call.comment,
                              style: AppTextStyles.secondary
                                  .copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            ReminderFormat.moment(call.localStart),
                            style: AppTextStyles.secondaryStrong
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: busy ? null : onCancel,
                icon: const Icon(Icons.call_end_rounded),
                label: Text(
                  RemindersPage.cancelCallLabel,
                  semanticsLabel:
                      '${RemindersPage.cancelCallLabel} ${call.title}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
