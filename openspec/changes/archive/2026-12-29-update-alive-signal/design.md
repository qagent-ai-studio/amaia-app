# Design

## Context

- `callbackDispatcher` ejecuta `com.amaia.alive.task.periodic` cada 4 horas (Workmanager en Android, `BGTaskScheduler` en iOS desde `AppDelegate`). Solo envía lunes, miércoles y viernes. Manda `phone` y `battery_device` a `URL_CHECK_ALIVE`, y si no hay internet envía el SMS `ALIVEAPP`. Si la respuesta trae `status: '0'`, marca `value = 2` en la tabla `alive` de sqflite. `checkAlive()` en `main.dart` revisa esa marca cada 15 segundos y lleva a `ClosePage`.
- `battery_device` sale de `DeviceStorage.getLastConnectedDevice()` (sqflite, la escribe Flutter). Los servicios nativos guardan su propia batería en `mk_button_config` en Android y en `UserDefaults.standard` en iOS, con la clave `<mac>_batteryPercent`. Ninguno guarda el estado de conexión, el estado del Bluetooth ni la hora del último clic.
- El isolate de Workmanager solo tiene los plugins de `GeneratedPluginRegistrant`. Los canales propios (`MkButtonChannel`, `MkButtoniOSChannel`) no están disponibles ahí.
- `package_info_plus` y `device_info_plus` ya están en `pubspec.lock` como dependencias transitivas.
- `PushService` obtiene el FID, lo envía a `URL_PUSH_TOKEN` y lo guarda en `push_registration_id`.

## Goals / Non-Goals

**Goals:**
- Un solo contrato con el mismo JSON, lo envíe Dart (`periodic`, `immediate`) o el servicio nativo del botón (`ble_disconnected`, `ble_connected`).
- Que Dart lea el estado del botón que escriben los servicios nativos, sin un canal propio, para que funcione también en el isolate de Workmanager.

**Non-Goals:**
- Enviar la señal desde la Notification Service Extension o desde la push.
- Reemplazar Workmanager o el registro de `BGTaskScheduler`.
- Reescribir `ClosePage` ni el flujo de desactivación.

## Decisions

### 1. Tres emisores con el mismo contrato

- **Dart** (`AliveService`, en `lib/services/alive/`): `periodic` e `immediate`. Lo usan la tarea periódica, el arranque de la app y la validación del teléfono.
- **Kotlin** (`AliveSender.kt`): `ble_disconnected` y `ble_connected`, desde `MkButtonBackgroundService`.
- **Swift** (`AliveSender.swift`, solo en el target `Runner`): los mismos dos triggers, desde `MkButtoniOSService`.

Los avisos del botón salen de código nativo porque la desconexión ocurre casi siempre con Flutter detenido. Se descartó levantar un motor de Flutter desde el servicio nativo solo para enviar un JSON: es más pesado que armarlo en nativo y no funciona igual en iOS en background.

Para que los tres cuerpos no se desalineen, los cuatro casos del contrato (Android con botón conectado, iOS, sin botón y botón desconectado) quedan como fixtures JSON en `test/alive/`. El test de Dart y un test JVM de Kotlin comparan su salida con ellos. Swift se compara contra los mismos fixtures en la prueba en dispositivo, y el documento del contrato los usa como ejemplo.

### 2. El estado del botón queda en el almacén de `shared_preferences`

Los servicios nativos escriben el estado del botón donde Dart lo lee con `SharedPreferences` (después de un `reload()`, porque otro proceso o isolate pudo cambiarlo):
- **Android:** el archivo `FlutterSharedPreferences`, con claves que empiezan con `flutter.`.
- **iOS:** `UserDefaults.standard` con el mismo prefijo.

Las claves corresponden una a una con el objeto `ble`: `flutter.ble_paired`, `flutter.ble_mac`, `flutter.ble_bluetooth_enabled`, `flutter.ble_connected`, `flutter.ble_connected_recorded_at`, `flutter.ble_last_connected_at`, `flutter.ble_battery`, `flutter.ble_battery_recorded_at` y `flutter.ble_last_click_at`. Las horas se guardan en milisegundos desde epoch y se convierten a ISO 8601 con zona horaria al armar la señal. De ahí sale también `battery_device`, que deja de leer sqflite. Así queda una sola fuente.

