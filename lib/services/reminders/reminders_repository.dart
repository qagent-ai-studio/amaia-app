import 'dart:async';

import 'package:amaia/services/reminders/reminder.dart';
import 'package:amaia/services/reminders/reminders_api.dart';
import 'package:amaia/services/reminders/reminders_store.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

enum ReminderCreateOutcome { saved, queued, rejected }

enum ReminderChangeOutcome {
  done,
  offline,
  conflict,
  modifiedElsewhere,
  expired,
  stale,
  failed,
}

class ReminderCreateResult {
  const ReminderCreateResult(this.outcome, this.reminder);

  final ReminderCreateOutcome outcome;
  final Reminder reminder;
}

abstract class RemindersSource {
  ValueListenable<List<Reminder>?> get reminders;

  ValueListenable<bool> get offline;

  Future<void> sync();

  Future<ReminderCreateResult> create(Reminder draft);

  Future<ReminderChangeOutcome> pause(Reminder reminder);

  Future<ReminderChangeOutcome> resume(Reminder reminder);

  Future<ReminderChangeOutcome> delete(Reminder reminder);

  Future<ReminderChangeOutcome> update(Reminder reminder);
}

class RemindersRepository implements RemindersSource {
  RemindersRepository({
    required RemindersApi api,
    required RemindersStore store,
    required Future<String?> Function() phone,
    Logger? logger,
  })  : _api = api,
        _store = store,
        _phone = phone,
        _logger = logger ?? Logger();

  final RemindersApi _api;
  final RemindersStore _store;
  final Future<String?> Function() _phone;
  final Logger _logger;
  final ValueNotifier<List<Reminder>?> _reminders = ValueNotifier(null);
  final ValueNotifier<bool> _offline = ValueNotifier(false);
  Future<void>? _running;

  @override
  ValueListenable<List<Reminder>?> get reminders => _reminders;

  @override
  ValueListenable<bool> get offline => _offline;

  @override
  Future<void> sync() {
    return _running ??= _sync().whenComplete(() => _running = null);
  }

  @override
  Future<ReminderCreateResult> create(Reminder draft) async {
    final pending = draft.copyWith(sync: ReminderSync.pending);
    await _store.save(pending);
    await _publish();
    final phone = await _phone();
    if (phone == null) {
      return ReminderCreateResult(ReminderCreateOutcome.queued, pending);
    }
    final result = await _upload(phone, pending);
    await _publish();
    return result;
  }

  @override
  Future<ReminderChangeOutcome> pause(Reminder reminder) =>
      _change(reminder, (phone) => _api.pause(phone, reminder.uuid));

  @override
  Future<ReminderChangeOutcome> resume(Reminder reminder) =>
      _change(reminder, (phone) => _api.resume(phone, reminder.uuid));

  @override
  Future<ReminderChangeOutcome> delete(Reminder reminder) async {
    if (reminder.sync != ReminderSync.synced) {
      await _store.remove(reminder.uuid);
      await _publish();
      return ReminderChangeOutcome.done;
    }
    final outcome = await _change(
      reminder,
      (phone) => _api.delete(phone, reminder.uuid),
    );
    return outcome == ReminderChangeOutcome.stale
        ? ReminderChangeOutcome.done
        : outcome;
  }

  @override
  Future<ReminderChangeOutcome> update(Reminder reminder) async {
    if (reminder.sync != ReminderSync.synced) {
      return ReminderChangeOutcome.failed;
    }
    final phone = await _phone();
    if (phone == null) return ReminderChangeOutcome.failed;
    try {
      final result = await _api.update(phone, reminder);
      await _store.save(result.reminder);
      _offline.value = false;
      await _publish();
      return ReminderChangeOutcome.done;
    } on RemindersApiException catch (error) {
      if (error.isNetwork) {
        _offline.value = true;
        return ReminderChangeOutcome.offline;
      }
      switch (error.error) {
        case 'conflict':
          final current = error.reminder;
          if (current == null) {
            await sync();
            return ReminderChangeOutcome.conflict;
          }
          await _store.save(current);
          await _publish();
          return ReminderChangeOutcome.modifiedElsewhere;
        case 'invalid_state':
        case 'reminder_not_found':
          await sync();
          return ReminderChangeOutcome.stale;
      }
      _logger.w('No se pudo editar el recordatorio ${reminder.uuid}: $error');
      return ReminderChangeOutcome.failed;
    }
  }

  Future<void> _sync() async {
    try {
      final phone = await _phone();
      if (phone == null) return;
      for (final reminder in await _store.load()) {
        if (reminder.sync == ReminderSync.pending) {
          await _upload(phone, reminder);
        }
      }
      final remote = await _api.list(phone);
      await _store.replaceSynced(remote);
      _offline.value = false;
    } on RemindersApiException catch (error) {
      _offline.value = error.isNetwork;
      _logger.w('No se pudo sincronizar los recordatorios: $error');
    } finally {
      await _publish();
    }
  }

  Future<ReminderCreateResult> _upload(String phone, Reminder pending) async {
    try {
      final result = await _api.create(phone, pending);
      if (!result.saved) {
        return ReminderCreateResult(ReminderCreateOutcome.queued, pending);
      }
      final saved = result.reminder.copyWith(sync: ReminderSync.synced);
      await _store.save(saved);
      return ReminderCreateResult(ReminderCreateOutcome.saved, saved);
    } on RemindersApiException catch (error) {
      if (error.isRetryable) {
        _offline.value = error.isNetwork;
        return ReminderCreateResult(ReminderCreateOutcome.queued, pending);
      }
      _logger.w('AMAIA rechazó el recordatorio ${pending.uuid}: $error');
      final rejected = pending.copyWith(sync: ReminderSync.rejected);
      await _store.save(rejected);
      return ReminderCreateResult(ReminderCreateOutcome.rejected, rejected);
    }
  }

  Future<ReminderChangeOutcome> _change(
    Reminder reminder,
    Future<Reminder> Function(String phone) request,
  ) async {
    if (reminder.sync != ReminderSync.synced) {
      return ReminderChangeOutcome.failed;
    }
    final phone = await _phone();
    if (phone == null) return ReminderChangeOutcome.failed;
    try {
      final updated = await request(phone);
      if (updated.state.isGone) {
        await _store.remove(reminder.uuid);
      } else {
        await _store.save(updated);
      }
      _offline.value = false;
      await _publish();
      return ReminderChangeOutcome.done;
    } on RemindersApiException catch (error) {
      if (error.isNetwork) {
        _offline.value = true;
        return ReminderChangeOutcome.offline;
      }
      switch (error.error) {
        case 'conflict':
          await sync();
          return ReminderChangeOutcome.conflict;
        case 'already_passed':
          return ReminderChangeOutcome.expired;
        case 'invalid_state':
        case 'reminder_not_found':
          await sync();
          return ReminderChangeOutcome.stale;
      }
      _logger.w('No se pudo cambiar el recordatorio ${reminder.uuid}: $error');
      return ReminderChangeOutcome.failed;
    }
  }

  Future<void> _publish() async {
    _reminders.value = await _store.load();
  }
}
