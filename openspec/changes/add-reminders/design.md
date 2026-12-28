# Design

## Context

- **Contrato de AMAIA.** Existe un servicio único, `POST`, que recibe el campo `accion` en el cuerpo JSON. Está transcrito en el Anexo, que es la referencia vigente porque la carpeta `recordatorios/` se eliminará.
- **Quién avisa.** AMAIA envía el aviso de cada recordatorio por push, con `recordatorio_id` en los datos, y lo repite hasta que se lee. Eso ya lo cubre `add-push-notifications`.
- **Clientes HTTP.** La app ya tiene un cliente para push (`PushApi`). Su patrón sirve de modelo: URL en `.env`, `http.Client` inyectable y excepción propia.
- **Base local.** Hay una base sqflite en `lib/db/database_helper.dart`, hoy en la versión 5, con migraciones en `onUpgrade`. El teléfono validado se lee desde las preferencias, como hace `PushPreferences.phone()`.
- **Alive.** Se envía desde `checkAlive()` en `lib/main.dart` y desde el callback de WorkManager en segundo plano.
- **Navegación.** `HomeShell` tiene cuatro destinos y el índice 3 abre `InboxPage`. Cuando llega una notificación tocada, `openedNotification` hace que la app cambie al índice 3.
- **Diseño visual.** Está definido en `AppColors`, `AppTextStyles` y `AppTheme`, con fondo `pageGradient`, encabezado `heading` y tarjetas como las de `InboxPage`. La especificación de accesibilidad fija la escala de texto del sistema, el contraste mínimo y el orden de lectura.

## Goals / Non-Goals

**Goals:**
- Que la lista de recordatorios funcione igual con conexión y sin ella. Con conexión, AMAIA es la fuente. Sin conexión, se usa la copia local.
- Que el asistente siga el flujo del mockup con los componentes y los estilos de la app.

**Non-Goals:**
- Alarmas locales en el teléfono.
- Una cola sin conexión para pausar, reanudar y borrar.
- Editar un recordatorio.

## Decisions

### 1. Los avisos los envía AMAIA por push, no alarmas locales
La app solo administra los recordatorios. Programar también alarmas locales duplicaría los avisos que AMAIA ya repite, y obligaría a resolver Doze en Android y el límite de 64 notificaciones pendientes en iOS.

- **Alternativa descartada:** combinar alarmas locales con push. Tiene riesgo de avisos dobles y la lógica es más compleja.
- **Costo:** sin conexión el aviso no llega. Se acepta porque la app ya depende de la red para su función principal.

### 2. Cliente `RemindersApi` y repositorio `RemindersRepository`
**`RemindersApi`** sigue el patrón de `PushApi`:
- La URL sale de `URL_REMINDERS`, con el dominio `www`.
- Tiene un método por acción.
- Traduce las respuestas a `RemindersApiException`, con el código HTTP y `error`, o con el mapa `errores` cuando la respuesta es 422.

**`RemindersRepository`** orquesta todo y expone un `ValueListenable` con la lista para la UI. Se encarga de:
- La copia local.
- La cola de pendientes.
- La sincronización.

La UI no habla con la API directamente.

### 3. Tabla `reminders` en la base existente (versión 6)
**Columnas:**
- `uuid` (clave primaria) y `server_id` (puede ser nulo).
- `categoria`, `tipo`, `titulo` y `comentario`.
- `fecha` y `hora`.
- `dias`: texto con los días separados por comas.
- `estado`, `origen` y `version`.
- `sync`, con tres valores:
  - `synced`: guardado en AMAIA.
  - `pending`: creado sin conexión.
  - `rejected`: AMAIA respondió 422, 409 `uuid_en_uso` o 404 `telefono_no_habilitado`.

**Migración:** `onUpgrade` crea la tabla, y `onCreate` también la crea en las instalaciones nuevas.

**Alternativa descartada:** `shared_preferences` con JSON. No permite consultas ni actualizaciones parciales confiables.

### 4. Reglas de sincronización
La sincronización corre al abrir la app, después de validar el teléfono y después de cada Alive exitoso, en primer plano y en segundo plano. Tiene dos pasos:

1. **Reenviar los pendientes.** Se reenvía cada recordatorio `pending` con `accion: crear` y el mismo `uuid`. Según la respuesta:
   - 200 con `guardado: true`: pasa a `synced` y se guardan los datos que devuelve AMAIA. Así se toma el título con «Tomar» antepuesto.
   - 422 o 409 `uuid_en_uso`: pasa a `rejected`.
   - Error de red o 500: sigue `pending`.
