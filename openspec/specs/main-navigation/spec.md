# main-navigation Specification

## Purpose
Define los destinos de la navegación principal de la app y la sección Alertas, que reúne los recordatorios y las notificaciones del beneficiario.

## Requirements

### Requirement: Navigation destinations
La navegación principal SHALL mostrar, en este orden, los destinos **Ayuda**, **Alertas**, **Info** y **Ajustes**.

#### Scenario: Etiquetas visibles
- **WHEN** el beneficiario abre la pantalla principal
- **THEN** la barra de navegación muestra Ayuda, Alertas, Info y Ajustes, en ese orden

#### Scenario: Lector de pantalla
- **WHEN** un lector de pantalla recorre la barra de navegación
- **THEN** anuncia cada destino con su etiqueta y su posición, después del contenido de la página

### Requirement: Alerts tabs
La sección Alertas SHALL tener dos pestañas: **Mis recordatorios**, que es la que se muestra por defecto, y **Notificaciones**, que muestra la bandeja de notificaciones.

#### Scenario: Entrada desde la navegación
- **WHEN** el beneficiario elige Alertas en la navegación principal
- **THEN** la app muestra la pestaña Mis recordatorios

#### Scenario: Cambio de pestaña
- **WHEN** el beneficiario elige la pestaña Notificaciones
- **THEN** la app muestra la bandeja de notificaciones

#### Scenario: Entrada desde una notificación
- **WHEN** el beneficiario toca una notificación de AMAIA
- **THEN** la app abre Alertas en la pestaña Notificaciones, con esa notificación visible

### Requirement: Unread indicator
El destino Alertas y la pestaña Notificaciones SHALL mostrar la cantidad de notificaciones sin leer cuando sea mayor que cero.

#### Scenario: Notificaciones sin leer
- **WHEN** hay tres notificaciones sin leer
- **THEN** el destino Alertas y la pestaña Notificaciones muestran el número 3

#### Scenario: Todo leído
- **WHEN** no hay notificaciones sin leer
- **THEN** ni el destino Alertas ni la pestaña Notificaciones muestran un número
