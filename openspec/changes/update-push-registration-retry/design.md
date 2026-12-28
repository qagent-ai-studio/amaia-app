# Design

## Context

`PushService.registerDevice` envía `{phone, fid, platform}` a `URL_PUSH_TOKEN` y recuerda en memoria (`_registeredKey`) la última combinación `teléfono|FID` que salió bien, para no repetirla en la misma sesión. Si el envío falla, solo escribe una advertencia en el log. Se llama desde tres lugares: `start()` al arrancar, `onPhoneValidated()` al terminar la validación del teléfono y el evento `onRegistered` de Firebase.

`onPhoneValidated()` espera a `registerDevice()` antes de llamar a `_registerWithFirebase()`. En una instalación nueva, ese segundo paso es el que entrega el FID.

`PushApi` usa un `http.Client` sin tiempo límite.

## Goals / Non-Goals

**Goals:**
- Recuperar los registros perdidos por un fallo puntual de red o del servidor, sin depender del próximo arranque.
- Acotar el peor caso de un registro fallido a unos 60 segundos: 15 s del primer envío, 30 s de espera y 15 s del reintento.

**Non-Goals:**
- Garantizar el registro con una desconexión larga. Para eso haría falta reintentar desde la señal de vida, y queda fuera.
- Guardar el estado del registro entre sesiones.

## Decisions

### 1. Reintento único, programado sin `await`

Si el primer envío falla, `registerDevice` lanza el reintento con `unawaited` y vuelve de inmediato. El reintento espera 30 s, revisa si `_registeredKey` ya tiene la misma clave y, si no, envía una vez más. Sale bien → actualiza `_registeredKey`. Falla → solo queda la advertencia.

Antes de enviar, el reintento también compara su clave con el teléfono y el FID vigentes en preferencias. Si Firebase entregó un FID nuevo durante la espera, el reintento se descarta: si no, enviaría el FID anterior después del nuevo y Amaia web se quedaría con uno obsoleto.

- **Por qué sin `await`:** si `onPhoneValidated()` esperara el reintento, el registro en Firebase se atrasaría 30 s.
- **Alternativa descartada:** reintentar con espera exponencial o varias veces. Se pidió un máximo de un reintento.

### 2. Espera de 30 s inyectable

La espera entra por el constructor de `PushService` (`registrationRetryDelay`, 30 s por defecto), para que los tests usen `Duration.zero`. 30 s cubren un corte breve de red o un error puntual del servidor sin que el beneficiario note nada.

### 3. Tiempo límite de 15 s solo en el registro

`PushApi.registerDevice` aplica `.timeout` de 15 s al `POST`, con la duración inyectable (`registrationTimeout`). El `TimeoutException` se trata igual que cualquier otro fallo del envío.

- **Alternativa descartada:** ponerle tiempo límite a todo `PushApi`. Cambiaría el comportamiento de la bandeja y de los estados, que están fuera de alcance.

### 4. Sin deduplicar reintentos simultáneos

Si dos llamadas fallan casi al mismo tiempo con la misma clave, cada una programa su reintento. El primero que salga bien deja `_registeredKey` y el otro se salta por la revisión del paso 1. Si los dos reintentos corren antes de que alguno termine, pueden llegar dos registros iguales. Amaia web ya debe aceptar registros repetidos, porque la app vuelve a enviar el FID en cada arranque.

## Risks / Trade-offs

- [Una desconexión de más de unos 60 s hace fallar los dos envíos] → Se mantiene el reintento en el próximo arranque y en `onRegistered`. Si después se ve que no alcanza, se evalúa reintentar desde la señal de vida.
- [El primer envío llegó al servidor pero la respuesta se perdió] → El reintento manda el mismo registro otra vez. Es idempotente para Amaia web y queda indicado en el contrato.
- [Doze congela el temporizador de 30 s] → En la validación del teléfono la pantalla está encendida y no aplica. En un `onRegistered` en segundo plano, el reintento puede atrasarse hasta la siguiente ventana de mantenimiento, sin otro efecto.

## Migration Plan

Sin migración de datos. Se publica con la siguiente versión de la app. Para revertir, basta con publicar la versión anterior.
