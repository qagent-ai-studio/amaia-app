import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Configuración de idioma de la app.
///
/// Amaia solo está disponible en español. Declararlo de forma explícita en
/// cada `MaterialApp` evita que Flutter resuelva el idioma del dispositivo
/// (normalmente inglés) y que los lectores de pantalla anuncien los textos de
/// Material en inglés.
const Locale appLocale = Locale('es', 'ES');

const List<Locale> appSupportedLocales = <Locale>[appLocale];

/// Delegados de localización compartidos por todas las `MaterialApp` de la app.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
