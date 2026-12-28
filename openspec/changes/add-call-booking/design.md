# Design

## Context

- `url_launcher` ya es dependencia (`call-service.dart`). No hay ningún WebView en el proyecto.
- La app guarda `phone` (9 dígitos) y `name` en SharedPreferences al validar el teléfono (`check_step_phone_page.dart`). `amaiaPhone` convierte el teléfono a `+56…`, y `SharedPushPreferences.phone()` ya lo usa.
- `RemindersPage` muestra los recordatorios en «Citas y fechas» y «Se repiten», y tiene un único botón inferior «Nuevo recordatorio».
- Amaia web expone dos endpoints propios: `videollamadas.php` (lista vigente por teléfono) y `videollamadas-eliminar.php` (cancelar por `uuid`).
- Cal.com ya tiene el formulario con solo nombre y teléfono, sin email.

## Goals / Non-Goals

**Goals:**
- Que la app solo arme y abra una URL. Toda la lógica de la reserva vive en cal.com y en Amaia web.
- Que las videollamadas se vean en «Mis recordatorios» sin una pantalla ni una tabla nueva.
- Dejar documentado qué hace la app con cada respuesta de los dos endpoints.

**Non-Goals:**
- Detectar en la app que la reserva terminó.
- Guardar las videollamadas en el teléfono.

## Decisions

### 1. Navegador integrado y no WebView

Se usa `launchUrl` con `LaunchMode.inAppBrowserView` (Custom Tabs en Android, SFSafariViewController en iOS). Si devuelve `false` o lanza un error, se reintenta con `LaunchMode.externalApplication`. Si eso también falla, se muestra el mensaje de error.

- No suma dependencias y entrega la accesibilidad del navegador del sistema, que es mejor que la de un WebView.
- La app no necesita saber si se reservó: al volver a primer plano pide la lista (ver decisión 3).
- *Alternativa descartada:* `webview_flutter`. Permitiría cerrar la vista al detectar la página de éxito, pero agrega una dependencia, rinde peor en equipos de gama baja y obliga a seguir las URLs internas de cal.com, que pueden cambiar.
- *Alternativa descartada:* solo el navegador externo. El beneficiario sale de la app y le cuesta volver.

### 2. Armado de la URL

Un servicio nuevo, `CallBookingService`, recibe la URL base, el lector de preferencias y una función para abrir URLs, de modo que se pueda probar sin la plataforma. Arma la URL así:

```
URL_BOOKING_CALENDAR?name=<name>&attendeePhoneNumber=<+56…>&metadata[phone]=<+56…>
```

- Se construye con `Uri.replace(queryParameters: …)`, que codifica tildes, espacios, `+` y corchetes. Si la URL base ya trae parámetros (por ejemplo `?lng=es`), se conservan.
- El teléfono sale de `amaiaPhone` y el nombre de la preferencia `name`. Si falta el teléfono, no se abre nada. Si falta el nombre, se omite ese parámetro y cal.com lo pide.
- `URL_BOOKING_CALENDAR` se lee de `.env` como los demás endpoints. Vacía o ausente significa que el agendamiento no está disponible.
- *Alternativa descartada:* enviar solo `metadata[phone]`. El campo visible obligatorio quedaría vacío y el beneficiario tendría que escribir su número.

### 3. Servicio propio, no recordatorios

Las videollamadas se leen de `URL_VIDEO_CALLS` y se cancelan con `URL_DELETE_VIDEO_CALLS`, con un `VideoCallsApi` y un `VideoCallsRepository` en `lib/services/video_calls/`. No se agrega una categoría a los recordatorios.

- El repositorio expone la lista en un `ValueListenable`, la ordena por inicio y une las llamadas simultáneas a `sync`.
- Se guarda solo en memoria. Si la carga falla, se mantiene la última lista. Sin teléfono, la lista queda vacía.
- `date` llega en UTC y se muestra con `toLocal()`, en la hora del teléfono.
- Cancelar traduce `404` a «ya no existe» (se quita), `409` a «ya no se puede» (se mantiene), red a «sin conexión» y el resto a «error». Salvo sin conexión, vuelve a pedir la lista, como pide Amaia web.
- Se actualiza al arrancar, al validar el teléfono, al volver a primer plano, al abrir la pestaña, al deslizar hacia abajo y con `reminders_change`.
- *Alternativa descartada:* recibirlas como recordatorios `call_booking` en `URL_REMINDERS`. Obligaba a una categoría de solo lectura, a proteger `update`, `pause` y `resume` en el servidor para versiones anteriores, y a convertir la hora en Amaia web. Amaia web eligió endpoints propios.

### 4. Sección y tarjeta

La sección «Videollamadas» va arriba de «Citas y fechas» y solo aparece si hay alguna. La tarjeta muestra título, comentario y «{día} · {hora}», con la única acción «Cancelar llamada». La confirmación usa «¿Cancelar la videollamada?» y «La central no te llamará el {fecha} a las {hora}.», con «Volver» y «Cancelar llamada». No se usa «Cancelar» para desistir, porque sería ambiguo junto a «Cancelar llamada».

### 5. Ubicación del botón

El botón inferior de `RemindersPage` pasa a ser una columna con «Agendar videollamada» (estilo secundario) sobre «Nuevo recordatorio». Los dos se muestran siempre, también con la lista vacía.

- *Alternativa descartada:* ponerlo en Ayuda. Es el destino de emergencia, y una persona con prisa podría confundir las dos acciones.

### 6. Contrato

Va en `docs/contrato_agendamiento_llamada.md`: la URL de cal.com, la lista (`{phone}` → lista de `{uuid, title, date, comment}`), la cancelación (`{uuid}` → `success` o `error`) y la reacción de la app a cada respuesta. El webhook de cal.com queda como detalle interno de Amaia web.

## Risks / Trade-offs

- [Cancelar se identifica solo con el `uuid`] → El `uid` de cal.com es largo y aleatorio y la app no lo muestra. Queda pendiente el token firmado, junto con los demás servicios.
- [Sin conexión al abrir la app no se ven las videollamadas] → Se aceptó no guardarlas en el teléfono. Los recordatorios sí siguen disponibles sin conexión.
- [Sin email, el beneficiario no recibe los enlaces de cal.com para reprogramar] → Cancela en la app y agenda otra. La central sí puede reprogramar desde su panel.
- [La página de cal.com no respeta el tamaño de texto ni el alto contraste de la app] → Se documenta como limitación. El navegador del sistema respeta el zoom y el lector de pantalla.
- [El parámetro `metadata[phone]` lo puede alterar alguien que edite la URL] → Riesgo ya aceptado de identificar solo por teléfono (ver `contrato_notificaciones_push.md`).

## Migration Plan

1. Amaia web publica los dos endpoints (ya están en producción).
2. Se publica la app con las tres variables de `.env`.

Rollback: vaciar `URL_BOOKING_CALENDAR` deja el botón con el mensaje de "no disponible"; vaciar `URL_VIDEO_CALLS` deja la sección oculta. No hay datos locales que migrar.

## Open Questions

- Los textos de las push de agendada, cambió y cancelada. Los define Amaia web y no afectan a la app.
- Si cal.com permite dejar el teléfono precargado como solo lectura. Es una mejora de configuración, no cambia el diseño.
