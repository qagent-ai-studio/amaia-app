# Proposal

## Why

El cliente pidió que Info tenga menos texto y que el contacto sea soporte técnico. Hoy la tarjeta ofrece «hablar con un ejecutivo», y su botón «Llamar» marca el número de emergencia, no los números que muestra el texto.

## What Changes

- **Presentación:** texto más corto.
- **Soporte técnico:** la tarjeta «Para hablar con un ejecutivo» pasa a «Para hablar con soporte técnico», con el teléfono y el WhatsApp de `CONTACT_PHONE` y `CONTACT_WHATSAPP` del `.env`.
- **Llamar:** marca el teléfono de soporte y deja de marcar el número de emergencia.
- **WhatsApp:** botón nuevo que abre el chat con soporte, con el mensaje «Hola, necesito ayuda con AMAIA» ya escrito.
- **Permisos requeridos:** texto más corto. En iOS menciona solo la ubicación, porque la app no pide ahí llamadas ni SMS.

### Fuera de alcance

- El número de emergencia (`RECIPIENTS_CALL_EMERGENCY`) y los flujos que lo usan.
- Los botones para validar permisos y la tarjeta «Verificar Geolocalización», que se mantienen.
- El mapa del resultado de la verificación (cambio `add-location-check-map`).

## Capabilities

### New Capabilities

- `app-info`: contenido del apartado Info y contacto con soporte técnico.

### Modified Capabilities

Ninguna.

## Impact

- `lib/pages/info_page.dart`: textos, tarjeta de soporte y botón de WhatsApp.
- Nuevo `lib/services/support_contact.dart`: lectura de los números, llamada y apertura de WhatsApp.
- Tests en `test/services/` y `test/accessibility/general_pages_test.dart`.
- `.env`, `.env.dev` y `.env.prod`: `CONTACT_PHONE` y `CONTACT_WHATSAPP`.
- Sin dependencias nuevas.
