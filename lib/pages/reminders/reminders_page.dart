import 'dart:async';

import 'package:amaia/pages/reminders/reminder_category_style.dart';
import 'package:amaia/pages/reminders/reminder_format.dart';
import 'package:amaia/pages/reminders/reminder_wizard_page.dart';
import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:flutter/material.dart';

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key, required this.source});

  static const String newLabel = 'Nuevo recordatorio';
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

  final RemindersSource source;

  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    unawaited(widget.source.sync());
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
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: AppColors.brandFill,
              foregroundColor: AppColors.onFill,
            ),
            onPressed: _openWizard,
            icon: const Icon(Icons.add),
            label: const Text(RemindersPage.newLabel),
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
      onRefresh: widget.source.sync,
      child: ValueListenableBuilder<bool>(
        valueListenable: widget.source.offline,
        builder: (context, offline, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          children: [
            if (offline) _offlineBanner(),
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

  Widget _section(String title, List<Reminder> items, String emptyText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.titleSmall
                  .copyWith(color: AppColors.textPrimary),
            ),
          ),
        ),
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

  Future<void> _openWizard() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ReminderWizardPage(source: widget.source),
    ));
  }

  Future<void> _openEditor(Reminder reminder) async {
    final outcome = await Navigator.of(context)
        .push(MaterialPageRoute<ReminderChangeOutcome>(
      builder: (_) =>
          ReminderWizardPage(source: widget.source, initial: reminder),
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
    final confirmed = await showDialog<bool>(
      context: context,
      barrierLabel: RemindersPage.cancelLabel,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text(RemindersPage.deleteQuestion),
        content: Text(
          '${reminder.title}\n${ReminderFormat.schedule(reminder)}',
          style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
        ),
        actions: [
          AppDialogActions(
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text(RemindersPage.cancelLabel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.dangerFill,
                  foregroundColor: AppColors.onFill,
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text(RemindersPage.deleteLabel),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed == true) await _run(reminder, _Action.delete);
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
