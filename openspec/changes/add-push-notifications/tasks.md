# Tasks

## 1. Configuración de Firebase y plataformas

- [ ] 1.1 Obtener de la cuenta de Mistatas el proyecto de Firebase, la llave APNs cargada en Firebase y el acceso para crear el App Group y el identificador de la extensión, y verificar que la app de Android (`cl.mistatas.amaia`) y la de iOS (`cl.mistatas.amaia.want`) aparecen registradas en el proyecto
- [x] 1.2 Ejecutar `flutterfire configure` para generar `firebase_options.dart`, `google-services.json` y `GoogleService-Info.plist`, agregar el plugin de Google Services en Gradle, y verificar que `flutter build apk --debug` y `flutter build ios --no-codesign` compilan
- [ ] 1.3 Agregar en iOS la capability Push Notifications, `remote-notification` en `UIBackgroundModes` y el App Group `group.cl.mistatas.amaia`, y verificar en Xcode que el archivo `.entitlements` contiene `aps-environment` y el App Group
- [x] 1.4 Agregar `flutter_local_notifications` y, como dependencia de desarrollo, `sqflite_common_ffi`, y verificar que `flutter pub get` y `flutter analyze` no agregan problemas

## 2. Servicio de notificaciones y registro del token

- [x] 2.1 Crear el cliente HTTP de notificaciones con las URLs `URL_PUSH_TOKEN`, `URL_PUSH_STATUS` y `URL_NOTIFICATIONS` desde `.env` y un `http.Client` inyectable, y verificar con tests unitarios el cuerpo y la URL de cada solicitud y el manejo de errores
- [ ] 2.2 Crear la interfaz de mensajería que envuelve `FirebaseMessaging` y el servicio de notificaciones que la usa, inicializar Firebase en `main()` y en el handler de segundo plano, y verificar que la app arranca en Android e iOS sin errores en el log
- [x] 2.3 Registrar el token al terminar la validación del teléfono, en cada arranque con teléfono validado y en cada renovación, sin enviar nada si no hay teléfono, y verificar con tests unitarios los tres casos, el caso sin teléfono y el reintento tras un fallo
- [x] 2.4 Solicitar el permiso de notificaciones después de validar el teléfono y en el primer arranque de la versión nueva para los usuarios existentes, y verificar con un test que rechazarlo no impide registrar el token

## 3. Presentación y estados

- [x] 3.1 Crear el canal de Android "Avisos y recordatorios" (`avisos_recordatorios`, importancia alta) al iniciar la app, y verificar en los ajustes de Android que aparece separado de los canales del botón BLE
- [x] 3.2 Publicar en Android las notificaciones recibidas en primer plano con `flutter_local_notifications`, con un identificador derivado de `group`, y verificar con un test unitario que dos mensajes del mismo `group` usan el mismo identificador
- [ ] 3.3 Hacer que `willPresent` de `AppDelegate` llame a `super` para las notificaciones remotas y mantenga `[.alert, .sound]` para las locales, configurar la presentación en primer plano de iOS, y verificar en un iPhone que se muestran tanto una push con la app abierta como la alerta local del botón BLE
- [x] 3.4 Informar "entregado" en Android desde `onMessage` y desde el handler de segundo plano, y no hacerlo desde Flutter en iOS, y verificar con tests unitarios ambas plataformas y que un fallo de red no impide mostrar la notificación
- [x] 3.5 Informar "leído" al tocar una notificación (`getInitialMessage`, `onMessageOpenedApp` y la respuesta de `flutter_local_notifications`) y publicar su `id` en el `ValueNotifier` del servicio, y verificar con tests unitarios los tres orígenes
- [x] 3.6 Subir la base a la versión 4 con las tablas `push_pending_status` y `push_notifications`, guardar los "leído" que fallen y reenviarlos al abrir la app o la bandeja, y verificar con tests de `sqflite_common_ffi` la migración desde la versión 3 sin pérdida de datos y el reenvío de pendientes

## 4. Notification Service Extension

