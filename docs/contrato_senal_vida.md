# Contrato de la señal de vida entre la app y Amaia web

Documento para el equipo de Amaia web. Describe la señal que la app envía a `URL_CHECK_ALIVE` para informar que sigue funcionando y en qué estado está. Corresponde al cambio OpenSpec `update-alive-signal`.

Amaia web decide qué estado es una alarma y con qué umbrales. La app solo informa.

## 1. Cuándo se envía

| `trigger` | Quién lo envía | Cuándo |
|---|---|---|
| `periodic` | La tarea periódica | Todos los días, cuando pasaron 12 horas desde el último envío exitoso de cualquier tipo, con 1 hora de tolerancia. La tarea corre cada 4 horas aproximadamente |
| `immediate` | La app | Al instalarse (en cuanto se valida el teléfono) y cada vez que se abre desde cero. Volver desde segundo plano no envía |
| `ble_disconnected` | El servicio del botón | El botón vinculado se desconectó y sigue desconectado 2 minutos después. Si se reconecta antes, no se envía nada |
| `ble_connected` | El servicio del botón | El botón se reconectó después de una desconexión de 2 minutos o más. Se envía aunque el `ble_disconnected` no haya llegado |

- Un `immediate` exitoso reinicia el intervalo de `periodic`.
- La primera conexión después de vincular el botón y la desvinculación no envían nada. Los clics del botón tampoco: solo actualizan `ble.last_click_at`.
- Si el Bluetooth del teléfono se apaga, el botón queda desconectado y se envía `ble_disconnected` con `ble.bluetooth_enabled: false`.
- **Retrasos:**
  - **Android:** con el teléfono en reposo profundo (Doze), `ble_disconnected` puede llegar unos minutos después de los 2 minutos.
  - **iOS:** si el sistema suspende la app antes de los 2 minutos, el aviso se envía la próxima vez que la app se ejecute, siempre que el botón siga desconectado.
  - En ambos casos, la hora real de la desconexión va en `ble.connected_recorded_at`.
- En iOS no se garantiza `periodic` si el beneficiario cerró la app deslizándola. En ese caso la señal llega cuando la abre.

## 2. Solicitud

`POST URL_CHECK_ALIVE` con `Content-Type: application/json` y codificación UTF-8. La identificación sigue siendo solo por `phone`.

### Campos

| Campo | Tipo | Descripción |
|---|---|---|
| `schema_version` | int | Siempre `1` |
| `phone` | string | Teléfono validado del beneficiario, en formato internacional: `+56912345678`. La app lo guarda con 9 dígitos y agrega el `+56` al enviarlo |
| `fid` | string o null | Firebase Installation ID registrado para push. `null` si la app todavía no lo tiene |
| `battery_device` | int | Igual que hoy: batería del botón, o `0` si no hay botón o nunca se leyó. Se mantiene mientras Amaia web lo use; el mismo dato está en `ble.battery` |
| `sent_at` | string | Hora del envío |
| `trigger` | string | `periodic`, `immediate`, `ble_disconnected` o `ble_connected` |
| `app.platform` | string | `android` o `ios` |
| `app.os_version` | string | Versión del sistema operativo, por ejemplo `16` o `18.1` |
| `app.app_version` | string | Versión de la app, sin el número de compilación |
| `app.build_number` | string | Número de compilación |
| `permissions.recorded_at` | string | Hora en que se leyeron los permisos |
| `permissions.sms` | string | Permiso de SMS. En iOS siempre `not_applicable` |
| `permissions.phone` | string | Permiso de llamada. En iOS siempre `not_applicable` |
| `permissions.location` | string | Ubicación mientras se usa la app |
| `permissions.location_background` | string | Ubicación en segundo plano |
| `permissions.notifications` | string | Notificaciones |
| `permissions.bluetooth` | string | Permiso de Bluetooth |
| `ble.paired` | bool | Hay un botón vinculado |
| `ble.mac` | string o null | MAC del botón |
| `ble.bluetooth_enabled` | bool o null | Bluetooth del teléfono encendido. `null` si la app no lo conoce |
| `ble.connected` | bool o null | Último estado de conexión registrado. `null` si no hay botón o nunca se registró |
| `ble.connected_recorded_at` | string o null | Hora en que se registró `connected` |
| `ble.last_connected_at` | string o null | Última vez que el botón se conectó |
| `ble.battery` | int o null | Última batería conocida, de 0 a 100 |
| `ble.battery_recorded_at` | string o null | Hora de esa lectura de batería |
| `ble.last_click_at` | string o null | Hora del último clic del botón |

- Todas las horas van en ISO 8601 con zona horaria, por ejemplo `2026-11-19T14:30:00-03:00`.
- Los datos de `ble` son el último estado conocido, no un estado en vivo. Por eso cada uno lleva la hora en que se registró.
- Sin botón vinculado, todos los campos de `ble` van en `null`, salvo `paired: false` y `bluetooth_enabled`.

### Valores de los permisos

| Valor | Significado |
|---|---|
| `granted` | Concedido |
| `denied` | Denegado. Se puede volver a pedir |
| `permanently_denied` | Denegado sin volver a preguntar; solo se cambia desde los ajustes. Los avisos `ble_*` de Android no lo distinguen y envían `denied` |
| `restricted` | Bloqueado por el sistema, por ejemplo por control parental (iOS) |
| `limited` | Acceso limitado (iOS) |
| `provisional` | Notificaciones provisionales, que llegan sin sonido (iOS) |
| `not_applicable` | La plataforma no tiene ese permiso |

