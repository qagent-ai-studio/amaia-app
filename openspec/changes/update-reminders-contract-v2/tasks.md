# Tasks

## 1. Contrato de recordatorios en inglés

- [x] 1.1 Agregar el valor `wire` en inglés a `ReminderCategory`, `ReminderKind`, `ReminderState` y `ReminderOrigin`, y un mapa de días `lun…dom` ↔ `mon…sun` en `ReminderDays`, sin cambiar los valores que usan SQLite y la UI. Reemplazar `toCreateJson` por `toApiJson(phone, action)` con `action`, `category`, `recurrence`, `title`, `time`, `date`, `days` y `comment`. Hacer que `fromJson` lea `category`, `recurrence`, `title`, `comment`, `date`, `time`, `days`, `state`, `origin` y `version`. Verificar con tests de `test/reminders/reminder_test.dart` que un único y un recurrente hacen la ida y vuelta API ↔ modelo ↔ fila, y que `deleted` y `completed` se reconocen como `isGone`
- [x] 1.2 Cambiar `RemindersApi` a `action: create/list/pause/resume/delete`. Leer `saved`, `duplicate`, `reminder`, `reminders` y `errors`, y renombrar `repeated` a `duplicate` en `ReminderCreation`. Verificar con `test/reminders/reminders_api_test.dart` el cuerpo exacto de cada acción, sin claves en español, y cada fila de la tabla de errores del documento v2 (400, 404 `phone_not_enabled` y `reminder_not_found`, 405, 409 `uuid_in_use`, `invalid_state`, `already_passed` y `conflict`, 413, 422 con `errors`, y 500)
- [x] 1.3 Cambiar el `switch` de `RemindersRepository._change` a `conflict`, `already_passed`, `invalid_state` y `reminder_not_found`. Verificar con tests del repositorio con API falsa que cada código produce el mismo `ReminderChangeOutcome` que antes
- [x] 1.4 Verificar que un pendiente guardado con la versión anterior se sube con el contrato nuevo. Hacerlo con un test del repositorio que precarga una fila `pending` con valores en español y comprueba el cuerpo en inglés enviado con el mismo `uuid`
- [ ] 1.5 Probar contra producción en un dispositivo: crear, listar, pausar, reanudar y borrar un recordatorio, y confirmar en logcat (o en la consola de Xcode) que las peticiones y las respuestas van en inglés. Ejecutar `flutter test test/reminders` en verde

## 2. Push con `data.type` y sincronización

- [x] 2.1 Agregar a `PushMessage` el campo `type` (`reminder`, `info`, `remindersChange`) leído de `data.type`, con `info` para un valor ausente o desconocido. Leer `reminderId` de `reminder_id`. Permitir que `remindersChange` no traiga `id`. Hacer que `PushNotificationType` se derive de `type`. Verificar con `test/push/push_message_test.dart` los tres payloads de ejemplo del documento v2, un `type` desconocido y que `recordatorio_id` ya no se lee
- [x] 2.2 Hacer que `PushService` reciba un callback `onRemindersChange`. Ante un mensaje `remindersChange` en primer plano, debe llamarlo sin presentar notificación, sin tocar la bandeja y sin informar delivered. Conectarlo en el arranque a `syncReminders(remindersRepository)`. Verificar con `test/push/push_service_test.dart` usando los fakes de `push_fakes.dart`: el callback se llama, y el presentador, la bandeja y el contador no cambian
- [x] 2.3 En `pushBackgroundHandler`, si `data.type` es `reminders_change`, sincronizar los recordatorios en Android y en iOS, inicializando Firebase, `.env` y el repositorio como en el callback de WorkManager. Mantener el comportamiento actual para los otros tipos. Agregar `remote-notification` a `UIBackgroundModes` en `ios/Runner/Info.plist`. Verificar con un test de la función de decisión extraída del handler y con `flutter build ios --no-codesign` sin errores
- [x] 2.4 Agregar un `WidgetsBindingObserver` global en el arranque que llame a `syncReminders` en `AppLifecycleState.resumed`. Verificar con un test de widgets que simula `resumed` y comprueba una llamada a `sync()` en un `RemindersSource` falso
- [x] 2.5 Revisar que `ios/NotificationService/NotificationService.swift` y la bandeja no dependan de `recordatorio_id`, y que el `type` de la bandeja siga usando `reminder` e `info`. Verificar con `grep -rn recordatorio_id lib ios` sin resultados
- [ ] 2.6 Probar en un dispositivo Android y en uno iOS enviando desde la consola de Firebase los tres payloads del documento v2: el `reminder` aparece con el ícono de calendario, el `info` con el de información, y el `reminders_change` no muestra nada y deja la lista sincronizada con la app abierta y en background. Volver a la app desde background y confirmar en el log una sincronización. Ejecutar `flutter test test/push` en verde

