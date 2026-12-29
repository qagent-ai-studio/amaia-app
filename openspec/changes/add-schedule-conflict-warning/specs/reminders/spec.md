# Spec Delta

## ADDED Requirements

### Requirement: Busy schedule warning
Al confirmar un recordatorio nuevo cuyo horario ya está ocupado, la app SHALL avisar antes de guardarlo con el título «Ya tienes algo agendado», el nombre y el horario de lo que coincide, y los botones «Cambiar hora» y «Guardar igual».

#### Scenario: Misma fecha y hora que otro recordatorio
- **WHEN** existe «Control médico» el 5 de enero de 2027 a las 10:00 y el beneficiario confirma otro recordatorio único para ese día a las 10:00
- **THEN** ve el aviso con «Control médico» y su horario, y todavía no se guarda nada

#### Scenario: Horario libre
- **WHEN** no hay nada agendado en ese horario
- **THEN** el recordatorio se guarda sin ningún aviso

#### Scenario: Varias coincidencias
- **WHEN** coinciden cinco elementos
- **THEN** el aviso muestra los tres primeros y «y 2 más»

### Requirement: Warning does not block
El aviso SHALL dejar la decisión al beneficiario y SHALL conservar lo que ya respondió en el asistente.

#### Scenario: Guardar igual
- **WHEN** el beneficiario toca «Guardar igual»
- **THEN** el recordatorio se guarda una sola vez, como si no hubiera coincidencia

#### Scenario: Cambiar hora
- **WHEN** el beneficiario toca «Cambiar hora»
- **THEN** vuelve al paso de la hora con sus respuestas intactas y no se guarda nada

#### Scenario: Cerrar el aviso
- **WHEN** el beneficiario cierra el aviso con el botón atrás
- **THEN** sigue en la confirmación y no se guarda nada

### Requirement: Conflicts between reminders
Dos recordatorios SHALL coincidir si tienen la misma hora y minuto en un mismo día futuro. Los que se repiten SHALL compararse por sus días de la semana. No SHALL contar los pausados, los rechazados por AMAIA ni un medicamento frente a otro. Los pendientes de subir SHALL contar.

#### Scenario: Único contra uno que se repite
- **WHEN** existe un medicamento los lunes a las 08:00 y se confirma un recordatorio único para un lunes a las 08:00
- **THEN** aparece el aviso

#### Scenario: Dos que se repiten
- **WHEN** existe uno los lunes y miércoles a las 08:00 y se confirma otro los miércoles y viernes a las 08:00
- **THEN** aparece el aviso

#### Scenario: Días distintos
- **WHEN** existe uno los lunes a las 08:00 y se confirma otro los martes a las 08:00
- **THEN** no aparece el aviso

#### Scenario: Hora cercana
- **WHEN** existe un recordatorio a las 10:00 y se confirma otro el mismo día a las 10:05
- **THEN** no aparece el aviso

#### Scenario: Dos medicamentos
- **WHEN** existe un medicamento todos los días a las 08:00 y se confirma otro medicamento a la misma hora
- **THEN** no aparece el aviso

#### Scenario: Medicamento y otra categoría
- **WHEN** existe un medicamento todos los días a las 08:00 y se confirma una cita médica a esa hora
- **THEN** aparece el aviso

#### Scenario: Pausado
- **WHEN** el único recordatorio que coincide está pausado
- **THEN** no aparece el aviso

### Requirement: Conflicts with video calls
Un recordatorio SHALL coincidir con una videollamada futura si hay menos de 30 minutos entre ambos, antes o después, en la hora del teléfono. La app SHALL usar la última lista de videollamadas que obtuvo.

#### Scenario: Cerca de una videollamada
- **WHEN** hay una videollamada el 10 de marzo de 2027 a las 10:30 y se confirma un recordatorio para ese día a las 10:15
- **THEN** el aviso muestra la videollamada con su día y su hora

#### Scenario: A 30 minutos
- **WHEN** hay una videollamada a las 10:30 y se confirma un recordatorio para ese día a las 11:00
- **THEN** no aparece el aviso

#### Scenario: Recordatorio que se repite
- **WHEN** hay una videollamada un miércoles a las 10:30 y se confirma un recordatorio de todos los miércoles a las 10:30
- **THEN** aparece el aviso

#### Scenario: Sin lista de videollamadas
- **WHEN** la app no pudo cargar las videollamadas
- **THEN** compara solo con los recordatorios y permite guardar sin esperar la conexión

### Requirement: Warning when editing
Al editar un recordatorio activo, la app SHALL avisar solo si cambió su fecha, su hora o sus días, y no SHALL compararlo consigo mismo. Uno pausado no SHALL generar aviso, porque sigue pausado.

#### Scenario: Mover a un horario ocupado
- **WHEN** el beneficiario cambia la hora de un recordatorio a una que ya está ocupada y confirma
- **THEN** aparece el aviso antes de enviar el cambio

#### Scenario: Cambiar solo el título
- **WHEN** el beneficiario cambia solo el título de un recordatorio que ya coincidía con otro
- **THEN** se guarda sin aviso

### Requirement: Warning accessibility
El aviso SHALL anunciarse al lector de pantalla al abrirse y SHALL poder leerse y usarse con la escala de texto máxima.

#### Scenario: Lector de pantalla
- **WHEN** el aviso se abre con TalkBack o VoiceOver activo
- **THEN** se escuchan el título, lo que coincide y los dos botones, en ese orden

#### Scenario: Texto al máximo
- **WHEN** el sistema usa la escala de texto máxima
- **THEN** el contenido se puede desplazar y los botones se ven completos
