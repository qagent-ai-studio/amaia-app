# Design

## Context

Ver `proposal.md` para la motivación y `specs/accessibility/spec.md` para los requisitos.

Estado actual que condiciona el enfoque:

- Hay 8 `MaterialApp` (`lib/main.dart` tiene 2 y cada página principal crea el suyo), todos con `ThemeData(useMaterial3: true)` sin personalizar.
- No hay `Semantics`, `semanticLabel` ni `textScaler` en `lib`, así que Flutter ya sigue la escala del sistema sin ningún tope.
- Hay 138 colores `Color(0x...)` y 72 `fontSize` escritos a mano; 133 y 44 de ellos, respectivamente, están en `lib/pages/ble_button`.
- Las pantallas mezclan fondos claros y oscuros (`1E293B` en algunos diálogos), por lo que un mismo color puede cumplir en un fondo y no en otro.
- La pantalla de ayuda reparte su altura con un bloque de 50 % fijo, un `Expanded` y `Transform.scale(1.4)` sobre el botón SOS.
- `_SendSmsState` lee `dotenv` al inicializarse y solicita ubicación en `initState`, lo que dificulta montarla en un widget test.
- `test/widget_test.dart` es la plantilla del contador de Flutter y no prueba la app.
- El 14 de noviembre de 2026 el cliente incorporó TalkBack y VoiceOver al alcance. El árbol semántico que ya construye la app es la misma superficie que consumen ambos lectores, así que el trabajo adicional es de verificación y corrección, no de arquitectura.

## Goals / Non-Goals

**Goals:**

- Concentrar colores, tipografía y escala de texto en un solo lugar.
- Hacer que la app sea operable con TalkBack y VoiceOver, no solo que esté etiquetada.
- Hacer que los requisitos automáticos se comprueben con tests que no necesiten un dispositivo ni un lector de pantalla, y los de lectores con una verificación manual documentada.

**Non-Goals:**

- Eliminar los `MaterialApp` anidados. Afecta la navegación y no hace falta para estos requisitos.
- Rediseñar pantallas. Solo se cambia lo que exigen el contraste y el escalado.
- Adaptar diálogos de permisos, notificaciones y otras interfaces nativas del sistema.
- Agregar un modo oscuro o un selector de alto contraste. Los colores cumplen en el único tema existente.
- Dar soporte a otras ayudas técnicas (switch access, lupa, subtítulos), a lectores de escritorio o a navegación por teclado externo.
- Automatizar la salida de voz de TalkBack y VoiceOver.

## Decisions

### 1. Tema compartido para todos los `MaterialApp`

Un módulo `lib/theme/` expone el `ThemeData` y el `builder` que usarán los 8 `MaterialApp`.

- **Alternativa descartada:** unificar en un solo `MaterialApp`. Es más limpio, pero toca la navegación y agrega riesgo sin aportar a los requisitos.

### 2. Paleta definida como pares de texto y fondo

`AppColors` declara roles semánticos, y cada color de texto se asocia al fondo en el que se usa. Por ejemplo, un rol de texto secundario sobre fondo claro es distinto del mismo rol sobre `1E293B`. Un test unitario calcula el contraste de todos los pares.

- **Alternativa descartada:** corregir cada color en su lugar. Con 138 literales, es fácil que vuelva a aparecer un color que no cumpla, y no habría una lista de pares que probar.

### 3. Escala tipográfica central

`AppTextStyles` define estilos con nombre (cuerpo a 16 sp, secundario a 14 sp y títulos) y reemplaza los `fontSize` escritos a mano. Los títulos conservan una jerarquía visual mayor que el cuerpo.

- **Alternativa descartada:** multiplicar los tamaños actuales por un factor. Los valores de 11 sp seguirían por debajo del mínimo, y se mantendría la dispersión actual.

### 4. Tope de escala con `MediaQuery.withClampedTextScaling`

