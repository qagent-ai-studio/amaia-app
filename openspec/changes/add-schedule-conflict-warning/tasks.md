# Tasks

## 1. Regla de coincidencias

- [x] 1.1 Crear `lib/services/reminders/schedule_conflicts.dart` con la comparación entre recordatorios. Verificar en `test/reminders/schedule_conflicts_test.dart` único con único, único con repetido, repetidos con y sin días en común, 5 minutos de diferencia, pausado, rechazado, pendiente, horario pasado, el mismo `uuid`, dos medicamentos y un medicamento con otra categoría
- [x] 1.2 Agregar la comparación con videollamadas. Verificar con tests 15, 29 y 30 minutos antes y después, un recordatorio que se repite, el cruce de medianoche y la conversión desde UTC

## 2. Aviso en el asistente

- [x] 2.1 Entregar `VideoCallsSource` al asistente desde `RemindersPage`, al crear y al editar, y pedir su actualización al abrir. Verificar con un test que una lista que no responde no retrasa el guardado
- [x] 2.2 Mostrar el aviso al crear, con «Cambiar hora» y «Guardar igual». Verificar en `test/reminders/reminder_wizard_test.dart` que guarda una sola vez, que vuelve a la hora con las respuestas intactas, que el botón atrás no guarda, que sin coincidencias no aparece y que con cinco muestra tres y «y 2 más»
- [x] 2.3 Mostrar el aviso al editar solo si cambió el horario y el recordatorio está activo. Verificar en `test/reminders/reminder_edit_test.dart` el cambio de hora, el cambio de título y uno pausado
- [x] 2.4 Verificar con tests de accesibilidad las etiquetas, el orden de lectura, el contraste y la escala máxima del aviso

## 3. Verificación general

- [x] 3.1 Ejecutar `flutter test` completo y `flutter analyze` sin avisos nuevos
- [ ] 3.2 En un Android y en un iPhone: agendar una videollamada, crear un recordatorio a la misma hora y comprobar el aviso y sus dos botones
- [ ] 3.3 Revisar el aviso con TalkBack y VoiceOver

## Workflow follow-up

- Archivar este cambio después de `add-reminders` y `update-reminders-contract-v2`.
