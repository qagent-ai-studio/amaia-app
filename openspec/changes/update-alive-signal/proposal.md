# Proposal

## Why

El Requerimiento 6 del cliente pide alarmas técnicas cuando la app deja de funcionar en el dispositivo, y el ajuste del 27 de octubre de 2026 las limita a cambiar la frecuencia de la señal de vida, sin ping. Hoy la señal solo se envía lunes, miércoles y viernes desde una tarea periódica, informa únicamente la batería del botón tomada de una fuente que puede estar desactualizada, y en iOS depende de `BGTaskScheduler`, que no corre si el usuario cerró la app. Una app viva pero sin permiso de SMS o con el botón desconectado no sirve en una emergencia, y hoy la central no lo sabe.

## What Changes

- Enviar la señal de vida a diario, con una frecuencia de 8 o 12 horas por confirmar con el cliente, en lugar de solo lunes, miércoles y viernes.
- Ampliar el contenido de la señal con el estado de los permisos de SMS, llamada, ubicación, notificaciones y Bluetooth, el estado del botón BLE (vinculado, conectado, última conexión y batería), la plataforma, la versión de la app y el disparador que la originó.
- Informar cada dato con la hora en que se registró, porque la señal en segundo plano informa el último estado conocido y no un estado en vivo.
- Enviar la señal desde varios disparadores: la tarea periódica, la apertura de la app, los eventos BLE de los servicios nativos de Android e iOS y la llegada de una push, con un límite de frecuencia.
- Guardar el estado del botón BLE desde los servicios nativos en un lugar que la tarea en segundo plano pueda leer, y usar una sola fuente para la batería.
- Mantener el campo `battery_device` mientras Amaia web lo use, y conservar la desactivación remota: una respuesta con `status: '0'` sigue llevando a `ClosePage`.
- Entregar a Amaia web la documentación del contrato de la señal.

### Fuera de alcance

- Decidir qué estado es una alarma. Los umbrales y las alarmas los define y evalúa Amaia web.
- Un ping desde el servidor para verificar que la app responde.
- Garantizar la señal en iOS cuando el beneficiario no tiene botón BLE y cerró la app deslizándola. Es un límite de iOS: en ese caso la señal solo llega cuando el usuario abre la app o recibe una push.
- La autenticación de la señal, que sigue identificándose por número de teléfono.

## Capabilities

### New Capabilities

- `alive-signal`: Señal periódica de funcionamiento que la app envía a Amaia web con su estado operativo, sus disparadores y la respuesta de desactivación remota.

### Modified Capabilities

Ninguna.

## Impact

- **Código:** `lib/workmanagers/callback_dispatcher.dart` y el registro de la tarea en `lib/main.dart`; un servicio compartido que arma y envía la señal con el límite de frecuencia; `MkButtonBackgroundService.kt` en Android y `MkButtoniOSService.swift` en iOS para guardar el estado del botón y enviar la señal en sus eventos.
- **API de Amaia web:** el endpoint `URL_CHECK_ALIVE` recibe campos nuevos y mantiene los actuales y la respuesta `status`. Amaia web implementa los umbrales y las alarmas a partir de la documentación de este cambio.
- **Dependencias:** no se agregan. Los permisos se leen con `permission_handler`, ya incluido.
- **Relación con otros cambios:** el disparador por push en iOS usa la Notification Service Extension de `add-push-notifications`. El resto no depende de ese cambio y puede entregarse antes.
- **Cotización:** confirmar con el cliente la frecuencia de 8 o 12 horas.
