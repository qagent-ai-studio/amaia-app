# Proposal

## Why

El Requerimiento 6 del cliente pide alarmas técnicas cuando la app deja de funcionar en el dispositivo, y el ajuste del 27 de octubre de 2026 las limita a cambiar la frecuencia de la señal de vida, sin ping. Hoy la señal solo se envía lunes, miércoles y viernes desde una tarea periódica, informa únicamente la batería del botón tomada de una fuente que puede estar desactualizada, y en iOS depende de `BGTaskScheduler`, que no corre si el usuario cerró la app. Una app viva pero sin permiso de SMS o con el botón desconectado no sirve en una emergencia, y hoy la central no lo sabe.

## What Changes

- Enviar la señal de vida a diario, con una frecuencia de 8 o 12 horas por confirmar con el cliente, en lugar de solo lunes, miércoles y viernes.
- Ampliar el contenido de la señal según el contrato acordado (`schema_version: 1`): el FID de push, los datos de la app (plataforma, versión del sistema, versión y compilación), los permisos de SMS, llamada, ubicación, ubicación en segundo plano, notificaciones y Bluetooth, el estado del botón BLE (vinculado, MAC, Bluetooth encendido, conectado, última conexión, batería y último clic) y el tipo de envío (`trigger`).
- Informar cada dato con la hora en que se registró, porque la señal en segundo plano informa el último estado conocido y no un estado en vivo.
- Enviar la señal en cuatro casos: `periodic`, desde la tarea periódica según el intervalo; `immediate`, al instalar la app (al validar el teléfono) y cada vez que se abre; `ble_disconnected`, cuando el botón lleva 2 minutos desconectado; y `ble_connected`, cuando se reconecta después de esa desconexión.
- Guardar el estado del botón BLE desde los servicios nativos en un lugar que la tarea en segundo plano pueda leer, y usar una sola fuente para la batería.
- Mantener el campo `battery_device` mientras Amaia web lo use, y conservar la desactivación remota: una respuesta con `status: '0'` sigue llevando a `ClosePage`.
- Entregar a Amaia web la documentación del contrato de la señal.

### Fuera de alcance

- Decidir qué estado es una alarma. Los umbrales y las alarmas los define y evalúa Amaia web.
- Un ping desde el servidor para verificar que la app responde.
- Garantizar la señal en iOS cuando el beneficiario no tiene botón BLE y cerró la app deslizándola. Es un límite de iOS: en ese caso la señal solo llega cuando el usuario abre la app.
- La autenticación de la señal, que sigue identificándose por número de teléfono.

## Capabilities

### New Capabilities

- `alive-signal`: Señal periódica de funcionamiento que la app envía a Amaia web con su estado operativo, sus disparadores y la respuesta de desactivación remota.

### Modified Capabilities

Ninguna.

## Impact

- **Código:** `lib/workmanagers/callback_dispatcher.dart`, `lib/main.dart` y la validación del teléfono; un servicio en Dart que arma y envía la señal; `MkButtonBackgroundService.kt` en Android y `MkButtoniOSService.swift` en iOS, para guardar el estado del botón y enviar los avisos de desconexión y reconexión.
- **API de Amaia web:** el endpoint `URL_CHECK_ALIVE` recibe campos nuevos y mantiene los actuales y la respuesta `status`. Amaia web implementa los umbrales y las alarmas a partir de la documentación de este cambio.
- **Dependencias:** no se agregan paquetes nuevos. Los permisos se leen con `permission_handler`, ya incluido, y `package_info_plus` y `device_info_plus`, que hoy son transitivas, pasan a ser directas para leer la versión de la app y del sistema.
- **Relación con otros cambios:** usa el FID que registra `add-push-notifications`. Si ese cambio no está publicado, `fid` va en `null`.
- **Cotización:** confirmar con el cliente la frecuencia de 8 o 12 horas.
