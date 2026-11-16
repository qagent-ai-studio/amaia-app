# Proposal

## Why

El Requerimiento 5 del cliente pide mejorar la accesibilidad de la app para personas con baja visión o que usan ayudas técnicas. Hoy el texto de SOS no alcanza el contraste mínimo (3,55 a 4,05 sobre 4,5:1), 50 de los 72 tamaños de letra definidos a mano están entre 11 y 15, y ningún elemento declara información semántica propia.

El cliente confirmó el 14 de noviembre de 2026 que la verificación con TalkBack y VoiceOver entra en esta cotización, así que el cambio ya no se limita a lo comprobable sin lectores de pantalla: la app debe resultar operable con ambos.

## What Changes

- Exponer etiquetas semánticas en los botones y elementos interactivos, y excluir del árbol semántico los elementos decorativos.
- Definir el orden de lectura en el árbol semántico de cada pantalla.
- Dar prioridad al botón de emergencia en ese orden, con una etiqueta que describa lo que hace: enviar un SMS de ayuda y llamar a la central.
- Respetar el tamaño de texto configurado en el teléfono hasta 200 %, sin pérdida de contenido.
- Aumentar los tamaños base: 16 sp para el texto de cuerpo y 14 sp como mínimo para el texto secundario.
- Garantizar un contraste mínimo de 4,5:1 para el texto y los íconos informativos, según el criterio de WCAG AA, incluido el botón de emergencia.
- Justificar los párrafos largos solo a escala normal; desde 130 % se alinean al inicio.
- Mostrar las acciones de los diálogos apiladas y centradas, con la acción principal arriba.
- Operar con TalkBack en Android y VoiceOver en iOS: cada elemento interactivo recibe el foco, se anuncia con su etiqueta y se activa con el doble toque.
- Anunciar con ambos lectores los cambios de estado que no dependen de mover el foco: la emergencia en curso, los mensajes de éxito o error y la apertura de diálogos.
- Verificar manualmente ambos lectores en dispositivo real, pantalla por pantalla, a 100 % y 200 %, y corregir los fallos encontrados.
- Entregar el registro de la verificación con las versiones de Android, iOS, TalkBack y VoiceOver.
- Aplicar lo anterior a toda la app, incluidas las pantallas de `lib/pages/ble_button`.

### Fuera de alcance

- Otras ayudas técnicas —switch access, lupa, subtítulos—, lectores de escritorio y navegación por teclado externo.
- Garantía en versiones de Android o iOS distintas de las verificadas.
- Activación de emergencia por comandos de voz o por asistentes como Siri o Google, que corresponde a una cotización separada.
- Certificación o cumplimiento integral de WCAG. De ese estándar solo se adopta el criterio de contraste.
- Corrección del falso éxito en el envío de SMS, que requiere su propio cambio.

## Capabilities

### New Capabilities

- `accessibility`: Información semántica, orden de lectura, prioridad del botón de emergencia, escalado de texto, tamaños base, contraste de color y operabilidad con TalkBack y VoiceOver.

### Modified Capabilities

Ninguna.

## Impact

- **Código:** todas las pantallas y widgets de `lib/pages` y `lib/widgets`, y la configuración de tema en cada `MaterialApp` (8 en total).
- **Interfaz:** cambian el rojo de SOS, los grises y otros colores de estado, y el texto crece en las pantallas más densas.
- **Pruebas:** se agregan widget tests de accesibilidad, hoy no existe ninguno, y una verificación manual con TalkBack y VoiceOver en dispositivos Android e iOS con registro de versiones y evidencia.
- **Dependencias:** solo se agrega `flutter_localizations`, que es parte del SDK de Flutter, para que los textos de Material, como el anuncio de las pestañas, se lean en español. No se agregan paquetes de terceros. Las etiquetas del botón de volver y de la barrera de los diálogos se declaran además explícitamente en español en cada control.
- **Cotización:** TalkBack y VoiceOver salen del adicional y entran en el alcance. Además, incluir `lib/pages/ble_button` difiere de la nota del 27 de octubre, que excluía el botón BLE de esta etapa. Hay que confirmar si todo cabe en las 123 h acordadas.
