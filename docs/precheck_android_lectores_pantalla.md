# Pre-verificación Android del árbol de accesibilidad

Comprobación técnica previa a la tarea 6.2, del 14 de noviembre de 2026.
**No sustituye** el recorrido con TalkBack: no evalúa voz, entonación ni gestos.

## Método

| Dato | Valor |
|---|---|
| Dispositivo | Samsung SM-A066M |
| SO | Android 16 (SDK 36) |
| TalkBack instalado | 16.2.00.13 (`com.samsung.android.accessibility.talkback`) |
| App | 2.2.0+9 (debug, versionCode 9, instalada el 2026-11-14 para esta revisión) |
| Escalas probadas | 1,0 y 2,0 (`system font_scale`), restaurada a 0,9 |

`uiautomator dump` devuelve los mismos `AccessibilityNodeInfo` que consume
TalkBack, así que sirve para verificar el puente Flutter → Android sin activar
el lector. **TalkBack se mantuvo apagado** (`accessibility_enabled = 0`) y no se
cambió ningún ajuste del teléfono salvo el tamaño de texto, ya restaurado.

Órdenes usadas:

```bash
adb shell uiautomator dump --compressed /sdcard/d.xml
adb shell settings put system font_scale 2.0   # luego 0.9
```

## Resultado

| Pantalla | Escala | Resultado |
|---|---|---|
| Ayuda | 100 % / 200 % | SOS primero, etiqueta exacta, logo sin nodo, pestañas al final |
| Ayuda | 100 % | Botón, saludo, pregunta e instrucción en orden de lectura |
| Información | 100 % / 200 % | Acciones y párrafos correctos; a 200 % "Llamar" y el aviso de permisos quedan bajo el pliegue y se alcanzan con desplazamiento |
| Configuración | 100 % / 200 % | Fila fusionada con sus dos textos |
| Escaneo | 100 % / 200 % | "Iniciar/Detener escaneo", fila con nombre, MAC completa y desplazamiento horizontal a 200 % |
| Escaneo, conectar | 100 % | Título, campo con `hint="Contraseña"`, acciones apiladas |
| Escaneo, eliminar | 100 % | Título, cuerpo y "Eliminar" sobre "Cancelar"; fondo fuera del árbol |
| Dispositivo | 100 % | "Volver", batería, MAC, Registros y Configurar Permisos |
| Permisos | 100 % | Filas con estado "Pendiente" y su descripción |
| Registros | 100 % | Vacío y textos de ayuda |

## Hallazgos

### 1. Botón Volver en inglés en Escaneo — corregido

Antes:

```
class="android.widget.Button" content-desc="Back" bounds="[8,72][98,162]"
```

En Dispositivo, Permisos y Registros el mismo control anunciaba "Volver" porque
declaran `tooltip: 'Volver'`. En `scan_page.dart` el `BackButton` usaba el
tooltip por defecto de `MaterialLocalizations`, en inglés.

Corrección: `scan_page.dart` declara su `leading` con `tooltip: 'Volver'`, igual
que las otras páginas. Verificado en el dispositivo: `content-desc="Volver"`.

### 2. Barrera de diálogo en inglés — corregido

Antes:

```
class="android.view.View" content-desc="Dismiss" clickable="true"
focusable="true" bounds="[0,0][720,1600]"
```

Es la `ModalBarrier` del diálogo, con `modalBarrierDismissLabel` en inglés.
Además es enfocable y cubre toda la pantalla, así que TalkBack la anuncia como
un elemento más antes del contenido del diálogo.

Corrección: cada `showDialog` con barrera descartable declara
`barrierLabel: 'Cerrar'`. Los diálogos que ya usan `barrierDismissible: false`
no exponen la barrera y no necesitan etiqueta. Verificado en el dispositivo:
`content-desc="Cerrar"`.

### Causa común y corrección aplicada

