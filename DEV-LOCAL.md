# Desarrollo local

## Ambientes

La app lee su configuración de `.env` al arrancar (`lib/main.dart`). Hay tres archivos en la raíz:

| Archivo | Uso |
|---|---|
| `.env` | El que se usa al correr la app desde el computador (`flutter run`) |
| `.env.dev` | Ambiente de desarrollo, para APK de prueba |
| `.env.prod` | Ambiente de producción, para APK que se entregan |

Ninguno está en git. Los tres deben tener las mismas variables; solo cambian los valores.

## Generar un APK o un AAB por ambiente

```bash
./build_apk.sh dev
./build_apk.sh prod
./build_apk.sh prod -y
./build_apk.sh prod --aab
```

- `--aab` genera el `.aab` para subir a Google Play en vez del APK.
- `-y` no pide confirmación.

El script:

1. Revisa antes de compilar, y se detiene si algo falla:
   - Que `.env.<ambiente>` tenga todas las variables de `.env` y que ninguna esté vacía.
   - Que `VERSION` de `.env.<ambiente>` sea igual a la versión de `pubspec.yaml` (sin el `+número`).
   - Que exista la llave de firma de `android/key.properties` y se pueda leer.
2. Muestra lo que va a usar y pide confirmación:

   ```
   Ambiente:        prod (.env.prod)
   Formato:         apk
   Versión:         2.2.0+9
   Llamada SOS:     +569…
   SMS SOS:         +569…
   Recordatorios:   https://www.mistatas.cl/api/recordatorios-app.php
   Firma SHA-256:   DB:1C:79:E4:…:9F:5F
   Salida:          dist/amaia-prod-2.2.0+9.apk
   ¿Generar el apk? [s/N]
   ```

3. Copia `.env.<ambiente>` sobre `.env` y ejecuta `flutter build apk --release` o `flutter build appbundle --release`, firmado con `android/key.properties`.
4. Deja el archivo en `dist/amaia-<ambiente>-<versión>.apk` o `.aab`.
5. Comprueba que el `.env` dentro del archivo es igual a `.env.<ambiente>` y que está firmado con la llave de release.
6. Devuelve tu `.env` original, también si la compilación falla o se cancela con Ctrl+C.

La versión sale de `version:` en `pubspec.yaml`. La carpeta `dist/` está en `.gitignore`.

### Antes de entregar un APK de producción

- Revisar en la confirmación los números de emergencia (`RECIPIENTS_CALL_EMERGENCY` y `LIST_RECIPIENTS_SMS_EMERGENCY`). Un APK de prueba con los números de producción llama y envía SMS reales a la central; uno de producción con números de prueba deja al beneficiario sin ayuda.
- Subir `version:` en `pubspec.yaml` si el APK reemplaza a uno ya instalado, y `VERSION` en `.env.<ambiente>` para que la app muestre la misma versión.

### Firma y Google Play

La llave de release es `keys_android/amaia-keystore.jks` (alias `amaia`), configurada en `android/key.properties`. Es la misma con la que se firmaron las versiones anteriores, así que Play acepta los `.aab` nuevos. `keys_android/` y `key.properties` no están en git: guardar una copia de la llave y sus contraseñas fuera de este computador. Sin ellas no se pueden subir más versiones hasta que Google autorice una llave nueva.

Play rechaza un `.aab` cuyo `versionCode` (el número después del `+` en `version:` de `pubspec.yaml`) no sea mayor que el de la última subida.

### Permiso de SMS en APK instalados a mano

`SEND_SMS` es un permiso restringido desde Android 10. Solo se puede conceder si la app la instaló Google Play o `adb`:

| Cómo se instala | Permiso de SMS |
|---|---|
| Google Play, incluida la prueba interna | Se puede conceder |
| `adb install -r dist/amaia-dev-….apk` o `flutter run` | Se puede conceder |
| Copiando el APK al teléfono y abriéndolo | Android muestra «A la app se le negó el acceso» al tocar «Permitir» |

- En desarrollo, instalar siempre con `adb install -r`.
- Si alguien va a probar los SMS de emergencia sin computador, entregar la app por la prueba interna de Play Console (`./build_apk.sh <ambiente> --aab`), no un APK suelto.
- Para verificar el permiso: `adb shell dumpsys package cl.mistatas.amaia | grep SEND_SMS` debe incluir `RESTRICTION_INSTALLER_EXEMPT`.

### Limitación

Dev y prod tienen el mismo identificador de app: instalar uno reemplaza al otro en el teléfono. Para tenerlos instalados a la vez habría que configurar flavors de Android e iOS.

## Variables de `.env`

| Variable | Uso |
|---|---|
| `LIST_RECIPIENTS_SMS_EMERGENCY` | Números que reciben el SMS de emergencia, separados por coma |
| `RECIPIENTS_CALL_EMERGENCY` | Número al que llama el botón de emergencia |
| `URL_SMS_IOS` | Envío del aviso de emergencia en iOS |
| `URL_CHECK_ALIVE` | Señal de vida |
| `VERSION` | Versión que se muestra en la app (`lib/widgets/version_label.dart`). Es independiente de `version:` en `pubspec.yaml` y hay que actualizarla a mano |
| `URL_CHECK_PHONE` | Validación del teléfono del beneficiario |
| `URL_PUSH_TOKEN` | Registro del dispositivo para notificaciones |
| `URL_PUSH_STATUS` | Estados entregado y leído de las notificaciones |
| `URL_NOTIFICATIONS` | Bandeja de avisos |
| `URL_REMINDERS` | API de recordatorios |
| `URL_BOOKING_CALENDAR` | Página de reservas de videollamada en cal.com |
| `URL_VIDEO_CALLS` | Lista de videollamadas agendadas |
| `URL_DELETE_VIDEO_CALLS` | Cancelar una videollamada |

Los contratos de cada endpoint están en `docs/`.
