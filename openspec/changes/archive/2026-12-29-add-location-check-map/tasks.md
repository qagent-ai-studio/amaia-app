# Tasks

## 1. Claves de Google Maps

- [ ] 1.1 Obtener del dueño de Google Cloud las dos claves, con facturación activa, el SDK de cada plataforma habilitado y las restricciones del diseño. Verificar en la consola las huellas SHA-1 de depuración, de subida y de firma de Play, y el bundle ID
- [x] 1.2 Agregar `GOOGLE_MAPS_KEY_ANDROID` y `GOOGLE_MAPS_KEY_IOS` a `.env`, `.env.dev` y `.env.prod`. Verificar con `git status` que ninguna clave queda en archivos versionados

## 2. Integración nativa

- [x] 2.1 Agregar `google_maps_flutter`. Verificar que `flutter pub get` y `pod install` terminan bien y que el pod `MKBeaconXDButton` sigue compilando
- [x] 2.2 Android: leer la clave en `build.gradle` y declararla en el manifiesto. Verificar que la compilación termina con la clave, con la clave vacía y sin `.env`, y que el manifiesto combinado tiene el valor correcto
- [ ] 2.3 iOS: agregar al canal compartido el método que configura la clave en `AppDelegate`. Verificar que la app compila y que un mapa se abre sin cerrar la app

## 3. Resultado en el mapa

- [x] 3.1 Cambiar `checkCurrentGeo` para que devuelva `Position` y ajustar sus tres usos. Verificar que `flutter analyze` no marca errores y que `geo` se sigue guardando con el mismo formato
- [x] 3.2 Crear `LocationCheckResult` con el texto, el mapa, la etiqueta accesible y el respaldo sin clave. Verificar con tests el centro y el marcador, el caso sin clave, el canal con error y la ausencia de coordenadas
- [x] 3.3 Usarlo en el modal de Info y en el paso de ubicación de la verificación inicial, conservando sus acciones. Verificar con tests cerrar, continuar y el mensaje de permiso denegado
- [x] 3.4 Verificar con tests de accesibilidad las etiquetas, el orden de lectura y la escala máxima del modal
- [x] 3.5 Agrandar el mapa y permitir el zoom con dos dedos. Verificar con tests el sentido, los límites, el desplazamiento con un dedo y la escala máxima, y en un Android que el mapa cambia y el marcador sigue en el centro

## 4. Privacidad

- [x] 4.1 Agregar Google Maps al texto de `location_disclosure.dart`. Verificar con su test que el aviso lo menciona y sigue legible a escala máxima
- [ ] 4.2 Entregar al cliente el texto para la política de privacidad y los cambios en las declaraciones de datos de Google Play y App Store. Verificar que quedaron publicados antes de pasar a producción

## 5. Verificación general

- [x] 5.1 Ejecutar `flutter test` completo y `flutter analyze` sin avisos nuevos
- [ ] 5.2 En un Android y en un iPhone: el mapa carga en el punto correcto y, en modo avión con GPS, se ve la confirmación y se puede cerrar
- [ ] 5.3 Comprobar el mapa en una instalación desde la prueba interna de Play y otra desde TestFlight, y anotar cuánto creció la app
- [ ] 5.4 Revisar el modal con TalkBack y VoiceOver
- [ ] 5.5 Activar una emergencia de prueba y confirmar que el SMS lleva la ubicación como antes