Ningún `MaterialApp` declara `localizationsDelegates` ni `supportedLocales`, así
que los textos propios de Material salen en inglés. Se evaluaron dos salidas:
agregar `flutter_localizations` (paquete del SDK) o resolver cada texto en el
control. Se eligió la segunda para no agregar dependencias: `scan_page.dart`
declara su `leading` con `tooltip: 'Volver'` y los diálogos descartables pasan
`barrierLabel: 'Cerrar'`. Para las pestañas, que reciben el texto desde
`NavigationBar`, `AppTheme` expone un delegate propio
(`lib/theme/app_localizations.dart`) que hereda de
`DefaultMaterialLocalizations` y solo sobrescribe `tabLabel`; `HomeShell` lo
aplica con `Localizations.override` únicamente a la barra de navegación.
Quedan en inglés los textos de Material que no aparecen en el recorrido, como
los menús de copiar y pegar.

`flutter test` pasa con 117 tests, incluidos los que exigen el tooltip "Volver"
en Escaneo, la etiqueta "Cerrar" en la barrera del diálogo, "Pestaña 1 de 3" en
la navegación y la etiqueta y el valor separados de la batería. `flutter
analyze` no agrega avisos.

### 3. Observación menor: progreso de batería — corregido

```
class="android.widget.ProgressBar" content-desc="74, 74%"
```

La etiqueta y el valor se repetían. `BatteryCard` envuelve el porcentaje y la
barra en un `Semantics` con `label: 'Batería'` y `value: '74%'`, y excluye la
semántica de los hijos, así que el lector anuncia "Batería, 74 %" una sola vez.
No era un fallo de la spec.

### 4. Pestañas en inglés — corregido

```
content-desc="Ayuda&#10;Tab 1 of 3"
content-desc="Información&#10;Tab 2 of 3"
content-desc="Configuración&#10;Tab 3 of 3"
```

`NavigationBar` agrega como nodo hermano
`MaterialLocalizations.tabLabel(...)` (ver
`flutter/lib/src/material/navigation_bar.dart`), que sin delegados sale de
`DefaultMaterialLocalizations` en inglés. No lo detectaba la revisión anterior
porque el nodo no aparecía en el guion.

Corrección: `AppMaterialLocalizations` hereda de `DefaultMaterialLocalizations`
y devuelve `Pestaña N de M`; `HomeShell` lo instala con `Localizations.override`
alrededor de la barra. Se probó antes declarar la localización en el
`MaterialApp`, pero dispara el aviso de que el delegate de Cupertino no soporta
`es`; el override lo evita y no toca el resto de la app.

Verificado en el dispositivo: `content-desc="Ayuda&#10;Pestaña 1 de 3"`.

## No cubierto por esta pre-verificación

- La salida de voz, la entonación, la latencia y la verbosidad de TalkBack.
- SOS en curso: exige enviar el SMS y llamar de verdad; queda para 6.5.
- `check_step_phone_page`: no es alcanzable con los permisos ya concedidos.
- Gestos del lector y recuadro de foco.
- Widgets sin ruta en 2.2.0: `SettingsCard` y los diálogos de contraseña,
  intervalo de publicidad, potencia de transmisión y restauración solo se
  ejercitan en tests, no desde una pantalla. Por eso no aparecen en el guion
  manual salvo el diálogo de contraseña del escaneo.

## Requisito previo: idioma de la voz

No es un hallazgo de la app, pero invalida cualquier escucha: TalkBack elige la
voz por el idioma del motor de texto a voz, no por el idioma del texto. Estado
encontrado el 2026-11-14 al preparar 6.2:

| Dato | Valor |
|---|---|
| Idioma del sistema | `es-US` |
| Motor TTS | `com.samsung.SMT` (Samsung) |
| Ajuste del motor | «Usar el idioma del sistema» |
| Voces instaladas | español (México), inglés (EE. UU.), portugués (Brasil) |
| `tts_default_locale` | `com.samsung.SMT:` (vacío) |
| `ro.product.locale` del firmware | `en-GB` |

Como el motor no tiene `es-US`, caía a su idioma por defecto (`en-GB`) y leía en
inglés incluso los textos en español. Se corrigió en Ajustes → Accesibilidad →
Texto a voz → Idioma → Español (México); el ajuste quedó
`com.samsung.SMT:es_MX`. En iOS el equivalente es Ajustes → Accesibilidad →
VoiceOver → Voz.

Comprobación:

```bash
adb shell settings get secure tts_default_locale   # debe terminar en es_...
```

Si el árbol semántico está en español y la voz lee en inglés, es configuración
del lector, no de la app.
