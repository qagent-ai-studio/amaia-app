# Proposal

## Why

El Requerimiento 3 del cliente pide que Amaia web pueda enviar notificaciones push a los beneficiarios, que la app tenga una bandeja de lectura y que se entregue la documentación para enviarlas. El Requerimiento 4 suma recordatorios que Amaia web repite cada 15 minutos hasta que se leen, y el ajuste del 27 de octubre de 2026 limita la trazabilidad a los estados entregado y leído. Hoy la app declara `firebase_core` y `firebase_messaging` en `pubspec.yaml`, pero no los usa, no tiene la configuración de Firebase en ninguna plataforma y no puede recibir notificaciones remotas.

## What Changes

- Configurar Firebase Cloud Messaging en Android e iOS, con el proyecto de Firebase y la llave APNs en las cuentas de Mistatas.
- Registrar el token de FCM del dispositivo en Amaia web asociado al número de teléfono, y volver a registrarlo cuando el token cambie.
- Mostrar cada notificación como notificación del sistema, también con la app abierta, en un canal de Android propio, "Avisos y recordatorios", separado de los canales del botón BLE.
- Reemplazar la notificación anterior cuando Amaia web reenvía el mismo recordatorio, en lugar de acumular copias.
- Informar a Amaia web el estado **entregado** de cada notificación: en Android desde el handler de FCM y en iOS desde una Notification Service Extension, que corre aunque la app esté cerrada.
- Informar el estado **leído** cuando el usuario toca la notificación, que abre la bandeja.
- Agregar una bandeja de notificaciones cuya fuente es Amaia web, con una copia local para consultarla sin conexión.
- Entregar a Amaia web la documentación del contrato: registro del token, contenido de la push, bandeja, entregado y leído.

### Fuera de alcance

- El envío de las notificaciones y la lógica de repetición de los recordatorios, que son de Amaia web.
- La autenticación de las llamadas. Se mantiene la identificación solo por número de teléfono, como en el resto de la API (ver Impacto).
- El envío de notificaciones desde la app hacia otros usuarios.
- Un ping de verificación de funcionamiento. La señal de vida se trata en `update-alive-signal`.
- Crashlytics, que va en un cambio aparte.

## Capabilities

### New Capabilities

- `push-notifications`: Registro del dispositivo, recepción y presentación de notificaciones remotas, y reporte de los estados entregado y leído a Amaia web.
- `notification-inbox`: Bandeja de notificaciones del beneficiario, sincronizada con Amaia web y disponible sin conexión.

### Modified Capabilities

Ninguna.

## Impact

- **Código:** `lib/main.dart` para inicializar Firebase, un servicio nuevo de notificaciones, la pantalla de bandeja y su acceso desde la navegación. Un target nuevo de iOS para la Notification Service Extension, con un App Group para que lea el teléfono y la URL de la API.
- **Configuración:** `google-services.json`, `GoogleService-Info.plist`, plugin de Google Services en Gradle, capability Push Notifications y `remote-notification` en `UIBackgroundModes`, y el provisioning profile de la extensión en la cuenta de Mistatas.
- **Dependencias:** se usan `firebase_core` y `firebase_messaging`, ya declarados, y se agrega `flutter_local_notifications` para mostrar las notificaciones con la app abierta.
- **API de Amaia web:** endpoints nuevos para registrar el token, listar la bandeja e informar entregado y leído. Los desarrolla el otro departamento a partir de la documentación de este cambio.
- **Seguridad:** al identificar solo por teléfono, quien conozca el número puede registrar su propio dispositivo, leer la bandeja y marcar recordatorios como leídos, lo que detendría su repetición. Es una decisión aceptada y queda documentada para el cliente.
- **Accesibilidad:** la bandeja es una pantalla nueva y debe cumplir los requisitos de `add-basic-accessibility`.
- **Relación con otros cambios:** `update-alive-signal` usa la Notification Service Extension de este cambio para enviar la señal de vida cuando llega una push en iOS.
