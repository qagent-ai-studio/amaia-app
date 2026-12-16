# Proposal

## Why

Algunos beneficiarios terminaron el registro, pero su FID nunca llegó a Amaia web. Cuando el envío a `URL_PUSH_TOKEN` falla, la app solo lo vuelve a intentar en el próximo arranque o cuando Firebase entrega un FID nuevo. La app mantiene un servicio en primer plano por el botón BLE, así que el proceso puede seguir vivo días o semanas sin volver a arrancar. Basta una mala conexión justo al validar el teléfono para que ese beneficiario se quede sin notificaciones durante todo ese tiempo. Además, el envío no tiene tiempo límite: una conexión colgada puede retener el intento varios minutos.

## What Changes

- Cuando falla el envío del FID, la app lo reintenta una sola vez, 30 segundos después del fallo.
- El reintento no se hace si en ese intervalo otro envío ya registró el mismo teléfono y FID.
- El reintento corre aparte y no retrasa el resto de la validación del teléfono, en particular el registro en Firebase que entrega el FID.
- Cada envío del FID tiene un tiempo límite de 15 segundos. Si se cumple sin respuesta, cuenta como fallo.
- Si el reintento también falla, la app vuelve al comportamiento actual: el siguiente intento ocurre en el próximo arranque o cuando Firebase entregue un FID nuevo.

### Fuera de alcance

- Reintentar más de una vez, o reintentar en cada señal de vida.
- Los casos en que Firebase no entrega el FID (teléfonos sin servicios de Google, por ejemplo). Ahí no hay nada que enviar.
- Los estados entregado y leído y la consulta de la bandeja, que mantienen su manejo actual.
- Confirmar con AMAIA si `URL_PUSH_TOKEN` existe (tarea 7.6 de `add-push-notifications`).

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `push-notifications`: cambia el requisito "Registration retry", que hoy solo reintenta en la siguiente apertura de la app o renovación del FID. Pasa a incluir un reintento único 30 segundos después del fallo y un tiempo límite de 15 segundos por envío. La capacidad se define en `add-push-notifications`, que aún no está archivado.

## Impact

- **Código:** `lib/services/push/push_service.dart` (registro y reintento) y `lib/services/push/push_api.dart` (tiempo límite del envío del registro).
- **Tests:** `test/push/push_service_test.dart` y `test/push/push_api_test.dart`, con los fakes de `test/push/push_fakes.dart`.
- **Documentación:** la sección 4 de `docs/contrato_notificaciones_push.md`, para que Amaia web sepa que puede recibir el mismo registro dos veces.
- **Amaia web:** sin cambios de contrato. Puede recibir un registro repetido con el mismo teléfono y FID si el primer envío llegó, pero la respuesta no volvió a la app.
- **Archivo:** este cambio se archiva después de `add-push-notifications`, porque modifica un requisito que ese cambio agrega.