## 3. Respuesta

No cambia: `200` con `{"status": "1", "message": "..."}`.

- Con `"status": "0"` la app se desactiva: muestra `ClosePage`, borra el teléfono y vuelve a la validación del teléfono. Vale para cualquier `trigger`. Si la señal la envió el servicio del botón con la app cerrada, la app se desactiva al abrirse.
- Cualquier respuesta distinta de `200` se considera fallida: no cuenta como envío y se reintenta en la siguiente ejecución.

## 4. Sin internet

- `periodic`: la app envía el SMS `ALIVEAPP` a los destinatarios de emergencia configurados, como hoy, y como máximo una vez por intervalo.
- `immediate`, `ble_disconnected` y `ble_connected`: no envían la señal ni el SMS. Un `ble_disconnected` pendiente se reintenta en la siguiente ejecución.

## 5. Ejemplos

### Android con el botón conectado

```json
{
  "schema_version": 1,
  "phone": "+56912345678",
  "fid": "dGhpcyBpcyBhIEZJRA",
  "battery_device": 85,
  "sent_at": "2026-11-19T14:30:00-03:00",
  "trigger": "periodic",
  "app": {
    "platform": "android",
    "os_version": "16",
    "app_version": "2.2.0",
    "build_number": "9"
  },
  "permissions": {
    "recorded_at": "2026-11-19T14:30:00-03:00",
    "sms": "granted",
    "phone": "granted",
    "location": "granted",
    "location_background": "granted",
    "notifications": "granted",
    "bluetooth": "granted"
  },
  "ble": {
    "paired": true,
    "mac": "AA:BB:CC:DD:EE:FF",
    "bluetooth_enabled": true,
    "connected": true,
    "connected_recorded_at": "2026-11-19T14:29:51-03:00",
    "last_connected_at": "2026-11-19T08:02:10-03:00",
    "battery": 85,
    "battery_recorded_at": "2026-11-19T13:10:00-03:00",
    "last_click_at": "2026-11-18T19:45:03-03:00"
  }
}
```

### iOS

Misma estructura. Cambian `app` y `permissions`:

```json
{
  "schema_version": 1,
  "phone": "+56912345678",
  "fid": "dGhpcyBpcyBhIEZJRA",
  "battery_device": 85,
  "sent_at": "2026-11-19T14:30:00-03:00",
  "trigger": "periodic",
  "app": {
    "platform": "ios",
    "os_version": "18.1",
    "app_version": "2.2.0",
    "build_number": "9"
  },
  "permissions": {
    "recorded_at": "2026-11-19T14:30:00-03:00",
    "sms": "not_applicable",
    "phone": "not_applicable",
    "location": "granted",
    "location_background": "denied",
    "notifications": "provisional",
    "bluetooth": "granted"
  },
  "ble": {
    "paired": true,
    "mac": "AA:BB:CC:DD:EE:FF",
    "bluetooth_enabled": true,
    "connected": true,
    "connected_recorded_at": "2026-11-19T14:29:51-03:00",
    "last_connected_at": "2026-11-19T08:02:10-03:00",
    "battery": 85,
    "battery_recorded_at": "2026-11-19T13:10:00-03:00",
    "last_click_at": "2026-11-18T19:45:03-03:00"
  }
}
```

### Sin botón vinculado

```json
{
  "schema_version": 1,
  "phone": "+56912345678",
  "fid": "dGhpcyBpcyBhIEZJRA",
  "battery_device": 0,
  "sent_at": "2026-11-19T14:30:00-03:00",
  "trigger": "immediate",
  "app": {
    "platform": "android",
    "os_version": "16",
    "app_version": "2.2.0",
    "build_number": "9"
  },
  "permissions": {
    "recorded_at": "2026-11-19T14:30:00-03:00",
    "sms": "granted",
    "phone": "granted",
    "location": "granted",
    "location_background": "granted",
    "notifications": "granted",
    "bluetooth": "granted"
  },
  "ble": {
    "paired": false,
    "mac": null,
    "bluetooth_enabled": true,
    "connected": null,
    "connected_recorded_at": null,
    "last_connected_at": null,
    "battery": null,
    "battery_recorded_at": null,
    "last_click_at": null
  }
}
```

### Botón vinculado pero desconectado

```json
{
  "schema_version": 1,
  "phone": "+56912345678",
  "fid": "dGhpcyBpcyBhIEZJRA",
  "battery_device": 62,
  "sent_at": "2026-11-19T14:30:00-03:00",
  "trigger": "ble_disconnected",
  "app": {
    "platform": "android",
    "os_version": "16",
    "app_version": "2.2.0",
    "build_number": "9"
  },
  "permissions": {
    "recorded_at": "2026-11-19T14:30:00-03:00",
    "sms": "granted",
    "phone": "granted",
    "location": "granted",
    "location_background": "granted",
    "notifications": "granted",
    "bluetooth": "granted"
  },
  "ble": {
    "paired": true,
    "mac": "AA:BB:CC:DD:EE:FF",
    "bluetooth_enabled": false,
    "connected": false,
    "connected_recorded_at": "2026-11-19T11:05:12-03:00",
    "last_connected_at": "2026-11-18T22:40:00-03:00",
    "battery": 62,
    "battery_recorded_at": "2026-11-18T22:40:00-03:00",
    "last_click_at": "2026-11-17T09:12:44-03:00"
  }
}
```

Estos ejemplos son los mismos archivos que usan los tests de la app (`test/alive/fixtures/`).
