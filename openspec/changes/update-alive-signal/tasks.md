# Tasks

## 1. Señal desde Dart: contrato, periódica e inmediata

- [x] 1.1 Agregar `package_info_plus` y `device_info_plus` como dependencias directas con las versiones del lock y verificar que `flutter pub get` no cambia otras versiones en `pubspec.lock`
- [x] 1.2 Crear `AliveService` en `lib/services/alive/`, con el armado del cuerpo `schema_version: 1` (phone, fid, battery_device, sent_at, trigger, app, permissions, ble) a partir de `SharedPreferences`, `permission_handler` y la información del dispositivo, todo inyectable. Crear en `test/alive/` los fixtures de los cuatro casos del contrato (Android conectado, iOS, sin botón, desconectado) y verificar con tests que la salida coincide con cada uno, que `location_background` y `provisional` se mapean bien y que en iOS SMS y llamada valen `not_applicable`
- [x] 1.3 Implementar en `AliveService` las reglas de envío: `periodic` con intervalo de 12 horas y 1 hora de tolerancia, `immediate` sin intervalo, y `flutter.alive_last_sent_at` escrito solo en envíos exitosos. Verificar con tests que 11 h 30 envía, que 8 h no envía, que un `immediate` reciente frena el `periodic`, que `immediate` siempre envía y que un fallo no cuenta
- [x] 1.4 Procesar la respuesta en `AliveService`: `status: '0'` marca `value = 2` en la tabla `alive`. Agregar a `checkAlive()` la lectura de `flutter.alive_disabled`, que escriben los emisores nativos. Verificar con tests las dos vías de desactivación
- [x] 1.5 Reemplazar el cuerpo de `processPeriodicTask` por `AliveService` con `periodic`, sin la regla de los días, enviando antes el `ble_disconnected` pendiente si `flutter.ble_disconnect_pending` está puesto y el botón sigue desconectado, con el SMS `ALIVEAPP` solo cuando corresponde por intervalo y contando como envío, y manteniendo `syncRemindersAfterAlive`. Verificar con tests del dispatcher con fakes de red y de SMS
- [x] 1.6 Leer el FID de `flutter.push_registration_id`, que `PushService` ya guarda al registrar el dispositivo. Verificar con un test que la clave que guarda push es la que lee la señal
- [x] 1.7 Enviar `immediate` al arrancar en `main.dart` (sin `await`) y al terminar la validación del teléfono, enviando antes el `ble_disconnected` pendiente si corresponde. Copiar una sola vez `paired`, `mac`, `battery` y `last_connected_at` desde sqflite si `flutter.ble_paired` no existe. Verificar con un test de la migración, con un test de que volver desde segundo plano no envía, y viendo los envíos en el log de la app en un emulador
- [x] 1.8 Escribir `docs/contrato_senal_vida.md` para Amaia web, con los campos, los valores de los permisos, los cuatro triggers con la espera de 2 minutos, el SMS sin internet, `status: '0'` y los cuatro casos como ejemplo. Verificar que coincide campo a campo con los fixtures de `test/alive/`

## 2. Estado del botón desde los servicios nativos

- [ ] 2.1 Android: en `MkButtonBackgroundService` y `MkButtonChannel`, escribir en `FlutterSharedPreferences` las claves `flutter.ble_*` al conectar, al desconectar, al leer la batería, al recibir un clic, al cambiar el estado del Bluetooth y al quitar el dispositivo. Verificar con `adb shell run-as` que el archivo tiene las claves después de conectar, presionar el botón, apagar el Bluetooth y desconectar
- [ ] 2.2 iOS: en `MkButtoniOSService`, escribir las mismas claves en `UserDefaults.standard`, incluido `last_click_at` en `handleButtonPress` y `bluetooth_enabled` en `centralManagerDidUpdateState`. Verificar en el dispositivo con el log de Xcode que las claves cambian al conectar, presionar el botón y desconectar
- [x] 2.3 Flutter: escribir `flutter.ble_paired` y `flutter.ble_mac` al vincular, y borrar las claves `ble_` al desvincular. Leer en `AliveService` el estado desde estas claves y no desde sqflite. Verificar con tests que `battery_device` sale de `flutter.ble_battery` y que al desvincular el cuerpo queda igual al fixture sin botón

## 3. Avisos del botón desde código nativo

- [x] 3.1 Android: crear `AliveSender.kt` con el mismo cuerpo, `alive_last_sent_at` y `flutter.alive_disabled`. Verificar con un test JVM que el cuerpo coincide con los fixtures de `test/alive/`
- [ ] 3.2 Android: en `MkButtonBackgroundService`, implementar la espera de 2 minutos con `ble_disconnected_since`, `ble_disconnect_pending` y `AlarmManager.setAndAllowWhileIdle`; enviar `ble_disconnected` y `ble_connected` según las reglas, y cancelar al desvincular. Verificar en el dispositivo con la app cerrada: una desconexión de 40 segundos no envía nada, una de 3 minutos envía `ble_disconnected` y al reconectar envía `ble_connected`
- [ ] 3.3 iOS: crear `AliveSender.swift` en el target `Runner` con el mismo cuerpo y las mismas claves, e implementar en `MkButtoniOSService` la espera con `beginBackgroundTask` y la revisión de la marca pendiente en cada evento BLE. Verificar en el dispositivo con la app en background los mismos tres casos de 3.2, y que con la app suspendida el aviso pendiente sale en la siguiente ejecución

## 4. Verificación integrada

- [ ] 4.1 Con la app instalada en Android y en iOS, enviar las señales a un endpoint de prueba y comparar los cuerpos de los cuatro triggers con los fixtures. Probar: la instalación y la apertura envían `immediate`; la tarea periódica forzada envía `periodic` con los datos del botón registrados con la app cerrada; y la desactivación con `status: '0'` desde `ble_disconnected`, que lleva a `ClosePage` al abrir la app
