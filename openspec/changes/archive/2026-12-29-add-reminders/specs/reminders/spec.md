# Spec Delta

## Purpose

Define cómo el beneficiario crea, consulta, pausa, reanuda y borra sus recordatorios en la app. AMAIA es la fuente de verdad, y la app mantiene una copia local para seguir funcionando sin conexión.

## ADDED Requirements

### Requirement: Reminder list
La pestaña Mis recordatorios SHALL mostrar los recordatorios vigentes del beneficiario en dos grupos:
- **Citas y fechas**: los de una sola vez, ordenados por fecha y hora.
- **Se repiten**: los recurrentes, ordenados por hora.

Cada recordatorio SHALL mostrar su categoría, su título, su horario y su estado.

#### Scenario: Recordatorio de una sola vez
- **WHEN** existe un recordatorio único para el 3 de diciembre a las 10:30
- **THEN** aparece en Citas y fechas con su título, su comentario si tiene uno, la fecha y la hora

#### Scenario: Recordatorio recurrente
- **WHEN** existe un recordatorio recurrente a las 08:00 los lunes, miércoles y viernes
- **THEN** aparece en Se repiten con su título, la hora y los días

#### Scenario: Recordatorio pausado
- **WHEN** un recordatorio está pausado
- **THEN** se muestra marcado como pausado, con texto y no solo con color

#### Scenario: Sin recordatorios
- **WHEN** el beneficiario no tiene recordatorios
- **THEN** la pestaña muestra un mensaje que lo indica y la acción para crear uno

#### Scenario: Recordatorio creado en la ficha
- **WHEN** un administrador creó un recordatorio en la ficha de AMAIA
- **THEN** aparece en la lista igual que los creados en el teléfono, y se puede pausar, reanudar y borrar

### Requirement: Create reminder
La app SHALL permitir crear un recordatorio con un asistente que pregunta una cosa por pantalla e indica en qué paso va.

Los pasos dependen de la categoría:
- **Visita al médico**: es de una sola vez. Pide título, comentario opcional, fecha y hora.
- **Medicamento**: es recurrente. Pide título, hora y días.
- **Otra cosa**: pide el título y luego pregunta si pasa una sola vez o se repite, y sigue el flujo correspondiente.

#### Scenario: Cita médica
- **WHEN** el beneficiario elige Visita al médico, escribe el título, omite el comentario y elige la fecha y la hora
- **THEN** la app muestra un resumen para confirmar y, al confirmar, guarda un recordatorio único

#### Scenario: Medicamento todos los días
- **WHEN** el beneficiario elige Medicamento, escribe el título, elige la hora y responde que lo toma todos los días
- **THEN** la app guarda un recordatorio recurrente con los siete días

#### Scenario: Medicamento algunos días
- **WHEN** el beneficiario responde que lo toma solo algunos días
- **THEN** la app le pide elegir los días y no deja avanzar sin al menos uno

#### Scenario: Otra cosa
- **WHEN** el beneficiario elige Otra cosa y responde que se repite
- **THEN** el asistente sigue con hora y días

#### Scenario: Volver atrás
- **WHEN** el beneficiario toca Volver en un paso
- **THEN** la app regresa al paso anterior sin perder lo que ya respondió

#### Scenario: Después de guardar
- **WHEN** el recordatorio queda guardado
- **THEN** la app confirma que se guardó y ofrece crear otro o volver a la lista

### Requirement: Reminder field rules
La app SHALL aplicar las reglas de AMAIA antes de enviar un recordatorio:
- El título es obligatorio, tiene hasta 120 caracteres y va en una sola línea.
- El comentario es opcional, tiene hasta 500 caracteres y solo se usa en los recordatorios únicos.
- La hora va en formato de 24 horas, con minutos de 5 en 5.
- La fecha y la hora de un recordatorio único deben ser futuras y estar como máximo a 2 años.
- Un recordatorio recurrente lleva al menos un día.

La fecha y la hora SHALL elegirse sin teclado.

#### Scenario: Hora
- **WHEN** el beneficiario sube o baja los minutos
- **THEN** los minutos cambian de 5 en 5

#### Scenario: Fecha pasada
- **WHEN** el beneficiario mira el calendario
- **THEN** los días anteriores a hoy y los posteriores a 2 años no se pueden elegir

#### Scenario: Título de medicamento
- **WHEN** AMAIA guarda un medicamento con el título «Losartán» y devuelve «Tomar Losartán»
- **THEN** la app muestra «Tomar Losartán»

### Requirement: Pause and resume
La app SHALL permitir pausar un recordatorio activo y reanudar uno pausado. Pausar deja de avisar sin borrar el recordatorio. Reanudar vuelve a avisar desde el próximo horario.

