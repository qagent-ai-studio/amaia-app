# Verificación con TalkBack y VoiceOver

Guion y matriz para la sección 6 de `openspec/changes/archive/2026-12-29-add-basic-accessibility`.
Cubre los requisitos *Screen reader operation*, *Screen reader announcements* y
*Screen reader verification*.

No se evalúa la redacción exacta del sintetizador: TalkBack y VoiceOver dicen las
palabras en distinto orden y agregan el tipo de control. Se evalúa que el
elemento reciba el foco, anuncie la etiqueta esperada y se active.

Estado: la pre-verificación técnica del puente Android ya está hecha y sus
cuatro hallazgos están corregidos. "Volver", "Cerrar" y "Pestaña N de M" se
verificaron en el dispositivo; la etiqueta de la batería no se pudo alcanzar sin
conectar el BLE y queda cubierta por un test de widgets. Ver
`docs/precheck_android_lectores_pantalla.md`. Falta la escucha real de 6.2 y
6.3, y por eso 6.4 sigue abierta hasta cerrar el recorrido manual.

## 1. Matriz

| Plataforma | Dispositivo | SO | Lector | Versión del lector |
|---|---|---|---|---|
| Android | Samsung SM-A066M | Android 16 (SDK 36) | TalkBack (Samsung) | 16.2.00.13 |
| iOS | iPhone de Danilo | iOS 18.1.1 | VoiceOver (incluido en iOS) | 18.1.1 |

Registrar el modelo del iPhone al conectarlo y anotarlo aquí antes de cerrar 6.3.

## 2. Preparación

1. Instalar la build de prueba en cada dispositivo.
2. Configurar el tamaño de texto del sistema en 100 % para la primera pasada y en
   200 % para la segunda.
3. Revisar el **idioma de la voz** del lector antes de evaluar nada. TalkBack no
   usa el idioma del texto de la app: usa el idioma del motor de texto a voz. Si
   el motor está en inglés, leerá en inglés hasta los textos en español.
   - Android: Ajustes → Accesibilidad → Texto a voz → **Idioma**. Debe decir
     Español, no «Usar el idioma del sistema» cuando el motor no tiene esa
     variante exacta. Comprobar con:
     `adb shell settings get secure tts_default_locale` (debe terminar en
     `es_...`).
   - Caso visto el 2026-11-14 en el Samsung SM-A066M: sistema en `es-US`, motor
     Samsung con voces `es-MX`, `en-US` y `pt-BR`, y «usar el idioma del
     sistema». Al no encontrar `es-US` caía al idioma del firmware
     (`ro.product.locale=en-GB`) y leía todo en inglés. Se corrigió eligiendo
     Español (México); el ajuste quedó `com.samsung.SMT:es_MX`.
   - iOS: Ajustes → Accesibilidad → VoiceOver → Voz → Español.
4. Activar el lector:
   - Android: Ajustes → Accesibilidad → TalkBack → Usar TalkBack. Atajo: mantener
     los dos botones de volumen unos 3 s.
   - iOS: Ajustes → Accesibilidad → VoiceOver. Atajo: triple clic lateral.
5. Subir la verbosidad para oír el tipo de control y el estado:
   - TalkBack: Ajustes de TalkBack → Verbosidad → Hablar nombres de elementos.
   - VoiceOver: Verbosidad → Emojis y elementos.
6. Cargar destinatarios de prueba en `.env` antes de tocar SOS.
7. Grabar la sesión:
   - Android: `adb shell screenrecord /sdcard/a11y-talkback.mp4`
   - iOS: grabación de pantalla desde el centro de control.

## 3. Guion por pantalla

Columnas para completar en la hoja de registro: foco (F), etiqueta (E),
activación (A), anuncio de estado (S).

### 3.1 Ayuda y SOS

| Elemento | Esperado |
|---|---|
| Primer foco al abrir | Botón de emergencia, antes que logo, saludo y textos |
| Etiqueta de SOS disponible | "SOS. Envía un SMS de ayuda y llama a la central" |
| Doble toque en SOS | Se ejecuta la misma acción que el toque directo |
| Durante el envío | "Enviando SMS de ayuda y llamando a la central" y el botón se anuncia deshabilitado |
| Logo | No aparece como nodo |
| Resto de la pantalla | Saludo, pregunta y textos en orden de lectura |
| A 200 % | El botón sigue visible, tocable y con su texto completo |
| Mensajes de resultado | El SnackBar se anuncia sin mover el foco |

