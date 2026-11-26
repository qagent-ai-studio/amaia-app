import 'dart:io';

import 'package:amaia/services/alive/alive_bootstrap.dart';
import 'package:amaia/services/alive/alive_payload.dart';
import 'package:amaia/services/alive/alive_service.dart';
import 'package:amaia/services/reminders/reminders_bootstrap.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logger/logger.dart';
import 'package:workmanager/workmanager.dart';

var logger = Logger(
  printer: PrettyPrinter(
    colors: true,
    printEmojis: true,
    dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
  ),
);

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();

    logger.i("Ejecutando tarea en segundo plano: $task");

    switch (task) {
      case Workmanager.iOSBackgroundTask:
        stderr.writeln("The iOS background fetch was triggered");
        break;
      case 'com.amaia.alive.task.periodic':
        await processPeriodicTask(task);
        break;
      default:
        break;
    }

    return Future.value(true);
  });
}

Future<void> processPeriodicTask(String task) async {
  try {
    await dotenv.load(fileName: ".env");
    await runPeriodicAlive(
        createAliveService(), () => createRemindersRepository().sync());
  } catch (err) {
    logger.e("Error ejecutando tarea en segundo plano: $task :$err");
  }
}

Future<void> runPeriodicAlive(
  AliveService service,
  Future<void> Function() syncReminders,
) async {
  final pending = await service.sendPendingDisconnect();
  final periodic = await service.send(AliveTrigger.periodic);
  logger.i('Señal de vida periodic: ${periodic.outcome.name}');
  final alive = periodic.alive ?? pending.alive;
  if (alive != null) await syncRemindersAfterAlive(alive, syncReminders);
}
