# Spec Delta

## MODIFIED Requirements

### Requirement: Registration retry
La app SHALL reintentar el registro del token cuando falle por falta de conexión, por un error del servidor o porque se cumplió el tiempo límite. El reintento inmediato SHALL ser uno solo, 30 segundos después del fallo, y no SHALL retrasar el resto de la validación del teléfono.

#### Scenario: Registro sin conexión
- **WHEN** el envío del token falla y el reintento también falla
- **THEN** la app lo vuelve a intentar en la siguiente apertura de la app o renovación del token

#### Scenario: Reintento que sale bien
- **WHEN** el envío del token falla
- **THEN** la app lo envía una segunda vez 30 segundos después del fallo, y si responde bien el dispositivo queda registrado sin esperar la siguiente apertura de la app

#### Scenario: Un solo reintento
- **WHEN** el envío del token y su reintento fallan
- **THEN** la app no hace un tercer envío hasta la siguiente apertura de la app o renovación del token

#### Scenario: Registrado antes del reintento
- **WHEN** el envío del token falla y, antes de que pasen los 30 segundos, otro envío registra el mismo teléfono y token
- **THEN** la app no hace el reintento

#### Scenario: Validación sin esperar el reintento
- **WHEN** el envío del token falla al terminar la validación del teléfono
- **THEN** la app sigue con el resto de la validación, incluido el registro en Firebase, sin esperar los 30 segundos del reintento

## ADDED Requirements

### Requirement: Registration timeout
La app SHALL dar por fallido un envío del token que no recibe respuesta en 15 segundos.

#### Scenario: Servidor que no responde
- **WHEN** el envío del token no recibe respuesta en 15 segundos
- **THEN** la app lo trata como un fallo y aplica el reintento
