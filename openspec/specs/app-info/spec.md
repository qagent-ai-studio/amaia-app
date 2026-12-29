# app-info Specification

## Purpose
Presenta la app AMAIA al beneficiario en pocas palabras, le permite contactar a soporte técnico y le explica los permisos que necesita.

## Requirements

### Requirement: Short presentation
El apartado Info SHALL mostrar la presentación, sin título, con el texto «Somos Mistatas, líderes en seguridad para personas mayores. Nuestra app AMAIA te conecta con tu red de apoyo ante una emergencia.».

#### Scenario: Abrir Info
- **WHEN** el beneficiario abre Info
- **THEN** ve ese texto y ningún título «Presentación»

### Requirement: Technical support contact
Info SHALL mostrar la tarjeta «Para hablar con soporte técnico» con el texto «Si necesitas ayuda con AMAIA, contáctanos:», el teléfono y el WhatsApp configurados, tal como están escritos, y los botones «Llamar» y «WhatsApp». No SHALL mencionar a un ejecutivo ni mostrar los números anteriores.

#### Scenario: Datos de soporte
- **WHEN** el beneficiario abre Info
- **THEN** ve ambos números de soporte y los dos botones

#### Scenario: Lector de pantalla
- **WHEN** el beneficiario recorre la tarjeta con TalkBack o VoiceOver
- **THEN** escucha el título y los números, y después «Llamar» y «WhatsApp» como botones separados

#### Scenario: Texto al máximo
- **WHEN** el sistema usa la escala de texto máxima
- **THEN** los números y los botones se leen completos, sin cortes

### Requirement: Missing support contact
Si falta la configuración de un número de soporte, Info SHALL ocultar ese dato y su botón. Si faltan los dos, SHALL ocultar la tarjeta.

#### Scenario: Falta el teléfono
- **WHEN** solo está configurado el WhatsApp
- **THEN** la tarjeta muestra el WhatsApp y su botón, sin «Llamar»

#### Scenario: Faltan los dos
- **WHEN** no hay ningún número configurado
- **THEN** la tarjeta de soporte no aparece

### Requirement: Call technical support
El botón «Llamar» de Info SHALL llamar al teléfono de soporte configurado, sin importar los espacios o paréntesis con que esté escrito, y no SHALL llamar al número de emergencia.

#### Scenario: Llamar a soporte
- **WHEN** el teléfono configurado es «+56(2)32362906» y el beneficiario toca «Llamar»
- **THEN** el teléfono inicia la llamada a +56232362906

#### Scenario: Llamada no disponible
- **WHEN** el permiso de llamada se rechaza o el sistema no puede llamar
- **THEN** la app muestra «No se pudo iniciar la llamada a soporte.»

#### Scenario: Emergencia sin cambios
- **WHEN** el beneficiario activa una emergencia
- **THEN** la app sigue llamando al número de emergencia configurado

### Requirement: Technical support WhatsApp
El botón «WhatsApp» SHALL abrir una conversación con el WhatsApp de soporte configurado, con el texto «Hola, necesito ayuda con AMAIA» ya escrito. No SHALL enviarlo: lo envía el beneficiario.

#### Scenario: WhatsApp instalado
- **WHEN** el beneficiario toca «WhatsApp», el número configurado es «+56999800342» y tiene la aplicación
- **THEN** se abre el chat con +56999800342 y el texto escrito, sin enviar

#### Scenario: WhatsApp no instalado
- **WHEN** el teléfono no tiene WhatsApp
- **THEN** se abre en el navegador la página de WhatsApp de ese número

#### Scenario: No se puede abrir
- **WHEN** el sistema no logra abrir el enlace
- **THEN** la app muestra «No se pudo abrir WhatsApp.»

### Requirement: Short permissions text
La tarjeta «Permisos requeridos» SHALL explicar solo los permisos que la app pide en ese sistema y SHALL conservar los botones para validarlos.

#### Scenario: Android
- **WHEN** el beneficiario abre Info en Android
- **THEN** lee «AMAIA necesita permisos de llamadas, SMS y ubicación para enviar correctamente tus alertas de emergencia.» y ve «Llamada», «Geolocalización» y «SMS»

#### Scenario: iOS
- **WHEN** el beneficiario abre Info en iOS
- **THEN** lee «AMAIA necesita permiso de ubicación para enviar correctamente tus alertas de emergencia.» y ve solo «Geolocalización»