### 3.2 Navegación y pantallas generales

| Pantalla | Esperado |
|---|---|
| Home | Contenido primero; después los destinos "Ayuda", "Información", "Configuración" |
| Configuración | Filas tocables como un solo nodo; "Configuración de dispositivos", "Configura acá tus dispositivos BLE" |
| Información | Acciones "Llamar", "Llamada", "Geolocalización", "SMS", "Quitar optimización", "Tareas activas" con etiqueta |
| Cerrar | Texto legible y acciones con etiqueta |
| Divulgación de ubicación | Párrafos anunciados completos; con el diálogo abierto, el contenido de fondo no recibe foco |
| Verificación de permisos | Cada paso con su acción; "Verificar permiso de llamada telefónica"; "Validando número"; estado "… permiso de …" |

### 3.3 `lib/pages/ble_button`

| Pantalla | Esperado |
|---|---|
| Escaneo | "Iniciar escaneo" / "Detener escaneo"; filas de dispositivo como un nodo con nombre y MAC; MAC completa por desplazamiento horizontal |
| Escaneo, borrar | "Eliminar dispositivo"; diálogo con "Cancelar" y "Eliminar" apilados |
| Escaneo, conectar | Diálogo con "Cancelar" y "Conectar" apilados; campos de contraseña con etiqueta |
| Dispositivo | "Volver"; tarjetas como un solo nodo; "Leer batería (puede causar desconexión)"; "Registros"; "Configurar Permisos"; valores monoespaciados completos |
| Diálogo de contraseña del escaneo | "Contraseña del dispositivo", campo con la etiqueta "Contraseña" y acciones apiladas |
| Permisos | "Volver"; filas "Optimización de Batería", "Notificaciones", "Mostrar sobre otras apps" con su estado |
| Registros | "Volver"; cada registro legible y desplazable en horizontal si no cabe |
| Cualquier diálogo | Se anuncia el título y las acciones; el fondo no recibe foco |

## 4. Hoja de registro

Una tabla por plataforma y por escala.

| Pantalla | Escala | F | E | A | S | Observaciones |
|---|---|---|---|---|---|---|
| Ayuda | 100 % | | | | | |
| Ayuda | 200 % | | | | | |
| Home | 100 % | | | | | |
| Configuración | 100 % | | | | | |
| Información | 100 % | | | | | |
| Cerrar | 100 % | | | | | |
| Verificación de permisos | 100 % | | | | | |
| Escaneo | 100 % | | | | | |
| Escaneo | 200 % | | | | | |
| Dispositivo | 100 % | | | | | |
| Permisos | 100 % | | | | | |
| Registros | 100 % | | | | | |
| Diálogos | 100 % | | | | | |
| Diálogos | 200 % | | | | | |

F = recibe el foco en el orden esperado · E = anuncia la etiqueta esperada ·
A = el doble toque ejecuta la acción · S = anuncia el cambio de estado.

## 5. Qué cuenta como fallo

- Un elemento interactivo que el lector salta.
- Una etiqueta ausente, o que no describe la acción (por ejemplo, solo "SOS").
- El foco entra en un elemento decorativo.
- El doble toque no ejecuta la acción, o la ejecuta dos veces.
- Un mensaje de estado o un diálogo que no se anuncia.
- Con un diálogo abierto, elementos del fondo que reciben foco.
- A 200 %, un control que pierde su etiqueta o deja de ser alcanzable.

No cuenta como fallo que la voz pronuncie en inglés si el árbol semántico está
en español: eso es configuración del lector (paso 3 de la preparación). Se
corrige el idioma de la voz y se repite la escucha antes de anotar nada.

Cada fallo se corrige en el widget y se repite la pantalla en ambos lectores
(tarea 6.4). No se aceptan excepciones sin actualizar `proposal.md`.

## 6. Cierre

Guardar en `docs/` la hoja de registro completa y la grabación de cada
plataforma, con la fecha de la prueba. Adjuntarlo a la entrega (tarea 6.7).
