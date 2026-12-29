# Design

## Context

- `checkCurrentGeo` devuelve el texto `Coordenadas: lat,lng` y además guarda `geo` en preferencias. Lo usan `info_page.dart`, `check_step_phone_page.dart` y `config_page.dart`. En esta última el método que lo llama no está conectado a ninguna pantalla.
- La app usa Flutter 3.47.2, `minSdk` 26 e iOS 15. `google_maps_flutter` 2.20.1 pide Flutter 3.47.0, SDK 24 e iOS 15 (según pub.dev, 2026-12-28).
- La clave entregada por el cliente existe, pero Static Maps y Geocoding responden que la API no está activada en su proyecto. No se pudo comprobar el estado de los SDK móviles.
- `.env` está fuera de git y se empaqueta en la app. `build_apk.sh` copia el del ambiente elegido.
- El canal `com.mistatas.amaia.shared` ya comunica Dart con `AppDelegate`.

## Goals / Non-Goals

**Goals:**
- Un solo widget de resultado para Info y la verificación inicial.
- Una sola fuente para las claves, sin escribirlas en git.

**Non-Goals:**
- Detectar si el mapa llegó a dibujarse. El SDK no lo informa de forma confiable a Flutter.

## Decisions

### 1. SDK nativo con `google_maps_flutter`

- *Alternativa descartada:* el `<script>` de Maps JavaScript. Es para páginas web y obligaría a sumar un WebView.
- *Alternativa descartada:* Static Maps. Es una imagen simple y fácil de probar, pero su clave viaja en la URL y no se puede limitar bien a la app.
- *Alternativa descartada:* OpenStreetMap con `flutter_map`. Evita la clave, pero el cliente pidió Google y los servidores públicos tienen límites de uso.

### 2. `checkCurrentGeo` devuelve `Position`

Los textos pasan a las pantallas. Se conservan los permisos, los errores y el guardado de `geo`. `getCurrentGeo` y `getStreamGeo`, que alimentan la emergencia, no cambian. En `config_page.dart` solo se ajusta la llamada para que compile.

### 3. Widget de resultado

`LocationCheckResult` recibe la posición y muestra primero el texto y luego el mapa, de 320 px de alto y todo el ancho del diálogo, con márgenes laterales de 16 px, dentro del `AlertDialog` desplazable. El tamaño fijo es necesario porque una vista nativa no informa su tamaño al diálogo.

- Zoom inicial 18, que muestra la cuadra y las casas, marcador único, sin «mi ubicación» y con los gestos del SDK desactivados.
- La app reconoce el gesto de dos dedos y cambia el mapa por niveles enteros, entre 10 y 19, siempre centrado en el marcador. Un dedo queda libre para desplazar el diálogo.
- *Alternativa descartada:* los gestos del SDK. Pueden sacar el marcador del centro y compiten con el desplazamiento del diálogo.
- *Alternativa descartada:* botones de acercar y alejar. Se probaron y el usuario prefirió el gesto. Quien no puede usar dos dedos ve el mapa con el zoom inicial.
- En Android se usa el modo ligero del SDK, que dibuja una imagen nítida por nivel y consume menos en teléfonos básicos.
- *Alternativa descartada:* el mapa interactivo en Android. En el Samsung A06 los bordes de las calles se ven dentados.
- *Alternativa descartada:* agrandar la imagen mientras se mueven los dedos. Al soltar reaparece un instante la imagen anterior y al alejar quedan bordes vacíos.
- El árbol semántico del mapa se excluye y se reemplaza por una sola etiqueta.
- El constructor del mapa se puede inyectar, para probar el diálogo sin la vista nativa.

### 4. Claves en `.env`

- Android: `build.gradle` lee `GOOGLE_MAPS_KEY_ANDROID` del `.env` de la raíz y la pasa como `manifestPlaceholders` a `com.google.android.geo.API_KEY`. Si falta, el valor queda vacío y la compilación sigue.
- iOS: Dart envía `GOOGLE_MAPS_KEY_IOS` por el canal `com.mistatas.amaia.shared` antes de crear el primer mapa, y `AppDelegate` llama a `GMSServices.provideAPIKey`. Crear un mapa sin este paso cierra la app, por lo que el widget espera la respuesta.
- `build_apk.sh` avisa si falta una de estas claves, pero no se detiene. Las demás variables siguen siendo obligatorias.
- Con la clave vacía o si el canal falla, el widget muestra solo el texto.
- La clave queda visible dentro del paquete de la app. Eso es normal en los SDK móviles: la protección es la restricción por aplicación.
- *Alternativa descartada:* escribirlas en el manifiesto y en `AppDelegate`. Quedarían en git.

### 5. Una clave por plataforma

Una clave admite un solo tipo de restricción de aplicación. La de Android se limita a `cl.mistatas.amaia` con las huellas SHA-1 de depuración, de subida y de firma de Google Play. La de iOS, al bundle ID. Cada una se limita además a su SDK. Si la clave entregada se usa en una web, no se le cambian las restricciones.

## Risks / Trade-offs

- [Falta la huella SHA-1 de Google Play: el mapa funciona en pruebas locales y sale gris en la tienda] → Se registra antes de publicar y se comprueba desde la prueba interna.
- [La clave está mal configurada y el mapa sale gris sin error] → El texto de confirmación siempre se muestra y se revisa en dispositivo.
- [Google recibe la zona consultada] → Se actualizan el aviso, la política de privacidad y las declaraciones de las tiendas.
- [El SDK aumenta el tamaño de la app y suma un pod] → Se mide el tamaño y se prueba `pod install` junto con `MKBeaconXDButton`.
- [Costo de uso] → Solo se carga al verificar. Se recomienda una alerta de presupuesto.

## Migration Plan

1. El dueño de Google Cloud activa la facturación y los dos SDK, y crea las claves restringidas.
2. Se agregan a los `.env` y se publica primero en la prueba interna de Play y en TestFlight.
3. Antes de producción se publican la política de privacidad y las declaraciones de datos.

Rollback: compilar con las claves vacías deja solo el texto de confirmación.
