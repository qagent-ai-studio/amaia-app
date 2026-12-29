# Design

## Context

- `RemindersSource.reminders` expone los recordatorios guardados, incluidos los pendientes y los rechazados. `VideoCallsSource.calls` expone las videollamadas, solo en memoria.
- `RemindersPage` tiene ambas fuentes, pero `ReminderWizardPage` recibe solo la de recordatorios.
- El asistente guarda con `_save` (crear) y `_saveChanges` (editar), desde el paso de confirmación.
- `Reminder` guarda `date` y `time` en hora local. `VideoCall.start` está en UTC y no trae duración.

## Goals / Non-Goals

**Goals:**
- Una regla pura, sin interfaz ni red, fácil de probar.
- No retrasar el guardado ni depender de la conexión.

**Non-Goals:**
- Garantizar que no existan coincidencias. AMAIA y cal.com pueden crear otras en cualquier momento.

## Decisions

### 1. Regla en una función pura

`findScheduleConflicts` recibe el borrador, los recordatorios, las videollamadas y la hora actual, y devuelve las coincidencias ordenadas por hora, con título y horario.

- Único con único: misma fecha y hora.
- Único con repetido: misma hora y el día de la semana de la fecha está entre los días.
- Repetido con repetido: misma hora y al menos un día en común.
- Con videollamada: se generan las ocurrencias del recordatorio del día anterior, del mismo día y del siguiente a la llamada, y se compara la diferencia. Así también funciona cerca de la medianoche.
- Dos medicamentos entre sí no coinciden, aunque sí coinciden con otras categorías y con videollamadas.
- Se ignoran los horarios pasados, el mismo `uuid`, y los estados pausado, borrado, cumplido y rechazado.

### 2. Aviso al confirmar

La búsqueda se hace al tocar «Guardar recordatorio» o «Guardar cambios», cuando ya se conocen la fecha, la hora y los días.

- *Alternativa descartada:* avisar en el paso de la hora. En los que se repiten, los días se eligen después.
- *Alternativa descartada:* bloquear el guardado. Impediría guardar cuando la coincidencia es intencional.

El diálogo usa `AlertDialog` desplazable con `AppDialogActions`, como los demás. «Cambiar hora» lleva al paso `time`. Los horarios se escriben con `ReminderFormat`. El botón queda deshabilitado mientras el aviso está abierto, para no guardar dos veces.

### 3. Datos en memoria

El asistente recibe `VideoCallsSource` como parámetro opcional y pide actualizar la lista al abrirse, sin esperar la respuesta. Al confirmar usa lo que haya.

- *Alternativa descartada:* consultar AMAIA al guardar. Con mala señal haría esperar hasta 20 segundos.

### 4. Margen de 30 minutos

Es una constante en la regla. Si Amaia web agrega la duración a la lista de videollamadas, se puede reemplazar por el intervalo real.

## Risks / Trade-offs

- [Dos medicamentos a la misma hora se guardan sin aviso, aunque sea un duplicado por error] → Es un caso normal y avisar cada vez confundiría.
- [Sin conexión al abrir la app no se conocen las videollamadas] → Se compara con los recordatorios, que sí están guardados.
- [La videollamada dura más de 30 minutos] → Ver decisión 4.