El `builder` compartido limita la escala a 2,0. Se aplica en cada `MaterialApp`, ya que cada uno crea su propio `MediaQuery`.

- **Alternativa descartada:** no poner tope. Obligaría a que cada pantalla funcione a cerca de 300 % en iOS.
- **Alternativa descartada:** un tope de 150 %. Se queda corto frente a la tipografía ampliada que pide el cliente.

### 5. Disposición adaptable en la pantalla de ayuda

El botón SOS deja de depender de una altura de 50 % fija para el bloque de textos. Los textos pasan a un área desplazable, el botón conserva un tamaño mínimo garantizado, y su texto interno usa un límite de escala propio con `MediaQuery.withClampedTextScaling`. `Transform.scale` se reemplaza por un tamaño real, ya que escala el dibujo sin que la disposición reserve ese espacio.

- **Alternativa descartada:** `FittedBox` en todo el botón. Puede reducir el texto más allá del tamaño base.

### 6. Semántica con widgets nativos de Flutter

- Etiquetas: `tooltip` en `IconButton` y `Semantics` donde no exista una propiedad propia.
- Filas con `InkWell`: `MergeSemantics` para exponer un solo elemento.
- Decorativos: `excludeFromSemantics: true` en las imágenes y `ExcludeSemantics` donde corresponda.
- Orden: `Semantics(sortKey: OrdinalSortKey(...))`, solo donde el orden natural no sea suficiente.
- SOS: `sortKey` para ir primero sin mover su posición visual, y `label` con `excludeSemantics: true` para reemplazar "SOS" y "Llamando ...".

Las etiquetas propias quedan como texto en español en cada widget, ya que la app no tiene internacionalización. Los controles que toman texto de Material reciben además su etiqueta explícita: `tooltip: 'Volver'` en el botón de volver y `barrierLabel: 'Cerrar'` en cada diálogo. El texto visible "Llamando ..." no cambia; solo cambia la etiqueta semántica.

Para los textos que genera Material, como el anuncio "Pestaña 1 de 3" de `NavigationBar`, cada `MaterialApp` fija el idioma con `locale: Locale('es', 'ES')` y usa los delegates de `flutter_localizations` (`GlobalMaterialLocalizations`, `GlobalWidgetsLocalizations` y `GlobalCupertinoLocalizations`). La configuración compartida vive en `lib/theme/app_localizations.dart`. En Android, `android:localeConfig` y `localeFilters` declaran el español como único idioma de la app, para que el lector de pantalla use la voz en español.

- **Alternativa descartada:** un delegate propio que herede de `DefaultMaterialLocalizations` y solo traduzca `tabLabel`. Deja el resto de los textos de Material en inglés y obliga a mantener a mano cada texto nuevo. `flutter_localizations` es parte del SDK de Flutter, así que no agrega un paquete de terceros.

### 7. Separar contenido y dependencias para poder probar

La pantalla de ayuda se separa en un widget de presentación que recibe sus datos y callbacks, y un contenedor que conserva `dotenv`, ubicación, SMS y llamada. Los tests montan solo el widget de presentación. Se aplica lo mismo a otras pantallas que no puedan montarse en un test.

- **Alternativa descartada:** simular plugins con canales falsos en cada test. Es frágil y agrega mucho código de preparación.

### 8. Estrategia de pruebas

Los tests viven en `test/accessibility/` y usan `tester.ensureSemantics()`:

| Requisito | Comprobación |
|---|---|
| Etiquetas | `meetsGuideline(labeledTapTargetGuideline)` y `tester.getSemantics` |
| Orden y prioridad de SOS | Recorrido del árbol semántico en orden de lectura |
| Escalado | Montaje a 1,0 y 2,0 con pantalla de 360 x 640 dp, sin excepciones de overflow; montaje a 3,0 para comprobar el tope |
| Tamaños base | Test que revisa que los estilos centrales cumplan los mínimos |
| Contraste | Test unitario de los pares de `AppColors` y `meetsGuideline(textContrastGuideline)` en las pantallas |

