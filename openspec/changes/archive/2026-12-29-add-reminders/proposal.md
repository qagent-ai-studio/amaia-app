# Proposal

## Why

AMAIA ya tiene en producción el servicio de recordatorios: guarda los recordatorios del beneficiario y envía la push cuando corresponde. La app todavía no puede crearlos ni consultarlos. Tampoco puede pausarlos, ni ver los que un administrador creó en la ficha. Además, la navegación debe reorganizarse para que recordatorios y notificaciones convivan en una sola sección, **Alertas**.

## What Changes

- Renombrar los destinos de la navegación principal a **Ayuda**, **Info**, **Ajustes** y **Alertas**. El renombre de las tres primeras etiquetas ya se aplicó en `lib/pages/home_page.dart`. Este cambio lo deja registrado en la especificación.
- Convertir **Alertas** en una sección con dos pestañas:
  - **Mis recordatorios**: se abre por defecto.
  - **Notificaciones**: la bandeja actual.
  El contador de no leídas queda en el destino Alertas.
- Agregar la pestaña **Mis recordatorios**. Separa las citas de una sola vez de los recordatorios que se repiten, y muestra el estado activo o pausado de cada uno.
- Agregar el asistente para crear un recordatorio. Va paso a paso: categoría, título, fecha u hora, días y confirmación. Sigue el flujo del mockup de referencia, pero con el diseño visual de la app: colores, tipografía, componentes y reglas de accesibilidad ya vigentes.
- Permitir **pausar**, **reanudar** y **borrar** un recordatorio. Borrar pide confirmación.
- Sincronizar con AMAIA, que es la fuente de verdad:
  - Cuándo pedir la lista: al abrir la app, después de validar el teléfono y después de cada Alive.
  - Qué se guarda en el teléfono: una copia local.
  - Sin conexión: los recordatorios creados quedan en una cola para subirse después.
- Reconocer como recordatorio la push que trae `recordatorio_id` en sus datos.

### Fuera de alcance

- **Editar un recordatorio.** AMAIA no ofrece la acción de actualizar. Para cambiar uno, la persona lo borra y crea otro.
- **El envío del aviso y su repetición.** Los hace AMAIA por push. La app no programa alarmas locales.
- **El botón A+ del mockup.** El tamaño del texto sigue la escala del sistema, como exige la especificación de accesibilidad.

## Capabilities

### New Capabilities

- `reminders`: Recordatorios del beneficiario. Cubre crear, listar, pausar, reanudar y borrar contra AMAIA, la copia local, la cola sin conexión y la identificación de la push de recordatorio.
- `main-navigation`: Destinos de la navegación principal y la sección Alertas con sus dos pestañas.

### Modified Capabilities

Ninguna. `notification-inbox` todavía no está archivada en `openspec/specs/`, y su comportamiento no cambia: la bandeja se sigue abriendo desde la navegación (ahora Alertas → Notificaciones) y al tocar una notificación.

## Impact

- **Código:**
  - `lib/pages/home_page.dart`
  - Una página nueva de Alertas con pestañas, que reutiliza `InboxPage`.
  - Páginas nuevas de Mis recordatorios y del asistente.
  - Un cliente HTTP y un repositorio de recordatorios.
  - Una tabla nueva en `lib/db/database_helper.dart`.
  - `PushMessage`, para leer `recordatorio_id`.
  - El flujo del Alive en `lib/main.dart` y `lib/workmanagers/callback_dispatcher.dart`, para disparar la sincronización.
- **Configuración:** una variable nueva, `URL_REMINDERS`, en `.env`, con `https://www.mistatas.cl/api/recordatorios-app.php`.
- **API externa:** el contrato de AMAIA del 21-11-2026 queda transcrito en `design.md`. La carpeta `recordatorios/` de la raíz es solo una referencia y se eliminará.
- **Pruebas:** tests unitarios del cliente y de la sincronización, y tests de widgets y de accesibilidad de las pantallas nuevas.
