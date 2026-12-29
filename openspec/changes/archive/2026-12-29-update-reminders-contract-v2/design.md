# Design

## Context

- `Reminder` usa sus enums con valores en español (`medico`, `unico`, `activo`, `lun`…). Esos mismos valores se usan en tres lugares: el JSON hacia AMAIA (`toCreateJson`, `fromJson`), las columnas de SQLite (`toRow`, `fromRow`, en la tabla `reminders`, que también tiene nombres de columna en español) y la UI (`reminder_format.dart`, `reminder_category_style.dart`, el asistente).
- `RemindersApi` arma los cuerpos con `accion` y lee `guardado`, `repetido`, `recordatorio(s)` y `errores`. `RemindersRepository._change` decide según los códigos `conflicto`, `ya_paso`, `estado_invalido` y `recordatorio_no_encontrado`.
- `PushMessage.fromData` descarta todo push sin `id` y deduce el tipo según si trae `recordatorio_id`. `pushBackgroundHandler` sale enseguida en iOS. `ios/Runner/Info.plist` no declara `remote-notification` en `UIBackgroundModes`.
- La sincronización se dispara en `main.dart` (al arrancar), en `callback_dispatcher.dart` (después del Alive) y al abrir `RemindersPage`. Ningún observador global escucha `AppLifecycleState.resumed`.
- El asistente (`ReminderWizardPage`) solo crea. Arma `_draft` desde su estado y llama a `source.create`.

## Goals / Non-Goals

**Goals:**
- Que el contrato en inglés quede encapsulado en la capa de API. El resto de la app no se entera del idioma del contrato.
- Que las tres partes (contrato, push y edición) se puedan implementar, probar y publicar en ese orden, cada una sin depender de las siguientes.

**Non-Goals:**
- Renombrar los enums, las columnas de SQLite o el texto de la UI.
- Mantener una vía de vuelta al contrato en español.

## Decisions

### 1. Traducir solo en el límite de la API

Los enums conservan sus nombres y valores actuales, que se siguen usando en SQLite y en la UI. Cada enum agrega un campo `wire` con el valor en inglés, y los métodos de serialización hacia AMAIA usan ese campo: `toApiJson` reemplaza a `toCreateJson` y `fromJson` lee los nombres en inglés.

El mapa de días queda junto a `ReminderDays`. Para `ReminderState`, `deleted` corresponde a `borrado` y `completed` a `cumplido`.

- *Alternativa descartada:* migrar los valores guardados en SQLite a inglés. Obliga a subir la versión de la base y escribir una migración de datos con riesgo sobre los pendientes. A cambio solo se gana coherencia interna. Al traducir en el límite, los pendientes creados con la versión anterior se suben sin tocar la base.
- *Alternativa descartada:* seguir con el contrato en español mientras AMAIA lo acepte. AMAIA ya anunció que lo retirará, y el push igual obliga a migrar.

### 2. Migrar todas las peticiones a la vez

AMAIA responde en el idioma de la petición. Si se migra una acción y otra no, el repositorio tendría que reconocer códigos de error en los dos idiomas. Por eso la tarea 1 cambia todas las acciones juntas, y el `switch` de errores reconoce solo los códigos en inglés. Los errores se leen de `errors`.

### 3. `PushMessage` con un `type` explícito

`PushMessage` pasa a tener un campo `type` que se lee de `data.type`, con tres valores: `reminder`, `info` y `remindersChange`. Si el valor falta o es desconocido, se toma `info`. `reminderId` se lee de `reminder_id`.

`fromData` deja de exigir `id` cuando el tipo es `remindersChange`. Así el mensaje llega a `PushService`, que en lugar de mostrarlo o guardarlo en la bandeja llama a un callback `onRemindersChange` inyectado. En el arranque, ese callback se conecta a `syncReminders(remindersRepository)`.

- *Alternativa descartada:* filtrar `reminders_change` en `push_messaging.dart`, antes de construir `PushMessage`. Esconde la regla en el adaptador de Firebase y queda fuera del alcance de los tests de `PushService`.

