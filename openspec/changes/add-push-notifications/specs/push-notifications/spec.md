# Spec Delta

## Purpose

Define cómo la app registra el dispositivo en Amaia web, recibe y muestra las notificaciones remotas que Amaia web envía, e informa los estados entregado y leído de cada una.

## ADDED Requirements

### Requirement: Device registration
La app SHALL registrar en Amaia web el token de notificaciones del dispositivo asociado al número de teléfono validado del beneficiario.

#### Scenario: Registro tras validar el teléfono
- **WHEN** el beneficiario termina la validación de su número de teléfono
- **THEN** la app envía a Amaia web el teléfono, el token de notificaciones y la plataforma

#### Scenario: Registro al abrir la app
- **WHEN** la app se abre con un teléfono ya validado
- **THEN** la app envía el token vigente a Amaia web

#### Scenario: Teléfono no validado
- **WHEN** la app obtiene un token y el beneficiario aún no valida su teléfono
- **THEN** la app no envía el token hasta que la validación termine

### Requirement: Phone format
La app SHALL enviar a Amaia web el teléfono del beneficiario en formato internacional, con el prefijo `+56`, en el registro, en los estados y en la consulta de la bandeja, aunque lo guarde localmente sin prefijo.

#### Scenario: Teléfono guardado sin prefijo
- **WHEN** la app tiene guardado el teléfono `987495746`
- **THEN** envía a Amaia web `+56987495746`

#### Scenario: Teléfono que ya trae prefijo
- **WHEN** la app tiene guardado `+56987495746` o `56987495746`
- **THEN** envía `+56987495746`

### Requirement: Token refresh
La app SHALL volver a registrar el token en Amaia web cada vez que el sistema lo renueve.

#### Scenario: Token renovado
- **WHEN** el sistema entrega un token distinto al registrado
- **THEN** la app envía el token nuevo a Amaia web con el mismo teléfono

### Requirement: Registration retry
La app SHALL reintentar el registro del token cuando falle por falta de conexión o por un error del servidor.

#### Scenario: Registro sin conexión
- **WHEN** el envío del token falla
- **THEN** la app lo vuelve a intentar en la siguiente apertura de la app o renovación del token

### Requirement: Notification permission
La app SHALL solicitar el permiso de notificaciones del sistema y seguir funcionando si el beneficiario lo rechaza.

#### Scenario: Permiso concedido
- **WHEN** el beneficiario concede el permiso de notificaciones
- **THEN** las notificaciones de Amaia web se muestran en el dispositivo

#### Scenario: Permiso rechazado
- **WHEN** el beneficiario rechaza el permiso de notificaciones
- **THEN** la app registra igualmente el token y el resto de sus funciones, incluida la emergencia, sigue disponible

### Requirement: System presentation
La app SHALL mostrar cada notificación de Amaia web como notificación del sistema, con su título y su texto, tanto con la app cerrada o en segundo plano como con la app abierta.

#### Scenario: App cerrada o en segundo plano
- **WHEN** llega una notificación y la app no está en primer plano
- **THEN** el sistema muestra la notificación con su título y su texto

#### Scenario: App abierta
- **WHEN** llega una notificación con la app en primer plano
- **THEN** la notificación se muestra igualmente como notificación del sistema

### Requirement: Dedicated Android channel
En Android, la app SHALL publicar las notificaciones de Amaia web en un canal propio llamado "Avisos y recordatorios", con importancia alta y separado de los canales del botón BLE.

#### Scenario: Ajustes del canal
- **WHEN** el usuario abre los ajustes de notificaciones de la app en Android
- **THEN** aparece el canal "Avisos y recordatorios" y puede ajustarse sin afectar los canales del botón BLE

### Requirement: Notification replacement
La app SHALL reemplazar una notificación visible por la nueva cuando ambas tengan el mismo identificador de agrupación enviado por Amaia web.

#### Scenario: Recordatorio reenviado
- **WHEN** Amaia web reenvía un recordatorio con el mismo identificador de agrupación
- **THEN** el dispositivo muestra una sola notificación de ese recordatorio, actualizada, y vuelve a avisar al usuario

### Requirement: Delivered status
La app SHALL informar a Amaia web el estado entregado de cada notificación cuando llega al dispositivo, incluso si la app está cerrada.

#### Scenario: Entrega con la app abierta
- **WHEN** llega una notificación con la app en primer plano
- **THEN** la app informa a Amaia web el identificador de la notificación como entregado

#### Scenario: Entrega con la app cerrada en Android
- **WHEN** llega una notificación con la app cerrada en Android, sin que el usuario la haya forzado a detenerse
- **THEN** la app informa a Amaia web el identificador de la notificación como entregado

#### Scenario: Entrega con la app cerrada en iOS
- **WHEN** llega una notificación con la app cerrada en iOS, incluso si el usuario la cerró deslizándola
- **THEN** la app informa a Amaia web el identificador de la notificación como entregado

#### Scenario: Fallo al informar
- **WHEN** el envío del estado entregado falla
- **THEN** la notificación se muestra igualmente al usuario

### Requirement: Read status
La app SHALL informar a Amaia web el estado leído de una notificación cuando el beneficiario la toca.

#### Scenario: Toque en la notificación
- **WHEN** el beneficiario toca una notificación
- **THEN** la app se abre en la bandeja e informa a Amaia web el identificador de esa notificación como leído

#### Scenario: Leído sin conexión
- **WHEN** el envío del estado leído falla por falta de conexión
- **THEN** la app guarda el estado pendiente y lo reenvía la próxima vez que la app o la bandeja se abran, sin que el beneficiario deba repetir la acción

### Requirement: Phone-only identification
La app SHALL identificar al beneficiario ante los servicios de notificaciones de Amaia web solo con su número de teléfono, igual que el resto de la API.

#### Scenario: Llamadas a Amaia web
- **WHEN** la app registra el token o informa un estado
- **THEN** la solicitud identifica al beneficiario por su teléfono, sin credenciales adicionales

### Requirement: Integration contract
El cambio SHALL entregar a Amaia web la documentación del contrato de notificaciones: registro del token, contenido de la notificación, identificador de agrupación, entregado y leído.

#### Scenario: Documentación entregada
- **WHEN** se entrega el cambio
- **THEN** existe en `docs/` un documento con cada endpoint, sus campos, sus respuestas y un ejemplo del contenido de la notificación para Android e iOS