- [ ] 4.1 Crear el target `NotificationService` (`cl.mistatas.amaia.want.NotificationService`) con el App Group, y verificar que la app con la extensión compila y se instala en un iPhone
- [ ] 4.2 Copiar `flutter.phone` y `flutter.URL_PUSH_STATUS` a la suite del App Group en cada arranque desde `AppDelegate` y mediante el canal `com.mistatas.amaia.shared` al terminar la validación del teléfono, y verificar en el dispositivo que la extensión lee ambos valores
- [ ] 4.3 Implementar en la extensión el `POST` de "entregado" y la entrega del contenido sin cambios, incluso si el `POST` falla o no termina a tiempo, y verificar en un iPhone, con la app cerrada deslizándola, que la notificación se muestra y que el servidor de prueba recibe "entregado"

## 5. Bandeja

- [x] 5.1 Crear la pantalla de bandeja con la lista desde `URL_NOTIFICATIONS`, la copia local, los estados vacío, sin conexión y sin copia, y la actualización manual, y verificar con widget tests cada estado
- [x] 5.2 Marcar como leída una notificación abierta desde la bandeja y actualizar la lista cuando llega una push con la bandeja abierta, y verificar ambos casos con widget tests
- [x] 5.3 Agregar el destino "Notificaciones" con la marca de no leídos al `NavigationBar` y el cambio a ese destino cuando el servicio publica un `id`, y verificar con widget tests de `HomeShell` el orden de lectura, la navegación al tocar una notificación y la ausencia de overflow a 200 %
- [x] 5.4 Aplicar la accesibilidad a la bandeja (un solo nodo por notificación con título, texto, fecha y estado; colores y estilos del tema) y verificar con el harness de `test/accessibility` etiquetas, contraste y overflow a 100 % y 200 %

## 6. Contrato y verificación integral

- [x] 6.1 Escribir `docs/contrato_notificaciones_push.md` con los endpoints, sus campos y respuestas, el mensaje FCM HTTP v1 de ejemplo para Android e iOS, el uso de `group`, la idempotencia por `id`, los límites de Android forzado a detenerse y el riesgo de identificar solo por teléfono, y verificar que cada campo coincide con lo que envían el cliente HTTP y la extensión
- [x] 6.2 Ejecutar `flutter test` y `flutter analyze`, y confirmar que todos los tests pasan y que no hay problemas nuevos
- [ ] 6.3 Verificar en un Android y un iPhone reales, enviando con FCM HTTP v1 a un servidor de prueba, la recepción con la app abierta, en segundo plano y cerrada, el reemplazo por `group`, "entregado", "leído" al tocar y la apertura de la bandeja, y registrar el resultado en `docs/`
- [ ] 6.4 Verificar en el dispositivo que la emergencia por SOS y las alertas del botón BLE siguen funcionando con Firebase integrado

## 7. Contrato vigente de AMAIA

- [x] 7.1 Enviar el teléfono con `+56` en el registro, los estados, la bandeja y los recordatorios, y en el `delivered` de la extensión, y verificar con tests que `987495746` se envía como `+56987495746`
- [x] 7.2 Consultar la bandeja con `POST` a `notifications.php` con `read` y `limit: 30`, una vez para las no leídas y otra para las leídas, y verificar con tests el cuerpo de cada consulta y la unión de los resultados
- [x] 7.3 Mostrar la bandeja en dos secciones, «No leídas (n)» y «Leídas», con los encabezados anunciados como títulos, y verificar con widget tests el orden, el estado sin no leídas, la ausencia de «Leídas» y el paso de una no leída a «Leídas» al abrirla
- [x] 7.4 Ordenar la navegación como Ayuda, Info, Alertas y Ajustes, con "Notificaciones" como primera pestaña de Alertas, y verificar con widget tests el orden y la pestaña inicial
- [x] 7.5 Actualizar `docs/contrato_notificaciones_push.md` con las URLs de AMAIA, el `POST` de la bandeja y el formato del teléfono, y verificar que coincide con el contrato vigente
- [ ] 7.6 Confirmar con AMAIA cómo se registra el FID y ajustar `URL_PUSH_TOKEN` o retirar el registro según la respuesta

## Workflow follow-up

- Entregar `docs/contrato_notificaciones_push.md` al departamento de Amaia web y acordar las rutas finales de los endpoints.
- Probar la integración contra los endpoints reales de Amaia web cuando existan.
- Archivar el cambio cuando la integración real esté verificada.
