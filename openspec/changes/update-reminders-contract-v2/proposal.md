# Proposal

## Why

AMAIA publicó la versión 2 del contrato de recordatorios (`recordatorios/Payload de recordatorios App v2.html`, 23-11-2026). Ahora todos los atributos y valores fijos que se intercambian con la App van en inglés. Cada push trae `data.type` y usa `reminder_id`. Además, AMAIA documenta la acción `update` para editar un recordatorio.

La App todavía habla el contrato en español, que AMAIA acepta solo de forma temporal. El push es el punto más urgente porque no tiene compatibilidad con los nombres antiguos. Con el payload nuevo, la App clasificaría cada recordatorio como `info` y descartaría el push silencioso `reminders_change`.

## What Changes

El cambio se divide en tres bloques independientes que se pueden entregar por separado.

1. **Migración del contrato a inglés.**
   - Las peticiones usan `action` con los valores `create`, `list`, `pause`, `resume` y `delete`, más los campos `category`, `recurrence`, `title`, `time`, `date`, `days` y `comment`.
   - Valores en inglés: `medical/medication/other`, `once/weekly` y `mon…sun`.
   - Las respuestas se leen con `saved`, `duplicate`, `reminder(s)`, `state` (`active/paused/deleted/completed`), `origin`, `updated_at` y `errors`.
   - Códigos de error: `conflict`, `already_passed`, `invalid_state` y `reminder_not_found`.
   - **BREAKING** respecto al contrato anterior. Todas las peticiones cambian a la vez, porque AMAIA responde en el idioma de la petición.
2. **Push con `data.type` y sincronización.**
   - La App clasifica cada push según `data.type` (`reminder`, `info` o `reminders_change`) y lee `reminder_id` en lugar de `recordatorio_id`.
   - El push silencioso `reminders_change` dispara la sincronización de la lista, con la App en primer plano y en background.
   - La App también sincroniza cada vez que vuelve a primer plano.
3. **Edición de recordatorios.**
   - Se agrega `update` con el recordatorio completo y su `version`.
   - Si AMAIA responde 409 `conflict`, la App reemplaza la copia local con el `reminder` que trae la respuesta y avisa al beneficiario.
   - Si responde 409 `invalid_state`, sincroniza y explica que el recordatorio ya no existe.
   - El asistente de creación se reutiliza en modo edición.

### Fuera de alcance

- El token firmado que AMAIA exigirá más adelante. La identificación sigue siendo solo por teléfono.
- Activar el envío real de los push en AMAIA y cargar la clave APNs en Firebase. Lo hace AMAIA cuando la App 2.2.0 esté lista para probar.
- Editar sin conexión. Igual que pausar y borrar, editar requiere conexión.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `reminders`: agrega el contrato en inglés, la clasificación del push por `data.type`, la sincronización por push silencioso y al volver a primer plano, y la edición. Todavía no existe en `openspec/specs/` porque `add-reminders` no está archivada. Por eso el delta se escribe como requisitos agregados, y reemplaza a «Reminder push identification» de `add-reminders`, que exige leer `recordatorio_id`. También revierte el punto «Editar un recordatorio» que `add-reminders` dejó fuera de alcance.

## Impact

- `lib/services/reminders/reminder.dart`: se traducen los valores al hablar con la API. La base local conserva sus valores.
- `lib/services/reminders/reminders_api.dart` y `reminders_repository.dart`: nombres nuevos, acción `update` y el recordatorio que viene en el 409.
- `lib/services/push/push_message.dart`, `push_messaging.dart`, `push_service.dart` y `push_bootstrap.dart`: `data.type` y el manejo de `reminders_change`.
- `lib/main.dart` y el arranque: sincronizar al volver a primer plano.
- `lib/pages/reminders/reminder_wizard_page.dart` y `reminders_page.dart`: el modo edición.
- Tests en `test/reminders/` y `test/push/`.
- No hay cambios de dependencias ni de base de datos.
