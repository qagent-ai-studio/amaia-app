# alive-signal Specification

## Purpose
Señal de funcionamiento que la app envía a Amaia web con su estado operativo, para que la central detecte a tiempo una app que dejó de servir en una emergencia y pueda desactivarla en forma remota.

## Requirements

### Requirement: Envío periódico de la señal

La tarea periódica SHALL enviar la señal con `trigger: periodic` todos los días de la semana, cada vez que haya pasado el intervalo configurado desde el último envío exitoso de cualquier tipo, con una tolerancia de 1 hora para absorber el retraso de la tarea del sistema. El intervalo por defecto es de 12 horas y se puede cambiar sin modificar el contrato.

#### Scenario: Pasó el intervalo

- **WHEN** corre la tarea periódica y el último envío exitoso fue hace 11 horas y media
- **THEN** la app envía la señal con `trigger: periodic`

#### Scenario: Todavía no pasa el intervalo

- **WHEN** corre la tarea periódica y el último envío exitoso fue hace 8 horas
- **THEN** la app no envía la señal

#### Scenario: Un envío inmediato reinicia el intervalo

- **WHEN** el beneficiario abrió la app hace 2 horas, la señal `immediate` se envió bien y corre la tarea periódica
- **THEN** la app no envía la señal periódica hasta que pase el intervalo desde ese envío

#### Scenario: Cualquier día de la semana

- **WHEN** corre la tarea periódica un martes y ya pasó el intervalo
- **THEN** la app envía la señal

#### Scenario: Envío fallido

- **WHEN** el último intento falló por red o por una respuesta distinta de 200
- **THEN** ese intento no cuenta para el intervalo y la siguiente ejecución de la tarea periódica vuelve a enviar

### Requirement: Envío inmediato

La app SHALL enviar la señal con `trigger: immediate`, sin esperar el intervalo, al instalarse (en cuanto se valida el teléfono) y cada vez que se abre. Las push no envían la señal.

#### Scenario: Instalación

- **WHEN** el beneficiario valida su teléfono por primera vez
- **THEN** la app envía la señal con `trigger: immediate`

#### Scenario: Apertura de la app

- **WHEN** la app arranca con un teléfono validado, aunque la última señal se haya enviado hace 10 minutos
- **THEN** la app envía la señal con `trigger: immediate`

#### Scenario: Volver desde segundo plano

- **WHEN** la app ya estaba abierta en segundo plano y el beneficiario vuelve a ella
- **THEN** la app no envía la señal

#### Scenario: Clic del botón

- **WHEN** el beneficiario presiona el botón BLE
- **THEN** la app no envía la señal, solo registra `last_click_at` para la próxima

### Requirement: Aviso de desconexión del botón

Cuando el botón vinculado se desconecta y sigue desconectado 2 minutos después, la app SHALL enviar la señal con `trigger: ble_disconnected`, aunque la parte Flutter de la app no esté corriendo. Si se reconecta antes de los 2 minutos, no envía nada.

#### Scenario: Desconexión que dura

- **WHEN** el botón se desconecta con la app cerrada y 2 minutos después sigue desconectado
- **THEN** la app envía la señal con `trigger: ble_disconnected`, `ble.connected: false` y `ble.connected_recorded_at` con la hora de la desconexión

#### Scenario: Desconexión breve

- **WHEN** el botón se desconecta y se reconecta a los 40 segundos
- **THEN** la app no envía `ble_disconnected` ni `ble_connected`

#### Scenario: Bluetooth del teléfono apagado

- **WHEN** el beneficiario apaga el Bluetooth y el botón queda desconectado más de 2 minutos
- **THEN** la app envía `ble_disconnected` con `ble.bluetooth_enabled: false`

#### Scenario: iOS suspende la app antes de los 2 minutos

- **WHEN** en iOS el botón se desconecta, el sistema suspende la app antes de los 2 minutos y después la app vuelve a ejecutarse (tarea periódica, apertura o un evento BLE) con el botón todavía desconectado
- **THEN** la app envía primero el aviso `ble_disconnected` pendiente

#### Scenario: Desvincular el botón

- **WHEN** el beneficiario desvincula el botón desde la app
- **THEN** la app no envía `ble_disconnected`

#### Scenario: Sin internet

- **WHEN** se cumplen los 2 minutos y no hay internet
- **THEN** la app no envía la señal ni el SMS `ALIVEAPP`

