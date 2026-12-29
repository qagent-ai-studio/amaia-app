# Design

## Context

- `_callExecutive` (`info_page.dart`) llama a `RECIPIENTS_CALL_EMERGENCY`. Esa variable también la usan la emergencia (`send_sms_page.dart`) y el botón BLE (`ble_button_bloc.dart`).
- `CallService.call` marca directo en Android, con permiso, y abre `tel:` en iOS.
- `url_launcher` ya es dependencia. `_infoCard` ya acomoda varios botones y el texto ampliado.

## Goals / Non-Goals

**Goals:**
- Separar por completo el contacto de soporte del número de emergencia.
- Poder probar la apertura de WhatsApp sin la plataforma.

**Non-Goals:**
- Rediseñar las tarjetas de Info.

## Decisions

### 1. Números en `.env`

`SupportContact.fromEnv` lee `CONTACT_PHONE` y `CONTACT_WHATSAPP`, como los demás datos configurables. Info los muestra tal como están escritos, y para marcar o abrir el chat se usan solo sus dígitos, con `amaiaPhone`. Si falta uno, se oculta su dato y su botón.

- *Alternativa descartada:* constantes en el código. El usuario pidió poder configurarlos por ambiente.
- *Alternativa descartada:* cambiar `RECIPIENTS_CALL_EMERGENCY`. Desviaría las emergencias a soporte.

### 2. WhatsApp con `https://wa.me`

Se abre `https://wa.me/<número>?text=<mensaje>` con `LaunchMode.externalApplication`, sin consultar antes `canLaunchUrl`. Si devuelve `false` o lanza un error, se muestra el mensaje.

- El mensaje es una constante de `SupportContact`. Se codifica con `Uri.encodeComponent`, para que los espacios viajen como `%20` y no como `+`.
- El enlace funciona con WhatsApp y WhatsApp Business, y cae en el navegador si no están instalados.
- No requiere `<queries>` en Android ni `LSApplicationQueriesSchemes` en iOS.
- *Alternativa descartada:* `whatsapp://send`. Falla si la aplicación no está y exige declarar el esquema.

### 3. Llamada con el servicio actual

En Android se reutiliza `CallService.call` con el número de soporte, para conservar la llamada de un solo toque. En iOS `SupportContact` abre `tel:` directamente, porque `CallService` ignora que el sistema rechace la llamada y no se podría avisar. `CallService` no se modifica: lo usa la emergencia.

### 4. Código sin uso

`cardBackground`, `_activeTask` y `_checkdisableBatteryOptimization` de `info_page.dart` no se muestran en ninguna parte. No se tocan en este cambio.

## Risks / Trade-offs

- [Alguien usaba «Llamar» de Info como vía de emergencia, porque marcaba ese número] → La emergencia sigue en Ayuda. Conviene avisar a la central del cambio.
- [Cambiar un número exige publicar una versión] → Son números estables.