2. **Reemplazar la copia local.** Se pide `listar` y la copia local se reemplaza así:
   - Se insertan o actualizan todos los recordatorios que vienen en la lista.
   - Se borran los `synced` que no vienen.
   - Los `pending` y `rejected` no se tocan.

Un candado en memoria evita que dos sincronizaciones corran a la vez dentro del mismo isolate. El isolate de segundo plano escribe en la misma base. Como las escrituras usan el `uuid` como clave y los datos de AMAIA, una carrera solo puede dejar la lista desactualizada hasta la siguiente sincronización.

### 5. Crear: optimista con cola
Al confirmar el asistente, el recordatorio se guarda localmente como `pending` y se intenta subir de inmediato:
- Si AMAIA responde `guardado: true`, el asistente muestra «Guardado».
- Si no hay red, muestra «Guardado en el teléfono, se enviará cuando haya conexión».

El `uuid` es un UUID v4 generado con `Random.secure()`, sin agregar dependencias.

### 6. Pausar, reanudar y borrar: solo con conexión
Se llama a la API y la copia local se actualiza con el recordatorio que devuelve AMAIA. Cómo se trata cada respuesta:
- **Error de red:** se muestra un aviso y no cambia nada.
- **409 `conflicto`:** se sincroniza y se informa.
- **409 `ya_paso`:** se muestra un mensaje específico.
- **409 `estado_invalido` o 404 `recordatorio_no_encontrado`:** se sincroniza, porque la copia local estaba desactualizada.
- **Borrar un `pending` o un `rejected`:** solo se borra localmente, porque AMAIA no lo conoce.

**Alternativa descartada:** una cola para estas acciones. Sería posible porque las acciones son idempotentes, pero mostraría un estado que AMAIA todavía no confirmó, y en un recordatorio de medicamento el beneficiario podría creer que lo pausó cuando no fue así.

### 7. Alertas como página con `TabBar`
`AlertsPage` reemplaza a `InboxPage` en el índice 3 de `HomeShell`. Tiene dos partes:
- Un encabezado «Alertas» con el estilo `heading` sobre `pageGradient`.
- Un `TabBar` con dos pestañas:
  - **Mis recordatorios**: es la inicial.
  - **Notificaciones**: muestra `InboxPage` embebida, sin su propio fondo.

Cuando cambia `openedNotification`, `HomeShell` abre Alertas y `AlertsPage` cambia a la pestaña Notificaciones. El contador de no leídas sigue usando `unreadCount`, en el destino de la barra y en la pestaña.

### 8. El mockup se adapta al diseño de la app
Del mockup se toma el flujo y los textos. Los estilos salen del sistema de la app:

| Mockup | App |
|---|---|
| Emojis de categoría (🩺 💊 📌) | Íconos Material: `medical_services`, `medication`, `push_pin` |
| Botones de 66–74 px | Botones de ancho completo con alto mínimo de 56 y el estilo de `AppTheme`, fijos abajo |
| Calendario propio | Un `CalendarDatePicker` con `firstDate` en hoy y `lastDate` en hoy + 2 años, más los atajos Hoy y Mañana |
| Selector de hora ▲▼ | Se conserva el concepto: botones con `tooltip` para subir y bajar la hora y los minutos de 5 en 5, y horas rápidas |
| Botón A+ | Se elimina: manda la escala de texto del sistema |
| «Paso X de N» | Texto y `LinearProgressIndicator` con etiqueta semántica |

Los colores salen de `AppColors`:
- `info` para lo recurrente.
- `accent` para las citas.
- `warning` con `warningTint` para «Pausado» y «Pendiente».
- `danger` para borrar.

Si aparece un par de colores nuevo, se agrega a `AppColors.pairs` para que lo cubra el test de contraste.

### 9. Identificación de la push de recordatorio
`PushMessage` agrega `reminderId`, que se lee de `data['recordatorio_id']`. Si viene, el tipo es `reminder`. Así la push en vivo usa el mismo criterio que la bandeja, que ya recibe `type` desde AMAIA.

## Risks / Trade-offs

- **[Riesgo]** AMAIA no envía `recordatorio_id` en la push. → **Mitigación:** se confirma con AMAIA antes de implementar el grupo 6. Si no lo envía, la push sigue funcionando como notificación informativa.
- **[Riesgo]** La sincronización en segundo plano y la de primer plano escriben a la vez. → **Mitigación:** las escrituras se hacen por `uuid` y con transacciones. En el peor caso, la lista queda desactualizada hasta la siguiente sincronización.
- **[Riesgo]** Un recordatorio `pending` cuya fecha pasa antes de subirse. → **Mitigación:** AMAIA responde 422, el recordatorio queda `rejected` y la UI ofrece borrarlo.
- **[Trade-off]** Pausar sin conexión no funciona. → Es preferible a mostrar un estado que AMAIA no confirmó.

