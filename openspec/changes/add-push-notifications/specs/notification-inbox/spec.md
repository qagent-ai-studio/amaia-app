# Spec Delta

## Purpose

Define la bandeja donde el beneficiario consulta las notificaciones que Amaia web le envió, sincronizada con Amaia web y disponible sin conexión.

## ADDED Requirements

### Requirement: Inbox access
La app SHALL ofrecer una bandeja de notificaciones accesible desde la navegación principal y al tocar una notificación.

#### Scenario: Acceso desde la navegación
- **WHEN** el beneficiario elige la bandeja en la navegación principal
- **THEN** la app muestra la bandeja

#### Scenario: Acceso desde una notificación
- **WHEN** el beneficiario toca una notificación de Amaia web
- **THEN** la app abre la bandeja con esa notificación visible

### Requirement: Server as source of truth
La bandeja SHALL mostrar las notificaciones que Amaia web tiene registradas para el teléfono del beneficiario, ordenadas de la más reciente a la más antigua. La app SHALL pedir por separado las no leídas y las leídas, hasta 30 de cada una.

#### Scenario: Apertura con conexión
- **WHEN** el beneficiario abre la bandeja con conexión
- **THEN** la app obtiene desde Amaia web las no leídas y las leídas, y muestra cada grupo ordenado por fecha descendente

#### Scenario: Más de 30 en un grupo
- **WHEN** Amaia web tiene 45 notificaciones leídas para el teléfono
- **THEN** la sección de leídas muestra las 30 más recientes

#### Scenario: Reinstalación
- **WHEN** el beneficiario reinstala la app y valida el mismo teléfono
- **THEN** la bandeja muestra las notificaciones anteriores que Amaia web conserva

### Requirement: Read and unread sections
La bandeja SHALL mostrar las notificaciones en una sola lista con dos secciones: arriba «No leídas», con la cantidad, y debajo «Leídas». Cada encabezado SHALL anunciarse como título a los lectores de pantalla.

#### Scenario: Ambas secciones
- **WHEN** hay 2 notificaciones no leídas y 1 leída
- **THEN** la bandeja muestra «No leídas (2)» con las dos, y debajo «Leídas» con la otra

#### Scenario: Sin no leídas
- **WHEN** todas las notificaciones están leídas
- **THEN** la bandeja muestra «No leídas (0)» con el texto «No tienes notificaciones nuevas.» y debajo la sección «Leídas»

#### Scenario: Sin leídas
- **WHEN** ninguna notificación está leída
- **THEN** la bandeja no muestra la sección «Leídas»

#### Scenario: Abrir una no leída
- **WHEN** el beneficiario abre una notificación no leída
- **THEN** la notificación pasa a la sección «Leídas» y la cantidad de no leídas baja en uno

### Requirement: Notification type
Cada notificación de la bandeja SHALL mostrar un ícono según su tipo: un calendario para los recordatorios y un ícono de información para el resto. Un tipo ausente o desconocido SHALL tratarse como información.

#### Scenario: Recordatorio
- **WHEN** Amaia web entrega una notificación con `type` igual a `reminder`
- **THEN** la bandeja la muestra con el ícono de calendario

#### Scenario: Otra notificación
- **WHEN** Amaia web entrega una notificación sin `type` o con otro valor
- **THEN** la bandeja la muestra con el ícono de información

### Requirement: Offline copy
La app SHALL conservar una copia local de la última lista obtenida y mostrarla cuando no haya conexión.

#### Scenario: Apertura sin conexión
- **WHEN** el beneficiario abre la bandeja sin conexión
- **THEN** la app muestra la última lista guardada e indica que puede no estar actualizada

#### Scenario: Sin copia y sin conexión
- **WHEN** el beneficiario abre la bandeja sin conexión y no existe una copia local
- **THEN** la app muestra un mensaje que indica que no hay conexión y permite reintentar

### Requirement: Notification detail
Cada elemento de la bandeja SHALL mostrar el título, el texto completo, la fecha y hora, y si fue leído.

#### Scenario: Elemento de la bandeja
- **WHEN** la bandeja muestra una notificación
- **THEN** se ven su título, su texto completo, su fecha y hora, y su estado de lectura

### Requirement: Read from inbox
Abrir una notificación no leída desde la bandeja SHALL marcarla como leída e informarlo a Amaia web.

#### Scenario: Notificación no leída
- **WHEN** el beneficiario abre en la bandeja una notificación no leída
- **THEN** la notificación se muestra como leída y la app informa a Amaia web su identificador como leído

### Requirement: Refresh
La bandeja SHALL permitir actualizar la lista manualmente y SHALL actualizarse al llegar una notificación con la bandeja abierta.

#### Scenario: Actualización manual
- **WHEN** el beneficiario pide actualizar la bandeja
- **THEN** la app vuelve a obtener la lista desde Amaia web

#### Scenario: Notificación con la bandeja abierta
- **WHEN** llega una notificación mientras la bandeja está abierta
- **THEN** la nueva notificación aparece en la lista sin que el beneficiario la actualice

### Requirement: Empty inbox
La bandeja SHALL mostrar un mensaje cuando no hay notificaciones.

#### Scenario: Sin notificaciones
- **WHEN** Amaia web no tiene notificaciones para el teléfono
- **THEN** la bandeja muestra un mensaje que indica que no hay notificaciones

### Requirement: Inbox accessibility
La bandeja SHALL cumplir los requisitos de la capacidad `accessibility`: etiquetas, orden de lectura, escalado hasta 200 %, tamaños base y contraste.

#### Scenario: Bandeja con lector de pantalla
- **WHEN** se recorre la bandeja con TalkBack o VoiceOver
- **THEN** cada notificación se anuncia como un solo elemento con su título, su texto, su fecha y su estado de lectura

#### Scenario: Bandeja a escala máxima
- **WHEN** la bandeja se muestra a 200 % en un teléfono de 360 x 640 dp
- **THEN** no se producen desbordes y todo su contenido es alcanzable mediante desplazamiento