## 3. Edición de recordatorios

- [x] 3.1 Agregar `RemindersApi.update(phone, reminder)` con `action: update`, el recordatorio completo y `version`, que devuelva el recordatorio y `changed`. Agregar a `RemindersApiException` el campo opcional `reminder`, leído del cuerpo del 409. Verificar con tests de `reminders_api_test.dart` el cuerpo (incluido `comment` en un único y la ausencia de `days`), la respuesta 200 con `changed` en `true` y en `false`, y el 409 `conflict` con `reminder`
- [x] 3.2 Agregar `update(Reminder)` a `RemindersSource` y a `RemindersRepository`, con el nuevo resultado `ReminderChangeOutcome.modifiedElsewhere`:
  - 200: guarda la respuesta.
  - 409 `conflict` con `reminder`: guarda ese recordatorio y devuelve `modifiedElsewhere`.
  - 409 `invalid_state` o 404: sincroniza y devuelve `stale`.
  - Sin red: devuelve `offline` sin tocar la copia.
  - Recordatorio no sincronizado: devuelve `failed`.

  Verificar cada caso con tests del repositorio con API y store falsos
- [x] 3.3 Agregar a `ReminderWizardPage` el parámetro `initial`. Con un valor, el asistente precarga todos los campos, conserva `uuid`, `version`, `serverId`, estado y origen, abre en el paso 1 con las respuestas actuales marcadas, muestra en el resumen «Guardar cambios» y llama a `source.update`. Ante `offline` o `failed`, se queda en el resumen con el aviso. Ante `modifiedElsewhere` o `stale`, muestra el mensaje correspondiente y vuelve a la lista. Verificar con tests de widgets: cambiar la hora de un medicamento, pasar un Otra cosa de semanal a una vez, conservar el comentario, editar uno pausado y ver cada mensaje de error
- [x] 3.4 Agregar en `RemindersPage` la acción «Editar» en cada tarjeta con `sync == synced`, incluidos los de origen web, que abre el asistente con `initial`. Ocultarla en los pendientes y en los no guardados. Verificar con tests de widgets en `test/reminders/reminders_page_test.dart`
- [x] 3.5 Agregar los tests de accesibilidad del modo edición: la etiqueta de la acción Editar para el lector de pantalla, el resumen y el botón «Guardar cambios» con la escala de texto al máximo. Verificar con `flutter test test/accessibility`
- [ ] 3.6 Probar contra producción en un dispositivo: editar la hora de un recordatorio propio y uno de origen web. Después cambiar uno en la ficha de AMAIA y editarlo desde la app con la versión anterior, y confirmar el aviso de «modificado en la ficha» y que la lista muestra lo que hay en AMAIA. Ejecutar `flutter test` completo en verde

## Workflow follow-up

- Avisar a AMAIA la fecha de publicación de la App para que acuerden el retiro de los nombres en español.
- Avisar a AMAIA que la App 2.2.0 está lista, para que activen el envío real de los push.
- Archivar `add-reminders` antes de este cambio, para que los requisitos agregados aquí queden sobre su spec.
