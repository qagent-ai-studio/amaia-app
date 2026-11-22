# Tasks

## 1. Navegación y sección Alertas

- [x] 1.1 Renombrar las etiquetas de la barra a Ayuda, Info, Ajustes y Alertas, y ajustar `test/accessibility/general_pages_test.dart` y `test/push/inbox_page_test.dart`. Verificar con `flutter test test/push test/accessibility` en verde
- [x] 1.2 Crear `AlertsPage`. Debe tener el encabezado «Alertas» sobre `pageGradient` y un `TabBar` con dos pestañas: Mis recordatorios, que es la inicial y por ahora muestra un contenido provisional, y Notificaciones, que muestra `InboxPage` embebida. Usarla en el índice 3 de `HomeShell`. Verificar con tests de widgets que Alertas abre en Mis recordatorios y que la pestaña Notificaciones muestra la bandeja
- [x] 1.3 Mostrar el contador de no leídas en el destino Alertas y en la pestaña Notificaciones, y abrir la pestaña Notificaciones cuando cambia `openedNotification`. Verificar con tests de widgets el número visible, que el número desaparece cuando es 0 y que tocar una notificación abre la pestaña correcta
- [x] 1.4 Agregar tests de accesibilidad de `AlertsPage`: etiquetas, orden de lectura, contraste y escala máxima. Verificar con `flutter test test/accessibility`

## 2. Modelo y cliente HTTP

- [x] 2.1 Crear el modelo `Reminder` con `fromJson` y `toJson`, en el formato del contrato, y con `fromRow` y `toRow` para la base. Incluye las enumeraciones de categoría, tipo, estado, origen y sincronización. Verificar con tests unitarios de ida y vuelta para un único y para un recurrente
- [x] 2.2 Crear el generador de UUID v4 con `Random.secure()`. Verificar con un test el formato de 36 caracteres, la versión 4 y que no se repite en 1000 generaciones
- [x] 2.3 Crear `RemindersApi`, con la URL desde `URL_REMINDERS`, un `http.Client` inyectable y los métodos crear, listar, pausar, reanudar y borrar. Traducir los errores a `RemindersApiException` con el código, `error` y `errores`. Agregar `URL_REMINDERS` a `.env`. Verificar con tests unitarios el cuerpo de cada acción, las respuestas de éxito y cada error de la tabla del contrato

## 3. Copia local y sincronización

- [x] 3.1 Subir `DatabaseHelper` a la versión 6 con la tabla `reminders`, en `onCreate` y en `onUpgrade`. Verificar con `sqflite_common_ffi` la creación desde cero y la migración desde la versión 5
- [x] 3.2 Crear `RemindersRepository`, que expone la lista local, crea optimista en `pending` y sube de inmediato. Verificar con tests unitarios con API falsa los casos guardado, sin red (queda `pending`), 422 (queda `rejected`) y repetido
- [x] 3.3 Implementar la sincronización. Primero reintenta los pendientes. Después pide `listar`, inserta o actualiza lo que viene, borra los `synced` ausentes y conserva los `pending` y `rejected`. Debe tener un candado contra ejecuciones simultáneas. Verificar con tests unitarios cada regla del diseño
- [x] 3.4 Implementar pausar, reanudar y borrar solo con conexión, con el manejo de `conflicto`, `ya_paso`, `estado_invalido` y `recordatorio_no_encontrado`. El borrado de un `pending` o un `rejected` es solo local. Verificar con tests unitarios
- [ ] 3.5 Disparar la sincronización al abrir la app, después de validar el teléfono y después de cada Alive exitoso, en `lib/main.dart` y en el callback de WorkManager. Verificar con un test del callback con dependencias falsas, y en el dispositivo con logcat después de un Alive

## 4. Pestaña Mis recordatorios

- [x] 4.1 Crear la lista con los grupos Citas y fechas y Se repiten, con tarjetas de estilo `InboxPage`. Cada tarjeta lleva un ícono por categoría, el título, el horario, los días y los estados Pausado, Pendiente y No guardado con texto. La pestaña incluye el estado vacío, el botón fijo «Nuevo recordatorio» y el gesto de deslizar para actualizar. Verificar con tests de widgets
- [x] 4.2 Agregar a cada tarjeta las acciones pausar, reanudar y borrar. Borrar pide confirmación con `AppDialogActions`. Mostrar un aviso cuando no hay conexión o cuando falla. Verificar con tests de widgets con un repositorio falso
- [x] 4.3 Agregar tests de accesibilidad de la lista: el anuncio de título, horario, estado y acciones, el contraste y la escala máxima. Agregar a `AppColors.pairs` cualquier par de colores nuevo. Verificar con `flutter test test/accessibility`

## 5. Asistente de creación

- [x] 5.1 Crear la estructura del asistente: una pregunta por pantalla, «Paso X de N» con barra de progreso, Volver sin perder respuestas y el botón Siguiente fijo abajo. Verificar con tests de widgets de navegación entre pasos
- [x] 5.2 Crear los pasos de categoría, título, comentario y tipo. El tipo solo aparece en «Otra cosa». El título tiene un máximo de 120 caracteres en una línea y el comentario de 500. Verificar con tests de widgets el flujo de cada categoría y que no se puede avanzar con el título vacío
- [x] 5.3 Crear el paso de fecha, con los atajos Hoy y Mañana y un calendario limitado de hoy a 2 años, y el paso de hora, con botones para subir y bajar la hora y los minutos de 5 en 5 y horas rápidas. Rechazar una fecha y hora que ya pasaron. Verificar con tests de widgets
- [x] 5.4 Crear el paso de frecuencia, con las opciones todos los días o algunos días, y la elección de días con al menos uno. Verificar con tests de widgets
- [x] 5.5 Crear la pantalla de confirmación con el resumen y la pantalla de guardado con los mensajes «Guardado» y «Se enviará cuando haya conexión», más las acciones crear otro y volver a la lista. Mostrar el título que devuelve AMAIA. Verificar con tests de widgets con un repositorio falso
- [x] 5.6 Agregar tests de accesibilidad de cada paso: etiquetas de los botones de hora, anuncio del paso, contraste y escala máxima. Verificar con `flutter test test/accessibility`

## 6. Push de recordatorio

- [ ] 6.1 Confirmar con AMAIA que la push de recordatorio trae `recordatorio_id`, y si también trae `type: reminder`, en `data`
- [x] 6.2 Agregar `reminderId` a `PushMessage`, leído de `recordatorio_id`, y tratarlo como tipo `reminder`. Verificar con tests unitarios de `PushMessage.fromData` con y sin el campo

## 7. Verificación en dispositivo

- [ ] 7.1 En Android y en iOS contra producción, verificar estos casos:
  - Crear un recordatorio de cada categoría.
  - Pausar y reanudar.
  - Borrar.
  - Crear sin conexión y ver que se sube al recuperar la red.
  - Reinstalar y recuperar la lista.
  - Ver en la app un recordatorio creado en la ficha.
  - Recibir la push de un recordatorio.
- [x] 7.2 Ejecutar `flutter analyze` y `flutter test` completos sin errores

## Workflow follow-up

- Eliminar la carpeta `recordatorios/` de la raíz cuando el usuario lo indique. Su contenido quedó transcrito en el anexo de `design.md`.
