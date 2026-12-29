# reminders Specification

## Purpose
Define cómo el beneficiario crea, consulta, pausa, reanuda y borra sus recordatorios en la app. AMAIA es la fuente de verdad, y la app mantiene una copia local para seguir funcionando sin conexión.

## Requirements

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

### Requirement: English reminders contract
La app SHALL hablar con el servicio de recordatorios de AMAIA usando solo los nombres en inglés del contrato v2: la acción en `action`, los campos del recordatorio, sus valores fijos y los nombres de la respuesta y de los errores. La app SHALL NOT enviar nombres en español ni mezclarlos con los nombres en inglés en una misma petición.

#### Scenario: Crear un medicamento
- **WHEN** el beneficiario guarda un medicamento recurrente a las 08:00 los lunes, miércoles y viernes
- **THEN** la petición lleva `action: create`, `category: medication`, `recurrence: weekly`, `time: 08:00` y `days: [mon, wed, fri]`

#### Scenario: Confirmación del guardado
- **WHEN** AMAIA responde 200 con `saved: true` y el recordatorio en `reminder`
- **THEN** la app da el recordatorio por guardado y muestra el título que vino en la respuesta

#### Scenario: Reintento del mismo recordatorio
- **WHEN** AMAIA responde 200 con `duplicate: true`
- **THEN** la app toma el recordatorio que viene en `reminder` como guardado y no crea otro

#### Scenario: Lista
- **WHEN** la app pide la lista con `action: list`
- **THEN** lee los recordatorios de `reminders`, con su `state` (`active` o `paused`), su `origin` y su `version`

#### Scenario: Errores en inglés
- **WHEN** AMAIA responde 409 con `already_passed` al reanudar un recordatorio único vencido
- **THEN** la app explica que la fecha ya pasó, igual que antes con el código en español

### Requirement: Local copy survives the migration
Los recordatorios guardados en el teléfono antes de esta versión SHALL seguir apareciendo igual después de actualizar la app. Eso incluye los pendientes de subir, que se SHALL subir con el contrato en inglés y su mismo `uuid`.

#### Scenario: Pendiente creado con la versión anterior
- **WHEN** la app se actualiza con un recordatorio pendiente creado sin conexión en la versión anterior
- **THEN** en la siguiente sincronización con conexión lo sube con el contrato en inglés y su mismo `uuid`

### Requirement: Push type
La app SHALL clasificar cada push de AMAIA según `data.type`: `reminder` es aviso de recordatorio, `info` es informativo y `reminders_change` es un cambio silencioso. El recordatorio asociado SHALL leerse de `reminder_id`. Un `type` ausente o desconocido SHALL tratarse como `info`.

#### Scenario: Aviso de recordatorio
- **WHEN** llega un push con `type: reminder` y `reminder_id: 188`
- **THEN** la app lo registra como recordatorio asociado al recordatorio 188 de la lista

#### Scenario: Push informativo
- **WHEN** llega un push con `type: info`
- **THEN** la app lo trata como notificación informativa

#### Scenario: Tipo desconocido
- **WHEN** llega un push con `id` y un `type` que la app no conoce
- **THEN** la app lo trata como notificación informativa

### Requirement: Silent reminders change
Cuando llega un push con `type: reminders_change`, la app SHALL pedir la lista de recordatorios a AMAIA sin mostrar ninguna notificación ni agregar nada a la bandeja.

#### Scenario: App en primer plano
- **WHEN** un administrador crea un recordatorio en la ficha y llega `reminders_change` con la app abierta
- **THEN** la app sincroniza y el recordatorio nuevo aparece en Mis recordatorios sin intervención del beneficiario

#### Scenario: App en background
- **WHEN** llega `reminders_change` con la app en background y el sistema entrega el push
- **THEN** la app sincroniza la copia local, de modo que al abrirla la lista ya está al día

