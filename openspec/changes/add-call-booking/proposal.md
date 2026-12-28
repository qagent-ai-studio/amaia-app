# Proposal

## Why

El cliente pidió que el beneficiario pueda agendar una videollamada con la central (Requerimiento 1). En la fecha elegida, la central llama por WhatsApp. El agendamiento se hace en cal.com, configurado con un formulario de solo nombre y teléfono. La app debe abrirlo con los datos del beneficiario, mostrar las videollamadas agendadas y permitir cancelarlas.

## What Changes

1. **Agendar desde la app.**
   - «Mis recordatorios» agrega un botón «Agendar videollamada». Abre la página de reservas de cal.com en el navegador dentro de la app (Custom Tabs en Android, SFSafariViewController en iOS), no en un WebView.
   - La URL se arma con `URL_BOOKING_CALENDAR` de `.env`. Lleva precargados el nombre, el teléfono en formato `+56` y `metadata[phone]`, que el beneficiario no ve ni edita.
   - La app no detecta si la reserva se hizo: la ve al pedir la lista.
2. **Lista de videollamadas.**
   - Sección «Videollamadas» arriba de los recordatorios, con las reservas vigentes de `URL_VIDEO_CALLS` (`POST {phone}`), en la hora del teléfono.
   - Se actualiza al abrir la pestaña, al volver a primer plano, al deslizar hacia abajo y con el push `reminders_change`.
3. **Cancelar.**
   - Cada tarjeta tiene solo «Cancelar llamada», con confirmación propia. Llama a `URL_DELETE_VIDEO_CALLS` (`POST {uuid}`) y vuelve a pedir la lista.
4. **Contrato** (`docs/contrato_agendamiento_llamada.md`): URL de cal.com, los dos endpoints, sus respuestas y qué hace la app con cada una.

### Fuera de alcance

- La videollamada misma. La hace la central por WhatsApp.
- El webhook de cal.com y la cancelación en cal.com. Son internos de Amaia web.
- Reprogramar desde la app. El beneficiario cancela y agenda de nuevo; la central reprograma desde el panel de cal.com.
- Guardar las videollamadas en el teléfono para verlas sin conexión al abrir la app.
- Identificar con un token firmado. Por ahora se usa el teléfono, como los demás servicios.

## Capabilities

### New Capabilities

- `call-booking`: agendar en cal.com, listar las videollamadas vigentes y cancelarlas.

### Modified Capabilities

Ninguna. Las videollamadas no son recordatorios: no cambian la categoría, el asistente ni la API de recordatorios.

## Impact

- Nuevos `lib/services/call_booking_service.dart` y `lib/services/video_calls/` (modelo, API y repositorio).
- `lib/pages/reminders/reminders_page.dart`: botón de agendar, sección y tarjeta de videollamadas.
- `lib/main.dart`, `push_bootstrap.dart`, `check_step_phone_page.dart` y `home_page.dart`: crear el repositorio y actualizarlo.
- `.env` y `.env.prod`: `URL_BOOKING_CALENDAR`, `URL_VIDEO_CALLS` y `URL_DELETE_VIDEO_CALLS`.
- Nuevo `docs/contrato_agendamiento_llamada.md` y una referencia en el contrato de push.
- Tests en `test/services/`, `test/video_calls/` y `test/reminders/reminders_page_test.dart`.
