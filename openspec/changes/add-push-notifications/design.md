# Design

## Context

Ver `proposal.md` para la motivación y `specs/` para los requisitos.

Estado actual que condiciona el enfoque:

- `firebase_core` y `firebase_messaging` están en `pubspec.yaml` sin uso. No existen `google-services.json`, `GoogleService-Info.plist`, `firebase_options.dart`, el plugin de Google Services en Gradle ni un archivo `.entitlements` en iOS.
- Los identificadores son distintos por plataforma: `cl.mistatas.amaia` en Android y `cl.mistatas.amaia.want` en iOS. iOS tiene un mínimo de 15.0 y Android un `minSdk` de 26.
- `AppDelegate.swift` se asigna como delegado de `UNUserNotificationCenter` y sobrescribe `willPresent` con `[.alert, .sound]` sin llamar a `super`. Así muestra las notificaciones locales del botón BLE, pero también impide que los plugins reciban el evento de primer plano.
- Android ya declara `POST_NOTIFICATIONS` y tiene dos canales nativos del botón BLE ("MK Button Service" y "MK Button Emergencias").
- La app identifica al beneficiario por el teléfono guardado en `SharedPreferences` (`phone`), que en iOS queda en `UserDefaults.standard` como `flutter.phone`. Las URLs vienen de `.env`, y `main.dart` ya copia `URL_SMS_IOS` a preferencias para que el código nativo la lea.
- La navegación principal es un `NavigationBar` con 3 destinos dentro de un `MaterialApp` anidado (`HomePage`), y la base local es `sqflite` en versión 3.
- Los endpoints de Amaia web no existen todavía. Los desarrolla otro departamento a partir del contrato de este cambio.

## Goals / Non-Goals

**Goals:**

- Recibir y mostrar notificaciones con el mismo comportamiento con la app abierta, en segundo plano o cerrada.
- Informar "entregado" de forma confiable en ambas plataformas, incluido iOS con la app cerrada.
- Poder desarrollar y probar la app antes de que existan los endpoints, a partir del contrato.

**Non-Goals:**

- Autenticar las llamadas. Se mantiene la identificación por teléfono (ver `proposal.md`).
- Notificaciones enriquecidas con imágenes, acciones o respuestas rápidas.
- Usar la Notification Service Extension para la señal de vida; eso se agrega en `update-alive-signal`.

## Decisions

### 1. Firebase configurado con `flutterfire configure`

`firebase_options.dart` y los archivos nativos se generan con `flutterfire configure` sobre el proyecto de Firebase de Mistatas. Firebase se inicializa en `main()` antes de `runApp` y también en el handler de segundo plano, que corre en un isolate propio.

Si la inicialización falla, por ejemplo porque aún no existen los archivos de configuración, el servicio usa una mensajería deshabilitada: la app arranca, la bandeja funciona contra Amaia web y solo se pierden la recepción y el registro.

- **Alternativa descartada:** inicializar solo desde los archivos nativos, sin `firebase_options.dart`. Exige configuración distinta por plataforma y no sirve para el isolate de segundo plano.

### 2. Mensajes con `notification` y `data`

Amaia web envía cada mensaje con un bloque `notification` (título y texto) y un bloque `data` con `id` y `group`. En Android lleva `android.notification.channel_id = avisos_recordatorios` y `tag = group`. En iOS lleva `mutable-content: 1` y el encabezado `apns-collapse-id = group`.

- Con la app cerrada o en segundo plano, el sistema muestra la notificación sin depender de que el código de Flutter corra, y `tag` y `apns-collapse-id` reemplazan la anterior del mismo grupo.
- **Alternativa descartada:** mensajes solo de datos que la app convierte en notificación. En iOS no se muestran con la app cerrada, y en Android dependen de que el handler corra a tiempo.

### 3. Presentación en primer plano

- **Android:** `onMessage` publica la notificación con `flutter_local_notifications` en el canal `avisos_recordatorios`, con un identificador numérico derivado de `group`, de modo que un reenvío reemplace la anterior.
- **iOS:** `willPresent` en `AppDelegate` llama a `super` para los mensajes remotos, que llegan a los plugins, y mantiene `[.alert, .sound]` para los locales del botón BLE. `setForegroundNotificationPresentationOptions(alert, sound)` hace que el sistema muestre la remota, así que en iOS no se publica una notificación local que la duplique.
- El canal `avisos_recordatorios` ("Avisos y recordatorios", importancia alta) se crea al iniciar la app, para que exista antes de la primera push con la app cerrada.

### 4. Entregado por plataforma

| Plataforma | Quién informa | Cuándo |
|---|---|---|
| Android | `onMessage` y el handler de segundo plano de `firebase_messaging` | Al recibir el mensaje, con la app abierta, en segundo plano o cerrada |
| iOS | Notification Service Extension | Antes de mostrar cada notificación con `mutable-content`, en cualquier estado de la app |