## Migration Plan

1. Subir la base a la versión 6 con la tabla `reminders`. Es aditivo y no toca las tablas existentes.
2. Agregar `URL_REMINDERS` al `.env` de cada ambiente antes de publicar.
3. Rollback: revertir el código. La tabla queda sin uso y no afecta a versiones anteriores.

## Anexo: contrato de AMAIA (versión del 21-11-2026)

`POST https://www.mistatas.cl/api/recordatorios-app.php` con `Content-Type: application/json`.

- Sin `www` el servidor responde 301 y el POST se pierde.
- El teléfono va siempre en el cuerpo, nunca en la URL.
- No se envía ningún id de usuario ni zona horaria. Todo se interpreta en hora de Chile (`America/Santiago`).

| `accion` | Campos | Efecto |
|---|---|---|
| `crear` (por omisión) | `phone`, `uuid`, datos | Guarda uno nuevo. Si se repite el `uuid`, responde 200 con `repetido: true` |
| `listar` | `phone` | Devuelve `recordatorios: [...]`: los vigentes, sin borrados ni únicos ya avisados |
| `pausar` | `phone`, `uuid` | `estado: pausado` |
| `reanudar` | `phone`, `uuid` | `estado: activo`, desde el próximo horario |
| `borrar` | `phone`, `uuid` | `estado: borrado`. En un único ya avisado, responde `cumplido` |

Pausar, reanudar y borrar son idempotentes: repetir la misma acción responde 200.

**Datos para crear:**

| Campo | Cuándo | Formato |
|---|---|---|
| `phone` | Siempre | `+56912345678`, el mismo del Alive |
| `uuid` | Siempre | 36 caracteres, generado en el teléfono |
| `categoria` | Siempre | `medico`, `medicamento` u `otro` |
| `tipo` | Siempre | `unico` o `recurrente` |
| `titulo` | Siempre | Hasta 120 caracteres, sin saltos de línea. En `medicamento`, AMAIA antepone «Tomar» si falta |
| `hora` | Siempre | `HH:MM` en 24 horas, con minutos de 5 en 5 |
| `fecha` | Solo en `unico` | `AAAA-MM-DD`. Debe ser futura y estar como máximo a 2 años |
| `dias` | Solo en `recurrente` | Al menos uno de: `lun`, `mar`, `mie`, `jue`, `vie`, `sab`, `dom` |
| `comentario` | Opcional | Hasta 500 caracteres. Solo se guarda en `unico` |

**Respuesta de crear** (200):

```json
{ "status": "ok", "guardado": true, "repetido": false, "recordatorio": {
  "id": 188, "uuid": "…", "categoria": "medicamento", "tipo": "recurrente",
  "titulo": "Tomar Losartán", "comentario": null, "fecha": null, "hora": "08:00",
  "dias": ["lun","mie","vie"], "estado": "activo", "origen": "app",
  "version": 1, "actualizado_at": "2026-11-21 10:07:00" } }
```

Cada elemento de `listar` y la respuesta de pausar, reanudar y borrar traen el mismo objeto `recordatorio`:
- `id` es el `recordatorio_id` de la push.
- `origen` es `app` o `web`.
- `version` sube en 1 con cada cambio.

**Errores:**

| Código | `error` | Cuándo |
|---|---|---|
| 400 | `json_invalido` | El cuerpo no es un objeto JSON en UTF-8 |
| 404 | `telefono_no_habilitado` | El teléfono no es de un beneficiario activo con App |
| 404 | `recordatorio_no_encontrado` | El `uuid` no existe para ese teléfono |
| 405 | `metodo_no_permitido` | Se usó un método distinto de POST |
| 409 | `uuid_en_uso` | Al crear, el `uuid` pertenece a otro beneficiario |
| 409 | `estado_invalido` | Se intentó pausar o reanudar uno borrado o cumplido |
| 409 | `ya_paso` | Se intentó reanudar un único cuya fecha ya pasó |
| 409 | `conflicto` | Cambió en la ficha en el mismo instante: hay que listar y reintentar |
| 413 | `cuerpo_muy_grande` | El cuerpo pesa más de 4 KB |
| 422 | `errores: {campo: motivo}` | Algún campo no cumple el formato |
| 500 | `error_interno` | Falla del servidor. Se puede reintentar con el mismo `uuid` |
