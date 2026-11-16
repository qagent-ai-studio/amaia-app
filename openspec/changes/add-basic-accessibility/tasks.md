# Tasks

## 1. Base compartida

- [x] 1.1 Crear `lib/theme/app_colors.dart` con la paleta como pares de texto y fondo, y verificar con un test unitario que todos los pares alcanzan 4,5:1
- [x] 1.2 Crear `lib/theme/app_text_styles.dart` con la escala tipográfica, y verificar con un test que el cuerpo tiene al menos 16 sp y el texto secundario al menos 14 sp
- [x] 1.3 Crear `lib/theme/app_theme.dart` con el `ThemeData` compartido y el `builder` que limita la escala a 2,0, y verificar con un test que un texto configurado a 1,5 se muestra a 1,5 y uno configurado a 3,0 se muestra a 2,0
- [x] 1.4 Aplicar el tema y el `builder` a los 8 `MaterialApp`, y verificar con búsqueda en el código que todos los usan y que `flutter analyze` no agrega problemas
- [x] 1.5 Eliminar la plantilla `test/widget_test.dart`, crear los helpers de `test/accessibility/` para montar pantallas a una escala y un tamaño dados, y verificar que `flutter test` se ejecuta sin errores

## 2. Pantalla de ayuda y botón SOS

- [x] 2.1 Separar `send_sms_page.dart` en un widget de presentación y un contenedor con `dotenv`, ubicación, SMS y llamada, sin cambiar la lógica de `_sendSMS`, y verificar con un test que el toque en SOS invoca el callback
- [x] 2.2 Migrar colores y estilos de la pantalla, incluido el degradado de SOS y los `SnackBar`, y verificar con un test que el texto y el ícono de SOS alcanzan 4,5:1 frente a cada color del degradado
- [x] 2.3 Reemplazar la altura fija y `Transform.scale` por una disposición adaptable con límite de escala propio en SOS, y verificar con un test que a 200 % en 360 x 640 dp no hay overflow y el botón queda visible
- [x] 2.4 Agregar las etiquetas de SOS disponible y en curso, y verificar con un test que el árbol semántico expone los textos exactos de la spec y el estado deshabilitado
- [x] 2.5 Hacer que SOS sea el primer elemento del orden de lectura y excluir el logo, y verificar con un test que SOS aparece antes del saludo y que el logo no tiene nodo

## 3. Navegación y pantallas generales

- [x] 3.1 Migrar y ajustar `home_page.dart`, y verificar con un test que los destinos de navegación aparecen después del contenido en el orden de lectura
- [x] 3.2 Migrar y ajustar `check_step_phone_page.dart` (colores, estilos, semántica y escalado), y verificar cada paso con tests de etiquetas, contraste y overflow a 200 %
- [x] 3.3 Migrar y ajustar `info_page.dart`, y verificar con tests de etiquetas, contraste y overflow a 200 %
- [x] 3.4 Migrar y ajustar `config_page.dart`, incluidas sus filas con `InkWell`, y verificar con tests de etiquetas, contraste y overflow a 200 %
- [x] 3.5 Migrar y ajustar `close_page.dart` y `lib/widgets/location_disclosure.dart`, y verificar con tests de etiquetas, contraste y overflow a 200 %
- [x] 3.6 Verificar con un test que los párrafos largos se justifican a 100 %, cambian a alineación al inicio desde 130 % y vuelven a justificarse por debajo

## 4. Pantallas de `lib/pages/ble_button`

- [x] 4.1 Migrar y ajustar los widgets de `presentation/widgets` (tarjetas y diálogos, sobre fondos claros y oscuros), y verificar con tests de etiquetas, contraste y overflow a 200 %
- [x] 4.2 Migrar y ajustar `scan_page.dart`, incluidos sus `IconButton`, filas con `InkWell` y valores monoespaciados, y verificar con tests de etiquetas, contraste, overflow a 200 % y desplazamiento horizontal de las MAC
- [x] 4.3 Migrar y ajustar `device_page.dart`, y verificar con tests de etiquetas, contraste, overflow a 200 % y desplazamiento horizontal de los valores monoespaciados
- [x] 4.4 Migrar y ajustar `permissions_page.dart`, y verificar con tests de etiquetas, contraste y overflow a 200 %
- [x] 4.5 Migrar y ajustar `logs_page.dart`, y verificar con tests de etiquetas, contraste, overflow a 200 % y desplazamiento horizontal de los registros
- [x] 4.6 Verificar con un test que las acciones de los diálogos quedan apiladas, centradas y con la principal arriba a 100 % y 200 %

## 5. Verificación integral

- [x] 5.1 Comprobar que no quedan colores ni tamaños de letra escritos a mano fuera de `lib/theme`, salvo excepciones justificadas, mediante una búsqueda en `lib`
- [x] 5.2 Ejecutar `flutter test` y `flutter analyze`, y confirmar que todos los tests pasan y que no hay problemas nuevos
- [ ] 5.3 Revisar visualmente en Android e iOS, con texto a 100 % y 200 %, las pantallas de ayuda, configuración y escaneo, y dejar registro del resultado
- [x] 5.4 Probar SOS en un dispositivo con destinatarios de prueba, y confirmar que siguen ocurriendo el envío del SMS y la llamada a la central

## 6. Lectores de pantalla

- [x] 6.1 Definir la matriz de verificación (versiones de Android, iOS, TalkBack y VoiceOver) y el guion por pantalla
- [ ] 6.2 Recorrer con TalkBack en un Android real cada pantalla a 100 % y 200 %, y anotar foco, etiqueta y activación
- [ ] 6.3 Recorrer con VoiceOver en un iPhone real cada pantalla a 100 % y 200 %, y anotar foco, etiqueta y activación
- [ ] 6.4 Corregir los hallazgos de 6.2 y 6.3, y repetir las pantallas afectadas en ambos lectores
- [ ] 6.5 Probar SOS con destinatarios de prueba activándolo con doble toque en cada lector, y confirmar el envío del SMS y la llamada
- [ ] 6.6 Verificar que los mensajes de estado y los diálogos se anuncian, y que el fondo no es accesible con un diálogo abierto
- [ ] 6.7 Registrar el resultado y la evidencia en `docs/`, y adjuntarlo a la entrega

## Workflow follow-up

- Antes de 6.2 y 6.3, confirmar que la voz del lector está en español; en el Samsung se corrigió el motor TTS y el caso quedó documentado en `docs/verificacion_lectores_pantalla.md`.
- Revalidar las 123 h con TalkBack y VoiceOver incluidos, y confirmar si `lib/pages/ble_button` cabe, antes de continuar.
- Archivar el cambio cuando la sección 6 esté completa y la revisión del proyecto esté cerrada.
