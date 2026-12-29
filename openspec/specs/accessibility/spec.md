# accessibility Specification

## Purpose
Define los ajustes de accesibilidad de la app: información semántica, escalado de texto, tamaños base y contraste, y la operabilidad verificada con TalkBack en Android y VoiceOver en iOS.

## Requirements

### Requirement: Semantic labels
La app SHALL exponer en el árbol semántico una etiqueta descriptiva en español para cada botón y elemento interactivo de sus pantallas, incluidos los que solo muestran un ícono.

#### Scenario: Botón que solo muestra un ícono
- **WHEN** una pantalla muestra un botón sin texto visible
- **THEN** el árbol semántico expone para ese botón una etiqueta que describe su acción

#### Scenario: Fila interactiva con varios textos
- **WHEN** una pantalla muestra una fila tocable con título y detalle
- **THEN** el árbol semántico la expone como un solo elemento interactivo cuya etiqueta incluye esos textos

#### Scenario: Comprobación automática de etiquetas
- **WHEN** se evalúa cada pantalla con la guía de etiquetado de elementos tocables
- **THEN** la evaluación no reporta elementos tocables sin etiqueta

### Requirement: Decorative elements
La app SHALL excluir del árbol semántico las imágenes e íconos que no aportan información ni acción.

#### Scenario: Logo de la pantalla
- **WHEN** una pantalla muestra el logo como elemento decorativo
- **THEN** el árbol semántico no expone un nodo para ese logo

### Requirement: Reading order
La app SHALL definir en el árbol semántico un orden de lectura que siga la jerarquía de cada pantalla: encabezado, contenido, acciones y navegación inferior.

#### Scenario: Pantalla con navegación inferior
- **WHEN** se recorre el árbol semántico de una pantalla con navegación inferior
- **THEN** los destinos de navegación aparecen después del contenido de la pantalla

#### Scenario: Diálogo abierto
- **WHEN** un diálogo está abierto
- **THEN** el árbol semántico no expone como accesibles los elementos de la pantalla que quedan detrás

### Requirement: Emergency button priority
La pantalla de ayuda SHALL ubicar el botón de emergencia como primer elemento del orden de lectura, sin cambiar su posición visual.

#### Scenario: Apertura de la pantalla de ayuda
- **WHEN** se recorre el árbol semántico de la pantalla de ayuda
- **THEN** el botón de emergencia aparece antes que el logo, el saludo y los textos

### Requirement: Emergency button label
El botón de emergencia SHALL exponer una etiqueta que describa su acción completa y, durante el proceso, una etiqueta que describa que la acción está en curso.

#### Scenario: Botón disponible
- **WHEN** el botón de emergencia está disponible
- **THEN** su etiqueta semántica es "SOS. Envía un SMS de ayuda y llama a la central"

#### Scenario: Acción en curso
- **WHEN** la app está enviando el SMS o iniciando la llamada
- **THEN** su etiqueta semántica es "Enviando SMS de ayuda y llamando a la central" y el botón se expone como deshabilitado

### Requirement: Text scaling
La app SHALL seguir el tamaño de texto configurado en el teléfono hasta una escala de 200 %. Por encima de esa escala, SHALL mostrar el texto a 200 %.

#### Scenario: Escala dentro del límite
- **WHEN** el teléfono está configurado a 150 %
- **THEN** el texto de la app se muestra a 150 % de su tamaño base

#### Scenario: Escala sobre el límite
- **WHEN** el teléfono está configurado a 300 %
- **THEN** el texto de la app se muestra a 200 % de su tamaño base

### Requirement: Content at maximum text scale
Cada pantalla SHALL mantener su contenido y sus acciones disponibles a 200 % de escala, sin desbordes ni texto cortado. Los valores en formato monoespaciado y los registros MAY desplazarse horizontalmente.

#### Scenario: Pantalla a escala máxima
- **WHEN** una pantalla se muestra a 200 % en un teléfono de 360 x 640 dp
- **THEN** no se producen desbordes y todo su contenido es alcanzable mediante desplazamiento

#### Scenario: Valor monoespaciado largo
- **WHEN** un valor monoespaciado, como una dirección MAC, no cabe en el ancho disponible a 200 %
- **THEN** el valor completo es alcanzable mediante desplazamiento horizontal

### Requirement: Paragraph alignment at large text scale
La app SHALL mostrar alineados al inicio los párrafos que justifica a escala normal cuando la escala del texto sea de 130 % o más, para evitar separaciones amplias entre palabras.

#### Scenario: Escala normal
- **WHEN** el teléfono está configurado a 100 %
- **THEN** esos párrafos se muestran justificados

#### Scenario: Escala grande
- **WHEN** el teléfono está configurado a 130 % o más
- **THEN** esos párrafos se muestran alineados al inicio

