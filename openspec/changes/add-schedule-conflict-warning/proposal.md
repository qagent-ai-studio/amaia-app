# Proposal

## Why

El beneficiario puede crear un recordatorio a la misma hora de una videollamada o de otro recordatorio sin enterarse. El cliente pidió que la app avise que ya hay algo agendado para esa fecha y hora.

## What Changes

- Antes de guardar un recordatorio nuevo o un cambio de horario, la app busca coincidencias con los recordatorios activos y las videollamadas.
- Si hay alguna, muestra «Ya tienes algo agendado» con lo que coincide, y ofrece «Cambiar hora» o «Guardar igual». **No bloquea**, porque puede ser intencional.
- Entre recordatorios coincide la hora exacta. Con videollamadas, una diferencia de menos de 30 minutos, porque la app no recibe su duración.
- Los recordatorios que se repiten también cuentan, según sus días.
- Los pausados no cuentan, y dos medicamentos a la misma hora tampoco.

### Fuera de alcance

- Avisar al agendar una videollamada. La hora se elige en cal.com, fuera de la app.
- Avisar al reanudar un recordatorio pausado.
- Validar en AMAIA o revisar los recordatorios creados desde la ficha.
- Guardar las videollamadas en el teléfono.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `reminders`: agrega el aviso de horario ocupado al crear y al editar. La capacidad está definida en `add-reminders` y `update-reminders-contract-v2`, aún sin archivar. Este cambio debe archivarse después de ambos.

## Impact

- Nuevo `lib/services/reminders/schedule_conflicts.dart`: búsqueda de coincidencias.
- `lib/pages/reminders/reminder_wizard_page.dart`: aviso antes de guardar.
- `lib/pages/reminders/reminders_page.dart`: entrega las videollamadas al asistente.
- Tests en `test/reminders/`.
- Sin cambios en la API, la base local ni las dependencias.