En iOS, el código de Flutter no informa "entregado", para no duplicarlo. El contrato pide que Amaia web trate "entregado" y "leído" como idempotentes por `id`, así que un reenvío no genera dos eventos.

### 5. Notification Service Extension y App Group

Se agrega el target `NotificationService` (`cl.mistatas.amaia.want.NotificationService`) en Swift, sin dependencias de terceros. Su código, su `Info.plist` y sus entitlements viven en `ios/NotificationService/`; el target se crea en Xcode apuntando a esos archivos, porque requiere el equipo de firma y el App Group de la cuenta de Mistatas. Recibe el mensaje, hace un `POST` de "entregado" con `URLSession` y entrega el contenido sin cambios. Si el `POST` no termina antes del tiempo límite, la notificación se muestra igual.

La extensión es otro proceso y no lee `UserDefaults.standard`. Por eso el App Group `group.cl.mistatas.amaia` comparte un `UserDefaults(suiteName:)` con el teléfono y la URL de estado. `AppDelegate` copia `flutter.phone` y `flutter.URL_PUSH_STATUS` a esa suite en cada arranque, y un `MethodChannel` (`com.mistatas.amaia.shared`) la actualiza cuando la validación del teléfono termina.

- **Alternativa descartada:** el SDK de Firebase dentro de la extensión. No hace falta para un `POST` y aumenta la memoria que usa, que está limitada.

### 6. Servicio de notificaciones en Flutter

Un servicio único concentra el registro del token, la recepción, la presentación en Android, los estados y la navegación al tocar una notificación. Las llamadas HTTP pasan por un cliente que recibe las URLs desde `.env` (`URL_PUSH_TOKEN`, `URL_PUSH_STATUS` y `URL_NOTIFICATIONS`) y un `http.Client` inyectable, para probarlo sin red ni Firebase. La mensajería de Firebase también queda detrás de una interfaz, para reemplazarla en los tests.

### 7. Registro del dispositivo con el Firebase Installation ID

`firebase_messaging` 17 deja obsoletos `getToken` y `onTokenRefresh` y los reemplaza por `register()` y `onRegistered`, que entrega el Firebase Installation ID (FID) como destino de envío directo. La app usa la API nueva y envía el FID en el campo `token` del registro.

El último FID se guarda en preferencias. Se envía al terminar la validación del teléfono, en cada arranque con el teléfono ya validado y cada vez que `onRegistered` entrega uno. Si no hay teléfono, se guarda pero no se envía. Un fallo no bloquea nada: se reintenta en el siguiente arranque o registro. Reenviarlo en cada arranque es barato y repara un registro perdido en el servidor.

El registro por FID viene desactivado en los SDK nativos y se activa con `firebase_messaging_installation_id_enabled` en el `AndroidManifest.xml` y `FirebaseMessagingInstallationIdEnabled` en el `Info.plist`. Con eso los SDK dejan de generar tokens de FCM. En el contrato el campo se llama `fid`, y Amaia web envía con `message.fid`, soportado por la Firebase Admin SDK desde la versión 14 (`FidMessage`), que marca `token` como obsoleto.

- **Alternativa descartada:** `getToken` y `onTokenRefresh`. Siguen funcionando, pero están marcados como obsoletos en la app y en la Admin SDK, y dejarían el contrato con Amaia web atado a una API en retirada. El FID además es más estable que el token, que Firebase renueva periódicamente.

### 8. Permiso de notificaciones

`FirebaseMessaging.requestPermission` se solicita después de validar el teléfono y, para los usuarios existentes, en el primer arranque de la versión nueva. Rechazarlo no bloquea la app: el token se registra igual y la emergencia sigue disponible.

### 9. Estados pendientes

Cuando falla el envío de "leído" desde Flutter, el estado se guarda en una tabla `push_pending_status` de `sqflite` y se reenvía al abrir la app o la bandeja. La base sube de versión 3 a 4 con un `onUpgrade` que crea las tablas nuevas sin tocar las existentes.

### 10. Bandeja

- **Acceso:** el destino "Alertas" del `NavigationBar`, tercero entre Info y Ajustes, con una marca que muestra la cantidad de no leídos. Dentro, la pestaña "Notificaciones" va primero y es la que se abre; "Mis recordatorios" va segunda.
- **Datos:** `POST URL_NOTIFICATIONS` (`https://www.mistatas.cl/api/notifications.php`) con `{ "phone", "read", "limit": 30 }` es la fuente. Se hacen dos consultas en paralelo, una con `read: false` y otra con `read: true`, y se juntan. Se usa `POST` y no `GET` para que el teléfono no quede en la URL ni en los registros de acceso, como recomienda AMAIA. Las dos respuestas se guardan juntas en la tabla `push_notifications` y se muestran cuando no hay conexión, con un aviso de que puede no estar actualizada. AMAIA solo entrega los últimos 30 días, un reenvío aparece una sola vez, y un teléfono que no es de un beneficiario activo recibe la lista vacía.
- **Secciones:** una sola lista con el encabezado «No leídas (n)» arriba y «Leídas» abajo, en lugar de botones o pestañas para elegir. Así nada queda oculto detrás de un toque, no se suma una tercera navegación dentro de Alertas y los lectores de pantalla saltan de encabezado en encabezado. Al abrir una no leída, pasa a «Leídas» sin esperar a la siguiente carga.
  - *Alternativa descartada:* un selector «No leídas / Leídas». Obliga a saber que existe la otra vista y a tocarla para verla.