#### Scenario: Pausar
- **WHEN** el beneficiario pausa un recordatorio activo y AMAIA lo confirma
- **THEN** el recordatorio se muestra pausado

#### Scenario: Reanudar
- **WHEN** el beneficiario reanuda un recordatorio pausado y AMAIA lo confirma
- **THEN** el recordatorio se muestra activo

#### Scenario: Reanudar un único vencido
- **WHEN** el beneficiario reanuda un recordatorio único cuya fecha ya pasó
- **THEN** la app explica que la fecha ya pasó y deja el recordatorio pausado

### Requirement: Delete reminder
La app SHALL permitir borrar un recordatorio después de pedir confirmación.

#### Scenario: Confirmar el borrado
- **WHEN** el beneficiario confirma que quiere borrar un recordatorio y AMAIA lo confirma
- **THEN** el recordatorio desaparece de la lista

#### Scenario: Cancelar el borrado
- **WHEN** el beneficiario cancela la confirmación
- **THEN** el recordatorio sigue en la lista sin cambios

### Requirement: Server as source of truth
La app SHALL tomar como válida la lista de recordatorios que entrega AMAIA. La pedirá al abrir la app, después de validar el teléfono y después de cada Alive.

#### Scenario: Reinstalación
- **WHEN** el beneficiario reinstala la app y valida el mismo teléfono
- **THEN** la pestaña muestra los recordatorios que AMAIA tiene guardados

#### Scenario: Borrado o cumplido en AMAIA
- **WHEN** un recordatorio que ya estaba guardado en AMAIA no viene en la lista
- **THEN** la app lo quita de la copia local

#### Scenario: Cambio en la ficha
- **WHEN** un administrador pausa un recordatorio en la ficha
- **THEN** después de la siguiente sincronización la app lo muestra pausado

### Requirement: Offline creation
La app SHALL guardar sin conexión los recordatorios creados y subirlos cuando vuelva la conexión, sin duplicarlos.

#### Scenario: Crear sin conexión
- **WHEN** el beneficiario crea un recordatorio sin conexión
- **THEN** aparece en la lista marcado como pendiente de guardar

#### Scenario: Vuelve la conexión
- **WHEN** ocurre la siguiente sincronización con conexión
- **THEN** la app reenvía el recordatorio pendiente con el mismo identificador y, cuando AMAIA confirma que lo guardó, deja de marcarlo como pendiente

#### Scenario: Pendiente durante la sincronización
- **WHEN** la lista de AMAIA no trae un recordatorio que todavía está pendiente de guardar
- **THEN** la app lo conserva

#### Scenario: Datos rechazados
- **WHEN** AMAIA rechaza un recordatorio pendiente porque algún dato no cumple el formato, por ejemplo una fecha que ya pasó
- **THEN** la app lo marca como no guardado y permite borrarlo

### Requirement: Online-only changes
Pausar, reanudar y borrar SHALL requerir conexión. Sin conexión o ante una falla, la app SHALL dejar el recordatorio como estaba y avisar al beneficiario.

#### Scenario: Pausar sin conexión
- **WHEN** el beneficiario intenta pausar sin conexión
- **THEN** la app avisa que no pudo hacerlo y el recordatorio sigue activo

#### Scenario: Conflicto con la ficha
- **WHEN** AMAIA responde que el recordatorio cambió en la ficha en el mismo instante
- **THEN** la app pide la lista otra vez y muestra el estado actualizado

### Requirement: Reminder push identification
La app SHALL reconocer como recordatorio la push de AMAIA que trae `recordatorio_id` en sus datos, y SHALL tratar como notificación informativa la que no lo trae.

#### Scenario: Push de recordatorio
- **WHEN** llega una push con `recordatorio_id` igual a 188
- **THEN** la app la registra como recordatorio y la asocia al recordatorio 188 de la lista

#### Scenario: Push informativa
- **WHEN** llega una push sin `recordatorio_id`
- **THEN** la app la trata como notificación informativa

### Requirement: Reminders accessibility
Las pantallas de recordatorios SHALL cumplir las reglas de accesibilidad vigentes en la app:
- Etiquetas para el lector de pantalla.
- Orden de lectura correcto.
- Contraste mínimo.
- Escala de texto del sistema hasta el máximo, sin cortar contenido.
- Botones principales al alcance del pulgar.

#### Scenario: Lector de pantalla en la lista
- **WHEN** un lector de pantalla recorre un recordatorio
- **THEN** anuncia el título, el horario, el estado y las acciones disponibles

#### Scenario: Texto al máximo
- **WHEN** el sistema usa la escala de texto máxima
- **THEN** la lista y cada paso del asistente se pueden leer y usar completos