### Requirement: Aviso de reconexión del botón

Cuando el botón se conecta después de una desconexión que duró 2 minutos o más, la app SHALL enviar la señal con `trigger: ble_connected`, aunque la parte Flutter de la app no esté corriendo.

#### Scenario: Reconexión después de una desconexión larga

- **WHEN** el botón estuvo desconectado 30 minutos y se reconecta
- **THEN** la app envía la señal con `trigger: ble_connected`, `ble.connected: true` y `ble.last_connected_at` con la hora de la reconexión

#### Scenario: Reconexión aunque no se haya avisado la desconexión

- **WHEN** el botón estuvo desconectado 10 minutos, el aviso `ble_disconnected` no se pudo enviar y el botón se reconecta
- **THEN** la app envía `ble_connected`

#### Scenario: Primera conexión al vincular

- **WHEN** el beneficiario vincula un botón y se conecta por primera vez
- **THEN** la app no envía `ble_connected`, porque no hubo una desconexión previa

### Requirement: Teléfono validado

La app SHALL enviar la señal solo si tiene un teléfono validado.

#### Scenario: Sin teléfono validado

- **WHEN** corre la tarea periódica, se abre la app o el botón se desconecta, y no hay un teléfono validado
- **THEN** la app no envía la señal

### Requirement: Contenido de la señal

La señal SHALL enviar el contrato con `schema_version: 1` y los campos `phone`, `fid`, `battery_device`, `sent_at`, `trigger`, `app`, `permissions` y `ble`, con la misma estructura en Android y en iOS. Las horas van en ISO 8601 con zona horaria. `battery_device` mantiene su significado actual mientras Amaia web lo use.

#### Scenario: Campos siempre presentes

- **WHEN** la app envía la señal con cualquier trigger
- **THEN** el cuerpo trae `schema_version`, `phone`, `fid`, `battery_device`, `sent_at`, `trigger`, `app`, `permissions` y `ble`, aunque algunos valores internos sean `null`

#### Scenario: Compatibilidad de battery_device

- **WHEN** la última batería conocida del botón es 85 %
- **THEN** `battery_device` vale `85` y `ble.battery` también vale `85`

#### Scenario: Sin batería conocida

- **WHEN** nunca se leyó la batería del botón
- **THEN** `battery_device` vale `0` y `ble.battery` vale `null`

#### Scenario: Teléfono con prefijo

- **WHEN** la app tiene guardado el teléfono `987495746`
- **THEN** `phone` vale `+56987495746`

#### Scenario: FID desconocido

- **WHEN** la app todavía no registró el dispositivo para push
- **THEN** `fid` vale `null`

### Requirement: Datos de la app

El objeto `app` SHALL traer `platform` (`android` o `ios`), `os_version` con la versión del sistema operativo, `app_version` con la versión sin el número de compilación y `build_number` con el número de compilación, ambos como texto.

#### Scenario: Android

- **WHEN** la app versión 2.2.0+9 envía la señal en Android 16
- **THEN** `app` trae `platform: android`, `os_version: "16"`, `app_version: "2.2.0"` y `build_number: "9"`

#### Scenario: iOS

- **WHEN** la misma versión envía la señal en iOS 18.1
- **THEN** `app` trae `platform: ios` y `os_version: "18.1"`

### Requirement: Estado de los permisos

El objeto `permissions` SHALL traer `recorded_at` y el estado de `sms`, `phone`, `location`, `location_background`, `notifications` y `bluetooth`. Cada estado vale `granted`, `denied`, `permanently_denied`, `restricted`, `limited`, `provisional` o `not_applicable`. `not_applicable` se usa cuando la plataforma no tiene ese permiso.

#### Scenario: Permiso de SMS revocado en Android

- **WHEN** el beneficiario quitó el permiso de SMS en los ajustes de Android
- **THEN** `permissions.sms` vale `denied` o `permanently_denied`

#### Scenario: SMS y llamada en iOS

- **WHEN** la app envía la señal en iOS
- **THEN** `permissions.sms` y `permissions.phone` valen `not_applicable`

#### Scenario: Notificaciones provisionales en iOS

- **WHEN** iOS tiene las notificaciones de la app en modo provisional
- **THEN** `permissions.notifications` vale `provisional`

