# Contrato del agendamiento de videollamada entre cal.com, la app y Amaia web

Documento para el equipo de Amaia web. Describe cómo la app abre cal.com para agendar, cómo lista las videollamadas agendadas y cómo cancela una. Corresponde al cambio OpenSpec `add-call-booking`.

La videollamada no la hace la app: en la fecha agendada, la central llama al beneficiario por WhatsApp.

## 1. Flujo

```
 App                          cal.com                     Amaia web
  |                              |                            |
  |-- abre la página con ------->|                            |
  |   name, attendeePhoneNumber  |  el beneficiario elige     |
  |   y metadata[phone]          |  día y hora                |
  |                              |-- webhook BOOKING_* ------>|  guarda la reserva
  |                                                           |
  |-- POST URL_VIDEO_CALLS {phone} -------------------------->|
  |<----------------------------------- [ reservas vigentes ]-|
  |                                                           |
  |-- POST URL_DELETE_VIDEO_CALLS {uuid} -------------------->|  cancela en cal.com
  |<---------------------------------- { status: success } --|
  |-- POST URL_VIDEO_CALLS {phone} -------------------------->|
```

- Las videollamadas **no son recordatorios**: no pasan por `URL_REMINDERS` ni usan la categoría `call_booking`. Tienen su propia lista.
- La app no detecta si la reserva se hizo. Pide la lista al abrir «Mis recordatorios», al volver a primer plano (por ejemplo, al cerrar cal.com), al deslizar hacia abajo y al recibir el push `reminders_change`.
- El formulario de cal.com pide solo nombre y teléfono, sin email. Por eso el beneficiario no recibe los enlaces de cal.com para reprogramar o cancelar: cancela desde la app y, si quiere otra hora, agenda de nuevo. La central sí puede reprogramar y cancelar desde el panel de cal.com.
- Cómo Amaia web recibe y guarda las reservas de cal.com (webhook, firma, reprogramaciones) es interno de Amaia web y no forma parte de este contrato.

## 2. Configuración en la app

| Variable | Uso |
|---|---|
| `URL_BOOKING_CALENDAR` | Página de reservas de cal.com: `https://cal.com/mistatas-comunicaciones-zxp42q/reserva-video-llamada` |
| `URL_VIDEO_CALLS` | Lista: `https://www.mistatas.cl/api/videollamadas.php` |
| `URL_DELETE_VIDEO_CALLS` | Cancelar: `https://www.mistatas.cl/api/videollamadas-eliminar.php` |

Las dos URL de Amaia web se llaman con `POST`, `Content-Type: application/json` y UTF-8, con el dominio con `www`.

## 3. URL que abre la app

La app agrega a `URL_BOOKING_CALENDAR`:

| Parámetro | Ejemplo | Uso |
|---|---|---|
| `name` | `Mar%C3%ADa+Jos%C3%A9` | Precarga el nombre. Se omite si la app no lo tiene |
| `attendeePhoneNumber` | `%2B56912345678` | Precarga el campo de teléfono del formulario |
| `metadata[phone]` | `%2B56912345678` | Dato oculto que llega en el webhook. Es el teléfono con el que Amaia web identifica al beneficiario |

El teléfono va en formato internacional `+56912345678`, igual que en la señal de vida y en la API de recordatorios. La página se abre en el navegador integrado del sistema y, si no está disponible, en el navegador externo.

## 4. Lista de videollamadas

`POST URL_VIDEO_CALLS`

```json
{ "phone": "+56912345678" }
```

Respuesta `200`, una lista:

```json
[
  {
    "uuid": "cQrpmwaKYaczS29CtfhZRh",
    "title": "Reserva de Videollamada",
    "date": "2026-12-02T15:00:00.000Z",
    "comment": "prueba de comentario"
  }
]
```

| Campo | Contenido |
|---|---|
| `uuid` | El `uid` de la reserva en cal.com |
| `title` | Título. Si viene vacío, la app muestra «Videollamada» |
| `date` | Inicio en UTC. La app lo muestra en la hora del teléfono, por ejemplo «Miércoles 2 de diciembre · 12:00» |
| `comment` | Notas del beneficiario, o `""` si no escribió |

- Solo vienen las reservas vigentes: agendadas y que no han terminado. La más próxima primero, máximo 100. La app igual las ordena por `date`.
- Un teléfono que no existe recibe `[]`.
- Errores: `400` `invalid_phone`, `405` `method_not_allowed`, `413` `body_too_large`, `500` `internal_error`.
- La app descarta una reserva sin `uuid` o con una `date` que no se puede leer.
- Si la lista no se puede cargar (sin conexión o error), la app sigue mostrando la última que obtuvo mientras esté abierta. No la guarda en el teléfono.

## 5. Cancelar una videollamada

`POST URL_DELETE_VIDEO_CALLS`

```json
{ "uuid": "cQrpmwaKYaczS29CtfhZRh" }
```

Respuesta: `{ "status": "success" }` o `{ "status": "error", "error": "..." }`. Repetir la llamada responde `success`.

| Respuesta | Qué hace la app |
|---|---|
| `200` `success` | Quita la cita, avisa «Videollamada cancelada.» y pide la lista de nuevo |
| `404` `not_found` | Quita la cita, avisa «Esta videollamada ya no existe. La lista se actualizó.» y pide la lista |
| `409` `invalid_state` (fue reprogramada o ya se realizó) | Deja la cita, avisa «Esta videollamada ya no se puede cancelar. La lista se actualizó.» y pide la lista |
| `400` `invalid_uuid`, `500` `internal_error` u otra | Deja la cita y avisa «No se pudo cancelar la videollamada. Intenta de nuevo.» |
| Sin conexión | Deja la cita y avisa «Sin conexión. No se pudo cancelar la videollamada.». No reintenta sola |

Antes de cancelar, la app pide confirmación: «¿Cancelar la videollamada?», «La central no te llamará el miércoles 2 de diciembre a las 12:00.», con los botones «Volver» y «Cancelar llamada».

## 6. Identificación

Por ahora la lista se identifica solo con el teléfono, como los otros servicios, y cancelar solo con el `uuid`. Quien conozca un `uuid` puede cancelar esa reserva; el riesgo es bajo porque el `uid` de cal.com es largo y aleatorio y la app no lo muestra. Queda pendiente pasar a un token firmado, junto con los demás servicios.

## 7. Avisos a la app

Se recomienda que, al crear, reprogramar o cancelar una reserva, Amaia web envíe:

1. Una push visible con `data.type: info`, por ejemplo «Tu videollamada quedó agendada para el miércoles 2 de diciembre a las 12:00.».
2. El push silencioso `reminders_change`. Al recibirlo, la app actualiza los recordatorios **y** las videollamadas.

Los dos tipos de push están descritos en `docs/contrato_notificaciones_push.md`.

## 8. Por verificar

- **Identificador del teléfono.** Si la pregunta de teléfono del formulario de cal.com no usa el identificador `attendeePhoneNumber`, el campo aparece vacío y hay que cambiar el parámetro que agrega la app.
- **Idioma.** Que la página de reservas y la de confirmación salgan en español en un teléfono configurado en español.