Quién escribe cada clave:
- `connected` y `connected_recorded_at`: el servicio nativo, al conectar y desconectar. Al conectar, también `last_connected_at`.
- `battery` y `battery_recorded_at`: el servicio nativo, en cada lectura de batería.
- `last_click_at`: el servicio nativo, al recibir un clic, donde hoy se guarda el log.
- `bluetooth_enabled`: el receptor del estado del adaptador en Android y `centralManagerDidUpdateState` en iOS.
- `paired` y `mac`: Flutter al vincular, junto con `connected: true` y su hora, porque la primera conexión ocurre antes de que exista `ble_mac`. Al desvincular, Flutter y el servicio nativo borran todas las claves `ble_` y dejan `paired: false`.
- El servicio nativo solo escribe si el evento es del botón guardado en `ble_mac`. Si `ble_paired` todavía no existe (una app actualizada que aún no se abrió), adopta el botón del evento. Con `paired: false` ignora los eventos, para que un evento rezagado después de desvincular no vuelva a vincular el botón.
- La URL de la señal vive en `.env`, que el código nativo no lee. `startAlive` la copia a `flutter.URL_CHECK_ALIVE`.

Se descartó un `MethodChannel` para leer `mk_button_config`, porque no existe en el isolate de Workmanager. También se descartó copiar el estado a sqflite desde Dart, porque el servicio nativo cambia el estado con Flutter detenido.

### 3. FID

`PushService` ya guarda el FID en `flutter.push_registration_id` cada vez que Firebase entrega uno (`onRegistered` → `registerDevice` → `setRegistrationId`). La señal lee esa clave y no se crea otra. Los emisores nativos lo leen del mismo almacén. Si todavía no existe, `fid` va en `null`.

### 4. Intervalo y envío inmediato

- `flutter.alive_last_sent_at` guarda la hora del último envío exitoso, de cualquier trigger y de cualquier emisor, o del último SMS `ALIVEAPP`.
- **`periodic`:** envía si pasaron 12 horas menos 1 hora de tolerancia desde `alive_last_sent_at`. La tolerancia existe porque Workmanager corre cada 4 horas con retraso: sin ella, un intervalo de 12 horas terminaría en envíos cada 16. El intervalo es una constante, pendiente de confirmar con el cliente.
- **`immediate`:** envía siempre, sin mirar el intervalo, y si sale bien actualiza `alive_last_sent_at`. Así, si el beneficiario abre la app seguido, la tarea periódica no repite envíos.
- **Apertura:** es el arranque en frío de la app en `main.dart`, sin `await`. Volver desde segundo plano no envía, para no duplicar la señal cada vez que el beneficiario cambia de app.
- **Instalación:** al terminar la validación del teléfono. Es el primer momento en que la app tiene `phone`.

### 5. Avisos del botón: espera de 2 minutos

El servicio nativo maneja dos claves más: `flutter.ble_disconnected_since`, con la hora de la desconexión, y `flutter.ble_disconnect_pending`.

- **Al desconectar:** guarda `ble_disconnected_since`, marca `ble_disconnect_pending` y programa una revisión a los 2 minutos.
- **En la revisión:** si el botón sigue desconectado y la marca sigue puesta, envía `ble_disconnected` y borra la marca. Si el envío falla, la marca queda para el siguiente intento.
- **Al conectar:** si `ble_disconnected_since` es de hace 2 minutos o más, envía `ble_connected`. Después borra las dos claves y cancela la revisión pendiente. Si la desconexión duró menos, no envía nada.
- **Al desvincular:** borra las claves y cancela la revisión, sin enviar.
- La primera conexión después de vincular no tiene `ble_disconnected_since`, así que no envía.

Cómo se programa la revisión en cada plataforma:
- **Android:** `AlarmManager.setAndAllowWhileIdle`, que corre aunque el teléfono esté en Doze. Se descartó `Handler.postDelayed`, que se congela en Doze. En Doze, la alarma puede llegar algunos minutos tarde: el aviso sale a los 2 minutos o un poco después, nunca antes.
- **iOS:** con la app activa o en background con tiempo, un `DispatchWorkItem` a los 2 minutos dentro de `beginBackgroundTask`. Si iOS suspende la app antes, la marca queda puesta, y la próxima vez que la app corra la revisa antes de cualquier otro envío: la tarea periódica o el arranque desde Dart, o un evento BLE desde Swift. Si el botón sigue desconectado, envía `ble_disconnected`. Dart lo hace con su propio `AliveService`, porque arma el mismo contrato.

### 6. Permisos

`recorded_at` es la hora en que se leyeron los permisos. Hoy coincide con `sent_at`, porque se leen al enviar.

En Dart se leen con `permission_handler`:
- `sms`, `phone`: en iOS no se consultan y valen `not_applicable`.
- `location` (`Permission.location`) y `location_background` (`Permission.locationAlways`).
- `notifications`.
- `bluetooth`: `bluetoothConnect` en Android 12 o superior y `bluetooth` en iOS. En Android 11 o anterior no existe ese permiso de ejecución y vale `granted`.

`PermissionStatus` se traduce al contrato así:
- `granted`, `denied`, `permanentlyDenied`, `restricted`, `limited` y `provisional` pasan a `granted`, `denied`, `permanently_denied`, `restricted`, `limited` y `provisional`.