### Requirement: Dialog action layout
Los diálogos de la app SHALL mostrar sus botones de acción apilados y centrados, con la acción principal arriba y el texto de cada botón centrado.

#### Scenario: Diálogo con dos acciones
- **WHEN** un diálogo muestra una acción principal y una secundaria
- **THEN** la acción principal aparece sobre la secundaria y ambas quedan centradas horizontalmente en el diálogo

### Requirement: Emergency button at maximum text scale
El botón de emergencia SHALL seguir visible, tocable y con su texto completo dentro de su forma a cualquier escala configurada, aunque su texto interno tenga un límite de escala propio.

#### Scenario: Botón a escala máxima
- **WHEN** la pantalla de ayuda se muestra a 200 % en un teléfono de 360 x 640 dp
- **THEN** el botón de emergencia es visible sin desplazamiento, responde al toque y su texto no se corta ni se desborda

### Requirement: Base text sizes
La app SHALL usar un tamaño base de al menos 16 sp para el texto de cuerpo y de al menos 14 sp para el texto secundario, antes de aplicar la escala del teléfono.

#### Scenario: Texto de cuerpo
- **WHEN** una pantalla muestra texto de cuerpo a escala de 100 %
- **THEN** ese texto tiene un tamaño de al menos 16 sp

#### Scenario: Texto secundario
- **WHEN** una pantalla muestra texto secundario, como una descripción, una fecha o un valor técnico, a escala de 100 %
- **THEN** ese texto tiene un tamaño de al menos 14 sp

### Requirement: Color contrast
La app SHALL mantener un contraste mínimo de 4,5:1, calculado según la fórmula de WCAG, entre el texto o los íconos informativos y su fondo, incluido el texto grande. Quedan exentos los logos y los controles deshabilitados.

#### Scenario: Texto sobre fondo claro u oscuro
- **WHEN** una pantalla o un diálogo muestra texto sobre cualquiera de los fondos de la app
- **THEN** el contraste entre ese texto y su fondo es de al menos 4,5:1

#### Scenario: Botón de emergencia con degradado
- **WHEN** se muestra el texto o el ícono del botón de emergencia
- **THEN** el contraste es de al menos 4,5:1 frente a todos los colores de su degradado

#### Scenario: Mensajes de estado
- **WHEN** la app muestra un mensaje de éxito, error o advertencia
- **THEN** el contraste entre el mensaje y su fondo es de al menos 4,5:1

#### Scenario: Control deshabilitado
- **WHEN** un control se muestra deshabilitado
- **THEN** queda exento del contraste mínimo

### Requirement: Screen reader operation
La app SHALL ser operable con TalkBack en Android y VoiceOver en iOS: cada elemento interactivo recibe el foco del lector, se anuncia con su etiqueta y se activa con el doble toque.

#### Scenario: Recorrido secuencial
- **WHEN** se recorre una pantalla con el lector de pantalla
- **THEN** cada elemento interactivo recibe el foco en el orden de lectura y anuncia su etiqueta

#### Scenario: Activación con el lector
- **WHEN** el foco está en un elemento interactivo y se hace doble toque
- **THEN** se ejecuta la misma acción que un toque directo

#### Scenario: Elementos decorativos
- **WHEN** el lector recorre una pantalla
- **THEN** no se detiene en el logo ni en las imágenes decorativas

### Requirement: Screen reader announcements
La app SHALL anunciar con TalkBack y VoiceOver los cambios de estado que no dependen de mover el foco: la emergencia en curso, los mensajes de éxito o error y la apertura de diálogos.

#### Scenario: Emergencia en curso
- **WHEN** se activa el botón de emergencia
- **THEN** el lector anuncia que se está enviando el SMS y llamando a la central

#### Scenario: Mensaje de estado
- **WHEN** aparece un mensaje de éxito o error
- **THEN** el lector lo anuncia sin que el usuario cambie el foco

#### Scenario: Diálogo abierto
- **WHEN** se abre un diálogo
- **THEN** el lector anuncia su título y sus acciones, y no expone los elementos del fondo

### Requirement: Screen reader verification
La app SHALL verificarse con TalkBack y VoiceOver en dispositivo real, pantalla por pantalla y a 100 % y 200 % de escala de texto. Los fallos encontrados SHALL corregirse y volverse a probar antes de la entrega.

#### Scenario: Matriz de verificación
- **WHEN** se completa la verificación
- **THEN** existe un registro con la versión de Android, la de iOS, la de cada lector y el resultado por pantalla

#### Scenario: Fallo detectado
- **WHEN** un elemento no se anuncia, no recibe el foco o no se activa
- **THEN** se corrige y se repite la prueba en esa pantalla y en ese lector

#### Scenario: Escala máxima
- **WHEN** se verifica a 200 % de escala
- **THEN** cada pantalla sigue siendo operable con el lector y ningún control pierde su etiqueta