#### Scenario: Ubicación solo mientras se usa

- **WHEN** el beneficiario permitió la ubicación solo mientras usa la app
- **THEN** `permissions.location` vale `granted` y `permissions.location_background` vale `denied`

### Requirement: Estado del botón BLE

El objeto `ble` SHALL traer `paired`, `mac`, `bluetooth_enabled`, `connected`, `connected_recorded_at`, `last_connected_at`, `battery`, `battery_recorded_at` y `last_click_at`. Los datos que pueden estar desactualizados llevan la hora en que se registraron. Un valor que la app no conoce va en `null`.

#### Scenario: Botón vinculado y conectado

- **WHEN** el servicio nativo tiene el botón conectado y leyó su batería hace una hora
- **THEN** `ble` trae `paired: true`, la `mac`, `connected: true`, `connected_recorded_at` con la hora en que se registró ese estado, `last_connected_at`, `battery`, `battery_recorded_at` con la hora de la lectura y `last_click_at` con el último clic

#### Scenario: Botón vinculado pero desconectado

- **WHEN** el botón está vinculado, el Bluetooth del teléfono está apagado y el servicio registró la desconexión
- **THEN** `ble` trae `paired: true`, `bluetooth_enabled: false`, `connected: false` con su `connected_recorded_at`, y la última batería y el último clic conocidos

#### Scenario: Sin botón vinculado

- **WHEN** el beneficiario no tiene un botón vinculado
- **THEN** `ble` trae `paired: false`, `bluetooth_enabled` con el estado del Bluetooth del teléfono y todos los demás campos en `null`, y `battery_device` vale `0`

#### Scenario: Conexión todavía no registrada

- **WHEN** el botón está vinculado y el servicio nativo nunca registró un estado de conexión
- **THEN** `ble.connected` y `ble.connected_recorded_at` valen `null`

### Requirement: Una sola fuente para el estado del botón

El estado de conexión, la batería y el último clic del botón SHALL salir de lo que registran los servicios nativos, y deben ser los mismos para todos los triggers.

#### Scenario: Batería leída por el servicio nativo

- **WHEN** el servicio nativo lee una batería de 65 % con la app cerrada y después corre la tarea periódica
- **THEN** la señal informa `battery: 65` con la hora de esa lectura en `battery_recorded_at`

#### Scenario: Clic con la app cerrada

- **WHEN** el beneficiario presiona el botón con la app cerrada y después corre la tarea periódica
- **THEN** `ble.last_click_at` trae la hora de ese clic

### Requirement: Desactivación remota

Una respuesta 200 con `status: '0'` SHALL desactivar la app, venga de cualquier trigger. La app muestra `ClosePage`, borra el teléfono y vuelve a la validación del teléfono, igual que hoy.

#### Scenario: Desactivación al abrir la app

- **WHEN** la señal `immediate` recibe `status: '0'`
- **THEN** la app muestra `ClosePage`

#### Scenario: Desactivación desde un aviso del botón

- **WHEN** el servicio nativo envía `ble_disconnected` con la app cerrada y la respuesta trae `status: '0'`
- **THEN** la app muestra `ClosePage` al abrirse

#### Scenario: Desactivación desde la tarea periódica

- **WHEN** la tarea periódica recibe `status: '0'`
- **THEN** la app muestra `ClosePage` al abrirse y no sincroniza los recordatorios

### Requirement: Aviso por SMS sin conexión

Cuando la tarea periódica debe enviar la señal y el dispositivo no tiene internet, la app SHALL enviar el SMS `ALIVEAPP` a los destinatarios configurados, como hoy. El SMS cuenta como envío para el intervalo. Las señales `immediate`, `ble_disconnected` y `ble_connected` no envían ese SMS.

#### Scenario: Periódica sin internet

- **WHEN** corre la tarea periódica, ya pasó el intervalo y no hay internet
- **THEN** la app envía el SMS `ALIVEAPP` a los destinatarios de emergencia

#### Scenario: Sigue sin internet en la siguiente ejecución

- **WHEN** la app envió el SMS `ALIVEAPP` hace 4 horas y la tarea periódica vuelve a correr sin internet
- **THEN** la app no envía otro SMS hasta que pase el intervalo

#### Scenario: Apertura sin internet

- **WHEN** el beneficiario abre la app sin internet
- **THEN** la app no envía la señal ni el SMS