En el isolate de Workmanager `permission_handler` funciona igual, porque solo consulta el estado y no pide permisos.

En nativo:
- **Kotlin:** `ContextCompat.checkSelfPermission` sobre los mismos permisos (`ACCESS_BACKGROUND_LOCATION` para `location_background`) y `NotificationManagerCompat.areNotificationsEnabled()`. Sin una actividad no se distingue `denied` de `permanently_denied`, así que usa `denied`.
- **Swift:** igual que `permission_handler` en iOS, un permiso negado se informa como `permanently_denied` y uno sin preguntar como `denied`. Usa `UNUserNotificationCenter.getNotificationSettings` (`.provisional` da `provisional`), `CLLocationManager().authorizationStatus` (`authorizedAlways` da `granted` en las dos claves de ubicación y `authorizedWhenInUse` da `granted` y `denied`) y `CBManager.authorization`.

### 7. Datos de la app

`package_info_plus` y `device_info_plus` pasan a ser dependencias directas, con las versiones que ya están en el lock. No se agrega ningún paquete nuevo. `app_version` y `build_number` salen de `PackageInfo.version` y `PackageInfo.buildNumber`. `os_version` sale de `AndroidDeviceInfo.version.release` y de `IosDeviceInfo.systemVersion`. En nativo se usan `PackageManager.getPackageInfo` y `Build.VERSION.RELEASE`, y `CFBundleShortVersionString`, `CFBundleVersion` y `UIDevice.current.systemVersion`.

### 8. Desactivación remota

`AliveService` procesa la respuesta igual que hoy `processPeriodicTask`: con `status: '0'` marca `value = 2` en la tabla `alive`. Los emisores nativos no escriben en sqflite: guardan `flutter.alive_disabled = true`, y `checkAlive()` lee esa marca además de la tabla, escribe `value = 2` y la borra. Con la app abierta, el `checkAlive()` que corre cada 15 segundos lleva a `ClosePage`. Desde la tarea periódica, lo hace al abrirse la app.

`syncRemindersAfterAlive` se sigue llamando después de la señal `periodic` y no sincroniza cuando se desactiva.

### 9. Cambios en `processPeriodicTask`

Deja de revisar el día de la semana. Primero envía el `ble_disconnected` pendiente si corresponde, y después usa `AliveService` con `periodic`. Sin internet, envía el SMS `ALIVEAPP` solo si ya pasó el intervalo, y la hora del SMS cuenta como envío.

## Risks / Trade-offs

- [iOS no garantiza `BGTaskScheduler`, sobre todo si la app se cerró deslizándola] → El envío `immediate` al abrir la app cubre ese caso. Es un límite de iOS ya aceptado en la propuesta.
- [Tres implementaciones del mismo cuerpo] → Fixtures JSON compartidos, tests de Dart y de Kotlin contra ellos, y comparación de Swift en la prueba en dispositivo.
- [En iOS con la app suspendida, `ble_disconnected` puede llegar mucho después de los 2 minutos] → La marca pendiente se revisa en la siguiente ejecución, y el cuerpo trae `connected_recorded_at` con la hora real de la desconexión. Es un límite de iOS.
- [En Android, Doze retrasa la alarma de 2 minutos] → `setAndAllowWhileIdle` asegura que corre. El retraso es de pocos minutos, y la hora real va en `connected_recorded_at`.
- [El botón se desconecta y reconecta muchas veces] → La espera de 2 minutos filtra las desconexiones breves, y `ble_connected` solo sale después de una desconexión que duró.
- [Si el beneficiario abre la app muchas veces seguidas, envía una señal cada vez] → Es el comportamiento pedido. Solo cuenta el arranque en frío, no volver desde segundo plano.
- [Con el beneficiario sin internet, la tarea periódica envía un SMS cada 12 horas] → Hoy se envía en cada ejecución de lunes, miércoles y viernes, así que el cambio reduce los SMS en esos días aunque los extiende a toda la semana.

## Migration Plan

1. Publicar la app con el contrato nuevo. `phone` y `battery_device` siguen igual, así que Amaia web puede ignorar los campos nuevos hasta implementarlos.
2. Al actualizar, el estado del botón todavía no tiene valores: `connected` llega en `null` hasta el primer evento nativo. Para que `paired`, `mac`, `battery` y `last_connected_at` no lleguen vacíos, Flutter los copia una sola vez desde sqflite (`getLastConnectedDevice`) si `flutter.ble_paired` no existe.
3. Entregar `docs/contrato_senal_vida.md` a Amaia web.
4. Rollback: volver a la versión anterior de la app. El servidor no guarda nada que dependa de los campos nuevos.

## Open Questions

- Frecuencia final de 8 o 12 horas: solo cambia la constante del intervalo.