La verificación con TalkBack y VoiceOver no figura en la tabla porque es manual; ver la decisión 9.

`test/widget_test.dart` se elimina, ya que prueba un contador que no existe.

### 9. Verificación manual con lectores de pantalla

La verificación se hace con TalkBack en un Android real y VoiceOver en un iPhone real, con un guion por pantalla a 100 % y 200 % de escala. Cada hallazgo se corrige en el widget y se repite en ambos lectores. El resultado queda en `docs/` con las versiones de Android, iOS, TalkBack y VoiceOver y una grabación de pantalla.

- **Alternativa descartada:** automatizar con Espresso, UIAutomator o Appium. No pueden leer la salida de voz; solo comprobarían el árbol de accesibilidad, que ya cubren los widget tests.
- **Alternativa descartada:** verificar solo en emulador. Reproduce el árbol, pero no la voz ni la latencia reales, y no permite probar el SMS ni la llamada.

### 10. Anuncios de estado

Los `SnackBar` de Flutter ya exponen `liveRegion: true`, así que la verificación debe confirmar el anuncio antes de envolverlos a mano. El estado en curso del SOS vive en la etiqueta del botón, y los diálogos usan el alcance semántico de la ruta para que el fondo deje de ser accesible mientras están abiertos. Si la prueba muestra un mensaje que no se anuncia, se envuelve en `Semantics(liveRegion: true)`.

- **Alternativa descartada:** `SemanticsService.announce`. Depende del idioma configurado y puede duplicar el anuncio cuando el widget ya es una región activa.

### 11. Alineación adaptable de párrafos

`AppTheme.paragraphAlign` devuelve justificado por debajo de una escala de 1,3 y alineación al inicio desde 1,3. Así los párrafos largos no quedan con separaciones amplias cuando el texto crece.

- **Alternativa descartada:** dejar de justificar siempre. Cambia la maqueta a escala normal sin necesidad.

### 12. Acciones de diálogo apiladas

`AppDialogActions` apila las acciones en una columna centrada, con la principal arriba, y se usa en los diálogos de la app.

- **Alternativa descartada:** `actionsOverflowDirection`. Solo actúa cuando las acciones no caben, así que el orden y el centrado dependerían del ancho.

## Risks / Trade-offs

- [TalkBack y VoiceOver difieren en verbosidad y en cómo anuncian el estado deshabilitado] → El criterio de aceptación es por comportamiento, no por frase literal, y cada hallazgo se valida en ambos lectores.
- [La verificación manual en dos plataformas consume horas que no estaban en las 123 h] → Medir con una pantalla piloto antes de estimar el resto y revalidar la cotización.
- [Las pantallas densas de `ble_button` pueden requerir más ajustes de los previstos a 200 %] → Migrar y probar pantalla por pantalla, empezando por la de ayuda.
- [Cambiar colores altera la identidad visual, en especial el rojo de SOS] → Mantener la familia de color y mostrar la paleta antes de migrar las pantallas.
- [`textContrastGuideline` evalúa pantallas renderizadas y puede fallar con degradados o sombras] → El contraste del degradado de SOS se comprueba con el cálculo directo de los pares.
- [La separación de la pantalla de ayuda toca el flujo de emergencia] → Mover el código sin cambiar su lógica y probar SOS en un dispositivo antes de cerrar.
- [Un usuario con más de 200 % en iOS verá menos de lo que configuró] → Es una decisión aceptada y debe figurar en la cotización.
- [Las 123 h pueden no alcanzar con `ble_button` incluido] → Revisarlas antes de empezar a implementar.

## Migration Plan

Es un cambio de la app, sin migración de datos ni cambios en la API. Se publica con la siguiente versión, y para revertirlo basta con volver a la versión anterior. La verificación con TalkBack y VoiceOver pasa a formar parte de la checklist de release.
