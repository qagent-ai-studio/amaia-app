import 'package:amaia/db/database_helper.dart';
import 'package:amaia/models/alive.dart';
import 'package:amaia/services/push/push_preferences.dart';
import 'package:amaia/services/reminders/reminders_api.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/services/reminders/reminders_store.dart';
import 'package:flutter/widgets.dart';
import 'package:logger/logger.dart';

RemindersRepository? remindersRepository;

RemindersRepository createRemindersRepository() {
  final repository = RemindersRepository(
    api: RemindersApi.fromEnv(),
    store: RemindersStore(() => DatabaseHelper().database),
    phone: SharedPushPreferences().phone,
  );
  remindersRepository = repository;
  return repository;
}

Future<void> syncReminders(RemindersSource? source) async {
  if (source == null) return;
  try {
    await source.sync();
  } catch (error) {
    Logger().w('No se pudo sincronizar los recordatorios: $error');
  }
}

Future<void> syncRemindersAfterAlive(
  Alive alive,
  Future<void> Function() sync,
) async {
  if (alive.status == '0') return;
  try {
    await sync();
  } catch (error) {
    Logger()
        .w('No se pudo sincronizar los recordatorios tras el Alive: $error');
  }
}

class RemindersForegroundSync with WidgetsBindingObserver {
  RemindersForegroundSync(this._source);

  final RemindersSource? Function() _source;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncReminders(_source());
  }
}
