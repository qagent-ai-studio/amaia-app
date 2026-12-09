# Tasks

## 1. Contrato

- [x] 1.1 Escribir `docs/contrato_agendamiento_llamada.md` con el flujo, las tres variables, la URL de cal.com, la lista (`{phone}`, respuesta, errores), la cancelación (`{uuid}`, respuestas y la reacción de la app a cada una), la identificación y los avisos recomendados. Verificar que los ejemplos JSON son válidos
- [x] 1.2 Actualizar en `docs/contrato_notificaciones_push.md` la referencia a las push de videollamada y a que `reminders_change` también actualiza las videollamadas. Verificar que el enlace apunta a un archivo existente

## 2. Agendar en cal.com

- [x] 2.1 `URL_BOOKING_CALENDAR` en `.env` y `.env.prod`. Verificar que se lee al arrancar en un build de debug
- [x] 2.2 Crear `CallBookingService`: arma `name`, `attendeePhoneNumber` y `metadata[phone]` con `amaiaPhone`, conserva los parámetros de la URL base, abre con `inAppBrowserView` y, si falla, con `externalApplication`. Verificar en `test/services/call_booking_service_test.dart` la URL exacta, la omisión de `name`, la URL con `?lng=es`, el reintento externo y los tres errores
- [x] 2.3 Agregar a `RemindersPage` el botón «Agendar videollamada» sobre «Nuevo recordatorio», también con la lista vacía, con un mensaje por cada error. Verificar con tests de la página

## 3. Lista y cancelación de videollamadas

- [x] 3.1 `URL_VIDEO_CALLS` y `URL_DELETE_VIDEO_CALLS` en `.env` y `.env.prod`
- [x] 3.2 Crear `VideoCall` y `VideoCallsApi` (`list` y `cancel`). Verificar en `test/video_calls/video_calls_api_test.dart` el cuerpo enviado, la lectura de `date` en UTC, el descarte de reservas inválidas, cada código de error, la red y la URL no configurada
- [x] 3.3 Crear `VideoCallsRepository`: orden por inicio, lista vacía sin teléfono, última lista sin conexión, resultados de cancelar y nueva consulta después. Verificar en `test/video_calls/video_calls_repository_test.dart`
- [x] 3.4 Crear el repositorio al arrancar y actualizarlo al validar el teléfono, al volver a primer plano y con `reminders_change`
- [x] 3.5 Agregar a `RemindersPage` la sección «Videollamadas» arriba de los recordatorios, oculta sin videollamadas, con la tarjeta y la confirmación de cancelar. Deslizar hacia abajo actualiza recordatorios y videollamadas. Verificar en `test/reminders/reminders_page_test.dart` la posición, la fecha local, la lectura con lector de pantalla, «Volver», cada resultado de cancelar y el contraste y la escala
- [x] 3.6 Ejecutar `flutter test` completo y `flutter analyze` sin avisos nuevos

## 4. Pruebas en dispositivo

- [ ] 4.1 En un Android y en un iPhone: el botón abre cal.com dentro de la app, en español, con el nombre y el teléfono `+56` precargados, y al cerrarla se vuelve a Mis recordatorios
- [ ] 4.2 Agendar una videollamada de prueba y confirmar que aparece en «Videollamadas» al volver a la app, con la hora de Chile
- [ ] 4.3 Cancelarla desde la app y confirmar que desaparece de la lista y del panel de cal.com
- [ ] 4.4 Revisar con TalkBack y VoiceOver el botón, la tarjeta y la confirmación
