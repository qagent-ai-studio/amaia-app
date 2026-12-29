# location-check Specification

## Purpose
Permite que el beneficiario compruebe en un mapa si el teléfono obtiene bien su ubicación, sin tener que interpretar coordenadas.

## Requirements

### Requirement: Location result on a map
Cuando la verificación obtiene la ubicación, el modal «Resultado de verificación» de Info SHALL mostrar un mapa centrado en ella, con un marcador, y no SHALL mostrar la latitud ni la longitud.

#### Scenario: Ubicación obtenida
- **WHEN** el beneficiario toca «Verificar» y el teléfono obtiene su ubicación
- **THEN** ve el mapa con un marcador en ese punto y ninguna coordenada

#### Scenario: Cerrar
- **WHEN** el beneficiario toca «Cerrar»
- **THEN** el modal se cierra y vuelve a Info

### Requirement: Location result during setup
El paso de ubicación de la verificación inicial SHALL mostrar el mismo mapa en vez de las coordenadas y SHALL conservar la acción para continuar.

#### Scenario: Verificación inicial
- **WHEN** el beneficiario verifica la ubicación al configurar la app
- **THEN** ve el mapa y puede continuar al paso siguiente como antes

### Requirement: Map zoom
El mapa SHALL acercarse al separar dos dedos y alejarse al juntarlos, por niveles y con la imagen nítida en cada uno, dentro de un límite mínimo y uno máximo, sin mover el marcador del centro. Un solo dedo sobre el mapa SHALL desplazar el modal cuando su contenido no cabe en la pantalla.

#### Scenario: Cambiar el zoom
- **WHEN** el beneficiario separa o junta dos dedos sobre el mapa
- **THEN** el mapa se acerca o se aleja y el marcador sigue en el centro

#### Scenario: Desplazar el modal
- **WHEN** el contenido del modal no cabe y el beneficiario desliza un dedo sobre el mapa
- **THEN** el modal se desplaza y el zoom no cambia

### Requirement: Result without a map
El modal SHALL mostrar siempre el texto «Ubicación verificada correctamente.», separado del mapa. Un mapa que no carga no SHALL impedir cerrar el modal ni continuar, ni SHALL presentarse como una falla de ubicación.

#### Scenario: Sin internet
- **WHEN** el teléfono obtiene la ubicación pero no tiene conexión
- **THEN** el modal confirma que la ubicación se verificó, aunque el mapa quede sin imagen

#### Scenario: Mapa no configurado
- **WHEN** la app no tiene la clave de mapas de esa plataforma
- **THEN** el modal muestra solo el texto, sin un espacio de mapa vacío, y la app no se cierra

### Requirement: Location check failure
Si la ubicación no se obtiene, la app SHALL mostrar el mensaje de error actual y no SHALL abrir el mapa.

#### Scenario: Permiso denegado
- **WHEN** el beneficiario rechaza el permiso de ubicación
- **THEN** ve el mensaje de permiso denegado y no se abre ningún mapa

### Requirement: Map accessibility
El mapa SHALL tener una descripción para el lector de pantalla y no SHALL atrapar el foco. El modal SHALL poder leerse y cerrarse con la escala de texto máxima.

#### Scenario: Lector de pantalla
- **WHEN** el beneficiario recorre el modal con TalkBack o VoiceOver
- **THEN** escucha el título, la confirmación, «Mapa con tu ubicación actual» y el botón para cerrar

#### Scenario: Texto al máximo
- **WHEN** el sistema usa la escala de texto máxima
- **THEN** el texto y el botón se ven completos, con desplazamiento si hace falta

### Requirement: Map data disclosure
El aviso previo al permiso de ubicación SHALL informar que Google Maps se usa para mostrar la ubicación en el mapa. La app no SHALL cargar ningún mapa antes de que el beneficiario acepte ese aviso.

#### Scenario: Aviso actualizado
- **WHEN** la app muestra el aviso de uso de ubicación
- **THEN** el texto menciona a Google Maps y para qué se usa

### Requirement: Emergency location unchanged
La alerta de emergencia SHALL seguir enviando la ubicación con el mismo formato y SHALL NOT depender del mapa.

#### Scenario: Emergencia
- **WHEN** el beneficiario activa una emergencia
- **THEN** el SMS lleva la ubicación igual que antes de este cambio
