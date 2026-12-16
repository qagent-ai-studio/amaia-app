# Contrato de notificaciones push entre Amaia web y la app

Documento para el equipo de Amaia web. Describe los endpoints que la app llama y el formato de los mensajes que Amaia web debe enviar por Firebase Cloud Messaging (FCM). Corresponde al cambio OpenSpec `add-push-notifications`.

## 1. Resumen del flujo

```
 App                                  Amaia web                         FCM / APNs
  |-- POST token {phone, fid} ---------->| guarda FID por telefono           |
  |                                      |-- mensaje FCM HTTP v1 ----------->|
  |<------------------------------------------------- notificacion ---------|
  |-- POST status {id, delivered} ------>| (al llegar al dispositivo)        |
  |-- POST status {id, read} ----------->| (al tocar o abrir en la bandeja)  |
  |-- POST notifications {phone, read} ->| lista de la bandeja               |
```

- La app **nunca envía** notificaciones. Amaia web las envía con la Admin SDK o con la API FCM HTTP v1, usando la cuenta de servicio del proyecto de Firebase de Mistatas.
- La lógica de repetición de recordatorios cada 15 minutos vive en Amaia web: reenvía mientras no reciba `read` para ese `id`.

## 2. Configuración en la app

Las URLs se configuran en `.env`:

| Variable | Endpoint | URL en AMAIA |
|---|---|---|
| `URL_PUSH_TOKEN` | Registro del dispositivo | `https://www.mistatas.cl/api/token` |
| `URL_PUSH_STATUS` | Estados entregado y leído | `https://www.mistatas.cl/api/push-estado.php` |
| `URL_NOTIFICATIONS` | Bandeja | `https://www.mistatas.cl/api/notifications.php` |

Todas las solicitudes son `POST` con `Content-Type: application/json` y codificación UTF-8. Se usa el dominio con `www`: sin él, el servidor responde con una redirección 301 y el `POST` se pierde. La app considera exitosa cualquier respuesta `2xx` y no lee el cuerpo de las respuestas de registro y estados.

## 3. Identificación

La app identifica al beneficiario **solo con su número de teléfono**, igual que `URL_CHECK_PHONE` y `URL_CHECK_ALIVE`. No envía credenciales.

El teléfono viaja siempre en formato internacional, `+56912345678`, igual que en la señal de vida y en la API de recordatorios. La app lo guarda con 9 dígitos y agrega el `+56` al enviarlo a AMAIA.

**Riesgo aceptado:** quien conozca el teléfono de un beneficiario puede registrar su propio dispositivo, leer su bandeja y marcar recordatorios como leídos, lo que detendría su repetición. Se recomienda que Amaia web registre en la trazabilidad cada cambio de `fid` de un teléfono, para que un caso así quede visible.

## 4. Registro del dispositivo

`POST URL_PUSH_TOKEN`

```json
{
  "phone": "+56912345678",
  "fid": "dGhpcyBpcyBhIEZJRA",
  "platform": "android"
}
```

| Campo | Tipo | Descripción |
|---|---|---|
| `phone` | string | Teléfono validado del beneficiario, en el mismo formato que `URL_CHECK_PHONE` |
| `fid` | string | Firebase Installation ID (FID) del dispositivo. Es el destino de envío de FCM: el campo `fid` del mensaje |
| `platform` | string | `android` o `ios`. Opcional para AMAIA; la app siempre lo envía |

Respuestas de AMAIA:

| HTTP | Cuerpo o error | Significado |
|---|---|---|
| 200 | `{ "status": "ok" }` | Solicitud aceptada. Si el teléfono no es de un beneficiario activo, responde igual, pero **no guarda nada** |
| 400 | `invalid_phone` o `invalid_fid` | Datos inválidos |
| 405 | `method_not_allowed` | No se usó `POST` |
| 500 | `internal_error` | Error de AMAIA; se puede reintentar |

Comportamiento esperado:

- La app lo envía al validar el teléfono, en cada arranque y cada vez que Firebase entrega un identificador nuevo. **Puede llegar repetido**: Amaia web debe tratarlo como una actualización (upsert) por teléfono.
- Si un envío falla (sin conexión, respuesta fuera de `2xx` o sin respuesta en 15 segundos), la app lo reintenta **una sola vez**, 30 segundos después del fallo. Si el primer envío llegó al servidor pero la respuesta no volvió a la app, Amaia web recibe el mismo registro dos veces. Si el reintento también falla, el siguiente envío ocurre en el próximo arranque de la app o cuando Firebase entregue un identificador nuevo.
- Un teléfono tiene un solo dispositivo activo: el último `fid` recibido reemplaza al anterior.
- La app ya no genera tokens de registro de FCM: tiene activado el registro por FID (`firebase_messaging_installation_id_enabled` en Android y `FirebaseMessagingInstallationIdEnabled` en iOS). Amaia web no debe enviar con `message.token`.
- Si FCM responde que el `fid` no está registrado (`UNREGISTERED`), la app fue desinstalada o el dispositivo perdió el registro. Amaia web puede usarlo como alarma técnica.

## 5. Estados entregado y leído

`POST URL_PUSH_STATUS`

```json
{
  "phone": "+56912345678",
  "id": "rec-2026-11-16-001",
  "status": "delivered"
}
```

| Campo | Tipo | Descripción |
|---|---|---|
| `phone` | string | Teléfono del beneficiario |
| `id` | string | Identificador del aviso, el mismo `data.id` enviado en el mensaje FCM |
| `status` | string | `delivered` o `read` |

Comportamiento esperado:

- **Idempotente por `id` y `status`:** el mismo estado puede llegar más de una vez (reintentos, reenvíos de un recordatorio). No debe generar eventos duplicados en la trazabilidad.
- `read` puede llegar sin un `delivered` previo, por ejemplo si el dispositivo estaba sin conexión al recibirlo, y también con retraso: la app guarda los `read` que fallan y los reenvía al abrir la app o la bandeja.
- Quién envía `delivered`:
  - **Android:** la app, al recibir el mensaje con la app abierta, en segundo plano o cerrada. Si el usuario forzó la detención de la app desde los ajustes, Android no entrega el mensaje y no llega `delivered`.
  - **iOS:** la Notification Service Extension, antes de mostrar la notificación, en cualquier estado de la app. Requiere `mutable-content: 1` en el mensaje.

## 6. Bandeja

`POST URL_NOTIFICATIONS`

```json
{ "phone": "+56912345678", "read": false, "limit": 30 }
```

| Campo | Tipo | Descripción |
|---|---|---|
| `phone` | string | Teléfono del beneficiario. Es el único obligatorio |
| `read` | boolean | `false` trae solo las no leídas y `true` solo las leídas. Sin este campo llegan todas |
| `limit` | number | De 1 a 100. Trae las más recientes, después de aplicar `read` |

La app hace dos consultas, una con `"read": false` y otra con `"read": true`, cada una con `"limit": 30`, y muestra la bandeja en dos secciones: «No leídas» arriba y «Leídas» abajo. Usa `POST` y no `GET`, para que el teléfono no quede en la URL ni en los registros de acceso.

Respuesta `200`:

```json
{
  "notifications": [
    {
      "id": "rec-2026-11-16-001",
      "title": "Recordatorio",
      "body": "Recuerde su control médico del jueves a las 10:00.",
      "sent_at": "2026-11-16T13:00:00Z",
      "read": false,
      "type": "reminder"
    }
  ]
}
```

| Campo | Tipo | Descripción |
|---|---|---|
| `id` | string | Identificador del aviso |
| `title` | string | Título |
| `body` | string | Texto completo |
| `sent_at` | string | Fecha y hora de envío en ISO 8601 con zona horaria |
| `read` | boolean | `true` si Amaia web ya recibió `read` para ese `id` |
| `type` | string | Opcional. `reminder` para recordatorios (la app muestra un ícono de calendario) o `info` para el resto (ícono de información). Si se omite o trae otro valor, la app lo trata como `info` |

- La app ordena por `sent_at` descendente, así que el orden de la respuesta no importa.
- AMAIA entrega los avisos de los últimos 30 días, con un máximo de 100. Un recordatorio reenviado aparece una sola vez.
- Un teléfono que no es de un beneficiario activo recibe `200` con la lista vacía.
- Errores: `400` `invalid_phone`, `invalid_read` o `invalid_limit`; `405` `method_not_allowed`; `413` `body_too_large`; `500` `internal_error`.
- La app guarda la última respuesta y la muestra sin conexión. Si Amaia web elimina avisos antiguos, desaparecen de la bandeja en la siguiente carga.

## 7. Mensaje FCM

