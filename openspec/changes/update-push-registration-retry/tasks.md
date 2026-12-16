# Tasks

## 1. Tiempo límite del registro

- [x] 1.1 Agregar a `PushApi` un tiempo límite inyectable de 15 s, aplicado solo al `POST` de `registerDevice`, y verificar en `test/push/push_api_test.dart` que un servidor que no responde termina en error dentro del tiempo límite

## 2. Reintento único del registro

- [x] 2.1 Agregar a `PushService` la espera inyectable `registrationRetryDelay` (30 s por defecto) y el reintento único sin `await` en `registerDevice`, según `design.md`
- [x] 2.2 Verificar en `test/push/push_service_test.dart` los casos: primer envío falla y el reintento sale bien (2 envíos, registrado); fallan los dos (exactamente 2 envíos); el primero sale bien (1 envío); otro envío registra la misma clave antes del reintento (el reintento no envía)
- [x] 2.3 Verificar con un test que `onPhoneValidated()` llama al registro en Firebase sin esperar la espera del reintento
- [x] 2.4 Ajustar el test existente "si el registro falla se reintenta en el siguiente arranque" para que siga pasando con el reintento único, y verificar que `flutter test test/push` pasa completo

## 3. Contrato

- [x] 3.1 Indicar en la sección 4 de `docs/contrato_notificaciones_push.md` que la app puede reenviar el mismo registro (reintento a los 30 s y en cada arranque) y que Amaia web debe tratarlo como idempotente, y verificar que el texto coincide con `design.md`

## 4. Verificación

- [x] 4.1 Ejecutar `flutter analyze` y `flutter test` sin errores nuevos

## Workflow follow-up

- Archivar este cambio después de `add-push-notifications`, porque modifica su requisito "Registration retry".