- **Tocar una notificación:** `getInitialMessage`, `onMessageOpenedApp` y la respuesta de `flutter_local_notifications` publican el `id` en un `ValueNotifier` del servicio. `HomeShell` lo escucha, cambia al destino "Notificaciones" y la bandeja marca el elemento como leído y lo resalta. Así se evita depender del `navigatorKey` a través de los `MaterialApp` anidados.
- **Accesibilidad:** cada elemento usa `MergeSemantics`, con una etiqueta que incluye el título, el texto, la fecha y el estado. Se reutilizan `AppColors`, `AppTextStyles` y el harness de `test/accessibility`.

### 11. Teléfono con `+56`

La app guarda el teléfono con 9 dígitos, porque así lo usan `URL_CHECK_PHONE` y el SMS de iOS. AMAIA pide `+56912345678`, el mismo formato que la señal de vida. `amaiaPhone` agrega el prefijo al leerlo para AMAIA: `SharedPushPreferences.phone()` lo usa para el registro, los estados, la bandeja y los recordatorios, y la Notification Service Extension aplica la misma regla en el `delivered`. No se cambia el valor guardado, para no afectar los otros servicios.

### 12. Contrato para Amaia web

`docs/contrato_notificaciones_push.md` documenta los tres endpoints, sus campos y respuestas, el mensaje FCM HTTP v1 de ejemplo para Android e iOS, el uso de `group` para reemplazar notificaciones, la idempotencia por `id` y el riesgo de identificar solo por teléfono.

### 12. Estrategia de pruebas

| Área | Comprobación |
|---|---|
| Registro, estados y reintentos | Tests unitarios del servicio con un `http.Client` falso y una mensajería falsa |
| Base local | Tests de la migración 3 → 4 y de la tabla de pendientes con `sqflite_common_ffi` |
| Bandeja | Widget tests de lista, vacío, sin conexión, marca de leído y accesibilidad a 100 % y 200 % |
| Navegación | Widget test de `HomeShell` que cambia a "Notificaciones" al publicar un `id` |
| Entrega real | Verificación manual en Android e iOS, con la app abierta, en segundo plano y cerrada, enviando con la consola o un script de FCM HTTP v1 |

## Risks / Trade-offs

- [Cambiar `willPresent` puede afectar las notificaciones locales del botón BLE] → Distinguir remotas y locales por el disparador, y probar la alerta del botón en el dispositivo.
- [Un cuarto destino en el `NavigationBar` puede no caber a 200 % en 360 dp, como pasó con "Configuración"] → La etiqueta "Notificaciones" se cubre con el test de overflow a 200 % de `HomeShell`.
- [Los endpoints de Amaia web no existen] → Desarrollar contra el contrato con clientes falsos, y dejar la integración real como verificación separada.
- [La configuración depende de las cuentas de Mistatas: proyecto de Firebase, llave APNs y perfiles de la app y la extensión] → Pedirlos al iniciar; sin ellos no se pueden probar las pushes reales.
- [Samsung y otros fabricantes restringen apps en segundo plano] → En Android, la notificación la muestra el sistema; si el handler no corre, solo se pierde el "entregado" de esa push.
- [Con la app forzada a detenerse en Android, FCM no entrega mensajes] → Es un límite de Android y queda documentado en el contrato.
- [La extensión tiene poco tiempo y memoria] → Hace un solo `POST` sin dependencias, y la notificación se muestra aunque falle.

## Migration Plan

- La base sube a la versión 4 al actualizar la app, sin perder datos.
- En el primer arranque de la versión nueva, los usuarios con teléfono validado piden el permiso y registran su token, sin volver a pasar por la validación.
- Para revertir, basta con publicar la versión anterior. Amaia web deja de recibir tokens nuevos, y los tokens ya registrados fallan con `UNREGISTERED` cuando la app se desinstala.

## Open Questions

- El registro del FID. El contrato vigente de AMAIA documenta `push-estado.php` y `notifications.php`, pero no un endpoint de registro: AMAIA parece tomar el FID del campo `fid` de la señal de vida. Hay que confirmar si `URL_PUSH_TOKEN` existe o si el registro se retira de la app.
- Si Amaia web elimina de la bandeja las notificaciones antiguas. La app muestra lo que reciba.