### 4. Push silencioso en background

`pushBackgroundHandler` revisa primero `data.type`.
- Si es `reminders_change`, en las dos plataformas inicializa Firebase y `.env`, crea el repositorio y sincroniza.
- Para el resto de los tipos mantiene el comportamiento actual: informa delivered en Android y no hace nada en iOS.

En iOS se agrega `remote-notification` a `UIBackgroundModes` para que el sistema despierte la app. El push silencioso no tiene `mutable-content`, así que la Notification Service Extension no participa.

### 5. Sincronizar al volver a primer plano

Se agrega un `WidgetsBindingObserver` de alcance global, registrado junto al arranque de los recordatorios en `main.dart`, que llama a `syncReminders` en `AppLifecycleState.resumed`. Las llamadas que se solapan no repiten trabajo, porque `RemindersRepository.sync()` ya comparte la ejecución en curso (`_running`).

### 6. Edición: `update` en el repositorio y el asistente en modo edición

- `RemindersApi.update(phone, reminder)` envía el JSON de `create` con `action: update` y `version`, y devuelve el recordatorio junto con `changed`.
- `RemindersApiException` agrega un campo opcional `reminder` con el recordatorio que trae el cuerpo del 409.
- `RemindersSource.update(Reminder)` devuelve `ReminderChangeOutcome`, con un nuevo valor `modifiedElsewhere`:
  - 200: guarda la respuesta y devuelve `done`.
  - 409 `conflict` con `reminder`: guarda ese recordatorio y devuelve `modifiedElsewhere`. Si el 409 no trae `reminder`, sincroniza y devuelve `conflict`.
  - 409 `invalid_state` o 404 `reminder_not_found`: sincroniza y devuelve `stale`.
  - Sin red: devuelve `offline` sin tocar la copia local.
- `ReminderWizardPage` recibe un `Reminder? initial`. Con un valor:
  - Precarga categoría, tipo, título, comentario, fecha, hora y días, y usa el `uuid` y la `version` del recordatorio.
  - Abre en el paso 1, con las respuestas actuales marcadas, y el beneficiario avanza con Siguiente como al crear. Se descartó abrir directo en el resumen: en la prueba con el usuario resultó confuso llegar al paso final sin haber pasado por los anteriores.
  - El botón principal dice «Guardar cambios» y llama a `source.update`.
  - El estado, el origen y el `serverId` se copian sin cambios.
  - Si el resultado es `offline` o `failed`, el asistente se queda en el resumen con el mensaje de error, para que el beneficiario pueda reintentar.
- `RemindersPage` agrega la acción «Editar» solo para los recordatorios con `sync == synced`.

- *Alternativa descartada:* una pantalla de edición con todos los campos en un formulario. Contradice la regla de una pregunta por pantalla del asistente y duplica la validación.
- *Alternativa descartada:* no enviar `version`. Un cambio hecho en la ficha se pisaría sin aviso.

## Risks / Trade-offs

- [iOS limita o no entrega los push silenciosos, sobre todo si el beneficiario cerró la app deslizándola] → La sincronización al volver a primer plano cubre ese caso. El push silencioso es solo una mejora.
- [El handler de background en Android puede ejecutarse en un isolate sin la base abierta] → Se crea el repositorio igual que en el callback de WorkManager, que ya funciona en background.
- [El asistente crece con el modo edición: hoy tiene 958 líneas] → Se mantiene un solo flujo con `initial` opcional. No se divide en otra pantalla.
- [AMAIA todavía no envía los push reales] → La tarea 2 se verifica con tests y con un envío manual desde la consola de Firebase con el payload del documento v2.

## Migration Plan

1. Tarea 1 (contrato en inglés): se puede publicar sola. Los pendientes locales se suben con los nombres nuevos sin migrar la base.
2. Tarea 2 (push): tiene que estar publicada antes de que AMAIA active el envío real.
3. Tarea 3 (edición): independiente, después de la 1.
4. Al publicar, avisar a AMAIA la fecha para que acuerden retirar los nombres en español.

No hay rollback de datos: la base local no cambia.
