# Spec Delta

## ADDED Requirements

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
