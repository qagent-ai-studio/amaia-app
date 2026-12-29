# call-booking Specification

## Purpose
Permite que el beneficiario agende una videollamada con la central en la página de reservas de cal.com, abierta desde la app con sus datos ya cargados.

## Requirements

### Requirement: Schedule call entry point
La pestaña Mis recordatorios SHALL ofrecer la acción «Agendar videollamada», visible aunque el beneficiario no tenga recordatorios. La acción SHALL estar separada de la emergencia: no SHALL aparecer en el destino Ayuda.

#### Scenario: Acción visible
- **WHEN** el beneficiario abre Alertas > Mis recordatorios
- **THEN** ve la acción «Agendar videollamada» junto a la acción para crear un recordatorio

#### Scenario: Lector de pantalla
- **WHEN** el beneficiario recorre la pestaña con TalkBack o VoiceOver
- **THEN** la acción se anuncia como botón con su nombre completo

### Requirement: Booking page with beneficiary data
Al usar la acción, la app SHALL abrir la página de reservas configurada con el nombre del beneficiario y su teléfono en formato internacional (`+56912345678`) precargados. El teléfono SHALL enviarse también como dato oculto de la reserva, para que Amaia web identifique al beneficiario aunque se edite el campo visible.

#### Scenario: Datos precargados
- **WHEN** el beneficiario Juan Pérez, con teléfono guardado `912345678`, toca «Agendar videollamada»
- **THEN** la página de reservas abre con el nombre «Juan Pérez» y el teléfono `+56912345678` ya completados

#### Scenario: Nombre con espacios y tildes
- **WHEN** el nombre guardado es «María José Núñez»
- **THEN** la página lo muestra completo y sin caracteres alterados

### Requirement: Booking opens inside the app
La página de reservas SHALL abrirse en el navegador integrado del sistema (Custom Tabs o Safari integrado), sobre la app, con una acción para cerrarla y volver. Si no hay navegador integrado disponible, la app SHALL usar el navegador externo.

#### Scenario: Volver a la app
- **WHEN** el beneficiario termina de agendar, o desiste, y cierra la página
- **THEN** vuelve a Mis recordatorios

#### Scenario: Sin navegador integrado
- **WHEN** el teléfono no puede abrir la página dentro de la app
- **THEN** la app la abre en el navegador externo

### Requirement: Booking not available
Si la página no se puede abrir, la app SHALL avisarlo al beneficiario con un mensaje y SHALL dejar la pestaña como estaba.

#### Scenario: Sin teléfono validado
- **WHEN** la app no tiene un teléfono validado guardado
- **THEN** no abre la página y muestra un mensaje que lo explica

#### Scenario: Sin configuración
- **WHEN** la dirección de la página de reservas no está configurada
- **THEN** no abre nada y muestra que el agendamiento no está disponible

#### Scenario: Falla al abrir
- **WHEN** el sistema no logra abrir ningún navegador
- **THEN** la app muestra que no pudo abrir el agendamiento

### Requirement: Scheduled video calls list
La pestaña Mis recordatorios SHALL mostrar, arriba de los recordatorios, una sección «Videollamadas» con las videollamadas vigentes del beneficiario, la más próxima primero. Cada una SHALL mostrar su título, el comentario si tiene, y el día y la hora de inicio en la hora del teléfono. La sección SHALL ocultarse si no hay videollamadas. Las videollamadas SHALL leerse de su propio servicio y no SHALL mezclarse con los recordatorios.

#### Scenario: Videollamada agendada
- **WHEN** el beneficiario tiene una videollamada que empieza el 10 de marzo de 2027 a las 13:30 UTC y su teléfono está en la hora de Chile
- **THEN** ve en «Videollamadas» la tarjeta con «Miércoles 10 de marzo de 2027 · 10:30»

#### Scenario: Sin videollamadas
- **WHEN** el servicio responde una lista vacía
- **THEN** la sección «Videollamadas» no aparece y los recordatorios se ven como antes

#### Scenario: Actualizar la lista
- **WHEN** el beneficiario abre la pestaña, vuelve a la app desde cal.com, desliza la lista hacia abajo o llega el aviso silencioso de cambios
- **THEN** la app vuelve a pedir las videollamadas

#### Scenario: Sin conexión
- **WHEN** la lista no se puede cargar
- **THEN** la app sigue mostrando la última lista que obtuvo en esta sesión

#### Scenario: Lector de pantalla
- **WHEN** el beneficiario recorre la sección con TalkBack o VoiceOver
- **THEN** cada tarjeta se anuncia con título, fecha y hora, seguida de su acción «Cancelar llamada»

### Requirement: Video calls are read-only
Una videollamada SHALL tener como única acción «Cancelar llamada». La app no SHALL permitir editarla, pausarla ni crearla desde el asistente de recordatorios: solo se agenda en cal.com.

#### Scenario: Acciones de la tarjeta
- **WHEN** el beneficiario mira una tarjeta de videollamada
- **THEN** ve solo «Cancelar llamada»

### Requirement: Cancel a video call
Cancelar SHALL pedir confirmación con el título «¿Cancelar la videollamada?», el texto «La central no te llamará el {día} a las {hora}.» y los botones «Volver» y «Cancelar llamada». Después de una respuesta del servicio, la app SHALL volver a pedir la lista.

#### Scenario: Cancelación confirmada
- **WHEN** el beneficiario confirma y el servicio responde éxito
- **THEN** la videollamada desaparece de la lista y la app muestra «Videollamada cancelada.»

#### Scenario: Desistir
- **WHEN** el beneficiario toca «Volver»
- **THEN** no se envía nada y la videollamada sigue en la lista

#### Scenario: Ya no existe
- **WHEN** el servicio responde que la reserva no existe
- **THEN** la videollamada desaparece y la app muestra «Esta videollamada ya no existe. La lista se actualizó.»

#### Scenario: Ya no se puede cancelar
- **WHEN** el servicio responde que la reserva fue reprogramada o ya se realizó
- **THEN** la app muestra «Esta videollamada ya no se puede cancelar. La lista se actualizó.» y actualiza la lista

#### Scenario: Sin conexión o error
- **WHEN** no hay conexión o el servicio responde un error
- **THEN** la videollamada sigue en la lista y la app muestra que no pudo cancelarla