Cada aviso se envía con un bloque `notification` (lo muestra el sistema aunque la app esté cerrada) y un bloque `data` con `type`, `id` y `group`.

| Campo | Uso |
|---|---|
| `data.type` | Siempre presente. `reminder` (aviso de un recordatorio), `info` (informativo) o `reminders_change` (silencioso, ver más abajo). Si falta o trae otro valor, la app lo trata como `info` |
| `data.reminder_id` | Solo en `reminder`: el `id` del recordatorio en la API de recordatorios |
| `data.id` | Identificador único del aviso. Es el `id` de los estados y de la bandeja |
| `data.group` | Identificador de agrupación. Los reenvíos de un mismo recordatorio usan el mismo `group`, y la notificación nueva **reemplaza** a la anterior en lugar de acumularse. Si se omite, la app usa `id` |
| `android.notification.channel_id` | Siempre `avisos_recordatorios` |
| `android.notification.tag` | El mismo valor de `data.group` |
| `apns.headers.apns-collapse-id` | El mismo valor de `data.group` (máximo 64 bytes) |
| `apns.payload.aps.mutable-content` | Siempre `1`, para que corra la extensión que informa `delivered` |

Los reenvíos de un recordatorio deben usar un `data.id` nuevo en cada envío si se quiere trazar cada uno, o el mismo `id` si se considera un solo aviso. En ambos casos `group` se mantiene.

### Ejemplo FCM HTTP v1

`POST https://fcm.googleapis.com/v1/projects/<proyecto>/messages:send`

```json
{
  "message": {
    "fid": "dGhpcyBpcyBhIEZJRA",
    "notification": {
      "title": "Recordatorio",
      "body": "Recuerde su control médico del jueves a las 10:00."
    },
    "data": {
      "type": "reminder",
      "id": "r-310",
      "group": "r-310",
      "reminder_id": "188"
    },
    "android": {
      "priority": "HIGH",
      "notification": {
        "channel_id": "avisos_recordatorios",
        "tag": "r-310"
      }
    },
    "apns": {
      "headers": {
        "apns-collapse-id": "r-310",
        "apns-priority": "10"
      },
      "payload": {
        "aps": {
          "sound": "default",
          "mutable-content": 1
        }
      }
    }
  }
}
```

`message.fid` es el `fid` recibido en el registro del dispositivo para ese teléfono. La Firebase Admin SDK lo soporta desde la versión 14 (`FidMessage`), donde `token` queda obsoleto; en Node se envía con `admin.messaging().send({ fid, ... })`.

### Push silencioso `reminders_change`

Avisa que cambiaron los recordatorios de la persona, por ejemplo porque un administrador creó uno en la ficha. No lleva `notification` ni `id`: la app no muestra nada, no lo agrega a la bandeja, no informa estados y pide la lista de recordatorios. En iOS requiere `content-available: 1`, `apns-push-type: background` y prioridad 5; iOS puede no entregarlo si la persona cerró la app deslizándola, por eso la app también sincroniza al volver a primer plano.

```json
{
  "message": {
    "fid": "dGhpcyBpcyBhIEZJRA",
    "data": { "type": "reminders_change" },
    "android": { "priority": "normal" },
    "apns": {
      "headers": { "apns-push-type": "background", "apns-priority": "5" },
      "payload": { "aps": { "content-available": 1 } }
    }
  }
}
```

### Videollamada agendada en cal.com

Cuando una reserva de videollamada se crea, se reprograma o se cancela en cal.com, se recomienda que Amaia web envíe una push visible con `data.type: info` («agendada», «cambió» o «cancelada», con la fecha y la hora) y después el push silencioso `reminders_change`, con el que la app actualiza los recordatorios y también las videollamadas. El detalle está en [`contrato_agendamiento_llamada.md`](contrato_agendamiento_llamada.md), sección 7.

### Contenido sensible

El título y el texto pasan por los servidores de Google y Apple. Se recomienda que no incluyan datos de salud y que el detalle quede en la bandeja, por ejemplo "Tienes un recordatorio nuevo".

## 8. Límites conocidos

- **Android con la app forzada a detenerse:** no recibe mensajes hasta que el usuario vuelve a abrir la app.
- **iOS sin permiso de notificaciones:** el mensaje llega pero no se muestra; la extensión no corre y no llega `delivered`.
- **Sin conexión:** los `read` se reenvían al abrir la app o la bandeja; los `delivered` que fallan no se reintentan.