#### Scenario: Sin aviso visible
- **WHEN** llega `reminders_change`
- **THEN** no aparece ninguna notificación en el sistema ni en la bandeja, y el contador de no leídas no cambia

### Requirement: Sync on foreground
La app SHALL pedir la lista de recordatorios cada vez que vuelve a primer plano, además de los momentos ya definidos: al abrir la app, después de validar el teléfono y después de cada Alive.

#### Scenario: Volver a la app
- **WHEN** el beneficiario vuelve a la app después de tenerla en background
- **THEN** la app sincroniza los recordatorios

#### Scenario: Push silencioso no entregado
- **WHEN** iOS no entregó un `reminders_change` porque el beneficiario cerró la app deslizándola, y luego la abre
- **THEN** la lista muestra los cambios hechos en la ficha

### Requirement: Edit reminder
La app SHALL permitir editar un recordatorio guardado en AMAIA con el mismo asistente de creación, partiendo de sus datos actuales. Al confirmar, SHALL enviar el recordatorio completo con su `uuid` y la última `version` conocida. Editar no cambia el estado: uno pausado sigue pausado.

#### Scenario: Cambiar la hora
- **WHEN** el beneficiario edita un medicamento de las 08:00, elige las 09:00 y confirma, y AMAIA responde 200
- **THEN** la lista muestra el recordatorio a las 09:00 con la versión que devolvió AMAIA

#### Scenario: Cambiar de recurrente a una sola vez
- **WHEN** el beneficiario edita un recordatorio de la categoría Otra cosa y cambia de «se repite» a «una sola vez» con una fecha
- **THEN** la app envía `recurrence: once` con su `date`, y no envía `days`

#### Scenario: Conservar el comentario
- **WHEN** el beneficiario edita la hora de una cita que tiene comentario y no toca el comentario
- **THEN** la petición incluye el comentario y AMAIA lo conserva

#### Scenario: Editar uno pausado
- **WHEN** el beneficiario edita un recordatorio pausado
- **THEN** después de guardar sigue pausado

#### Scenario: Recordatorio creado en la ficha
- **WHEN** el beneficiario edita un recordatorio de origen web
- **THEN** la app lo permite y el recordatorio sigue figurando con origen web

#### Scenario: Pendiente de subir
- **WHEN** un recordatorio todavía no fue guardado en AMAIA
- **THEN** la app no ofrece editarlo

### Requirement: Edit requires connection
Editar SHALL requerir conexión. Sin conexión o ante una falla, la app SHALL dejar el recordatorio como estaba, avisar al beneficiario y conservar en el asistente lo que respondió, para que pueda reintentar.

#### Scenario: Editar sin conexión
- **WHEN** el beneficiario confirma una edición sin conexión
- **THEN** la app avisa que no pudo guardar el cambio, el recordatorio sigue como estaba y el asistente conserva lo que respondió

### Requirement: Edit conflict
Si AMAIA responde que la versión enviada ya no es la guardada, la app SHALL reemplazar su copia con el recordatorio que trae la respuesta y SHALL avisar al beneficiario que alguien lo cambió en la ficha, sin aplicar su cambio automáticamente.

#### Scenario: Cambiado en la ficha
- **WHEN** un administrador cambió el recordatorio en la ficha y el beneficiario confirma su edición con la versión anterior
- **THEN** la app muestra el recordatorio como quedó en AMAIA y explica que fue modificado en la ficha, para que el beneficiario decida si vuelve a editarlo

#### Scenario: Borrado o cumplido
- **WHEN** AMAIA responde que el recordatorio ya fue borrado o cumplido
- **THEN** la app sincroniza, el recordatorio desaparece de la lista y la app explica que ya no existe

#### Scenario: Reintento sin cambios
- **WHEN** la respuesta a una edición se perdió y la app repite la misma petición
- **THEN** AMAIA responde 200 sin cambios y la app muestra el recordatorio como guardado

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
