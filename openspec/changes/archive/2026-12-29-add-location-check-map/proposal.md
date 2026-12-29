# Proposal

## Why

Al verificar la ubicación, la app muestra latitud y longitud, datos que un adulto mayor no puede interpretar. El cliente pidió mostrar un mapa, para que el beneficiario compruebe de un vistazo si el teléfono lo ubica bien.

## What Changes

- **Info:** el modal «Resultado de verificación» muestra un mapa de Google con un marcador en la ubicación obtenida, en vez de las coordenadas.
- **Verificación inicial:** el paso de ubicación muestra el mismo mapa. Hoy también muestra coordenadas.
- **Respaldo:** el modal siempre confirma con texto que la ubicación se verificó, aunque el mapa no cargue.
- **Claves de Google Maps:** una por plataforma, en `.env`.
- **Aviso de ubicación:** el texto que explica el uso de la ubicación agrega que Google Maps se usa para mostrar el mapa.

### Fuera de alcance

- Mostrar la dirección escrita (requiere Geocoding).
- Cambiar el SMS de emergencia, que sigue enviando las coordenadas.
- El modal de `config_page.dart`, que es código que ninguna pantalla usa.
- Crear o configurar el proyecto de Google Cloud, que es un requisito previo del dueño de la cuenta.

## Capabilities

### New Capabilities

- `location-check`: verificación de la ubicación y presentación de su resultado en un mapa.

### Modified Capabilities

Ninguna.

## Impact

- Nueva dependencia `google_maps_flutter`.
- `lib/services/geolocation-service.dart`: `checkCurrentGeo` devuelve la posición y no un texto.
- `lib/pages/info_page.dart`, `check_step_phone_page.dart` y un nuevo widget compartido.
- `config_page.dart`: solo lo necesario para que compile con el nuevo valor.
- `android/app/build.gradle`, `AndroidManifest.xml` y `ios/Runner/AppDelegate.swift`: claves.
- `build_apk.sh`: permite claves de mapa vacías, con un aviso.
- `.env`, `.env.dev` y `.env.prod`: `GOOGLE_MAPS_KEY_ANDROID` y `GOOGLE_MAPS_KEY_IOS`.
- `lib/widgets/location_disclosure.dart`, política de privacidad y declaraciones de datos de Google Play y App Store.
- **Requisito externo:** facturación activa, Maps SDK for Android y Maps SDK for iOS habilitados, y claves restringidas.
