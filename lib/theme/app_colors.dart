import 'package:flutter/material.dart';

class ColorPair {
  const ColorPair(this.name, this.foreground, this.background);

  final String name;
  final Color foreground;
  final Color background;
}

abstract final class AppColors {
  static const Color white = Color(0xFFFFFFFF);
  static const Color pageTop = white;
  static const Color pageBottom = Color(0xFFDBDCF3);
  static const Color pageTopSoft = Color(0xFFF4F5FC);
  static const Color scaffold = Color(0xFFF0F2FA);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color shadow = Color(0x99C4C1F2);
  static const Color ringOnStep = Color(0x99DFDDF6);
  static const Color black = Color(0xFF000000);
  static const Color disabledOverlay = Color(0x1F000000);

  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF475569);
  static const Color brand = Color(0xFF7802C5);
  static const Color accent = Color(0xFF5A43B0);
  static const Color name = Color(0xFF1D4ED8);
  static const Color info = Color(0xFF075985);
  static const Color success = Color(0xFF166534);
  static const Color warning = Color(0xFF92400E);
  static const Color danger = Color(0xFFB91C1C);

  static const Color accentTint = Color(0xFFEEEBFA);
  static const Color infoTint = Color(0xFFE0F2FE);
  static const Color navSelected = Color(0xFF0284C7);
  static const Color successTint = Color(0xFFDCFCE7);
  static const Color warningTint = Color(0xFFFEF3C7);

  static const Color onFill = white;
  static const Color brandFill = Color(0xFF6951C1);
  static const Color infoFill = Color(0xFF0369A1);
  static const Color successFill = Color(0xFF15803D);
  static const Color dangerFill = danger;
  static const Color neutralFill = textSecondary;

  static const Color sosStart = Color(0xFFD32F2F);
  static const Color sosEnd = Color(0xFFC62828);
  static const Color stepCallStart = Color(0xFF8E3FB5);
  static const Color stepCallEnd = Color(0xFF5F47B8);
  static const Color stepSmsStart = successFill;
  static const Color stepSmsEnd = success;
  static const Color stepGeoStart = infoFill;
  static const Color stepGeoEnd = Color(0xFF0B5C95);

  static const Color surfaceDark = textPrimary;
  static const Color dividerDark = Color(0xFF0F172A);
  static const Color onDark = white;
  static const Color onDarkSecondary = Color(0xFFCBD5E1);
  static const Color onDarkAccent = Color(0xFF38BDF8);
  static const Color onDarkViolet = Color(0xFFA78BFA);
  static const Color onDarkWarning = Color(0xFFFBBF24);

  static const LinearGradient pageGradient = LinearGradient(
    colors: [pageTop, pageBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient softPageGradient = LinearGradient(
    colors: [pageTopSoft, pageBottom],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient sosGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [sosStart, sosEnd],
  );

  static const List<ColorPair> pairs = [
    ColorPair('primario sobre blanco', textPrimary, white),
    ColorPair('primario sobre fondo inferior', textPrimary, pageBottom),
    ColorPair('primario sobre scaffold', textPrimary, scaffold),
    ColorPair('secundario sobre blanco', textSecondary, white),
    ColorPair('secundario sobre fondo inferior', textSecondary, pageBottom),
    ColorPair('secundario sobre scaffold', textSecondary, scaffold),
    ColorPair('secundario sobre tinte de acento', textSecondary, accentTint),
    ColorPair('marca sobre blanco', brand, white),
    ColorPair('marca sobre fondo inferior', brand, pageBottom),
    ColorPair('acento sobre blanco', accent, white),
    ColorPair('acento sobre fondo inferior', accent, pageBottom),
    ColorPair('acento sobre scaffold', accent, scaffold),
    ColorPair('acento sobre tinte de acento', accent, accentTint),
    ColorPair('nombre sobre blanco', name, white),
    ColorPair('nombre sobre fondo inferior', name, pageBottom),
    ColorPair('info sobre blanco', info, white),
    ColorPair('info sobre tinte', info, infoTint),
    ColorPair('info sobre tinte de acento', info, accentTint),
    ColorPair('exito sobre blanco', success, white),
    ColorPair('exito sobre tinte', success, successTint),
    ColorPair('exito sobre tinte de acento', success, accentTint),
    ColorPair('advertencia sobre blanco', warning, white),
    ColorPair('advertencia sobre tinte', warning, warningTint),
    ColorPair('peligro sobre blanco', danger, white),
    ColorPair('peligro sobre fondo inferior', danger, pageBottom),
    ColorPair('blanco sobre relleno de marca', onFill, brandFill),
    ColorPair('blanco sobre relleno info', onFill, infoFill),
    ColorPair('blanco sobre relleno exito', onFill, successFill),
    ColorPair('blanco sobre relleno peligro', onFill, dangerFill),
    ColorPair('blanco sobre relleno neutro', onFill, neutralFill),
    ColorPair('blanco sobre inicio de SOS', onFill, sosStart),
    ColorPair('blanco sobre fin de SOS', onFill, sosEnd),
    ColorPair('blanco sobre inicio paso llamada', onFill, stepCallStart),
    ColorPair('blanco sobre fin paso llamada', onFill, stepCallEnd),
    ColorPair('blanco sobre inicio paso SMS', onFill, stepSmsStart),
    ColorPair('blanco sobre fin paso SMS', onFill, stepSmsEnd),
    ColorPair('blanco sobre inicio paso ubicacion', onFill, stepGeoStart),
    ColorPair('blanco sobre fin paso ubicacion', onFill, stepGeoEnd),
    ColorPair('blanco sobre superficie oscura', onDark, surfaceDark),
    ColorPair(
        'secundario sobre superficie oscura', onDarkSecondary, surfaceDark),
    ColorPair('acento sobre superficie oscura', onDarkAccent, surfaceDark),
    ColorPair('violeta sobre superficie oscura', onDarkViolet, surfaceDark),
    ColorPair(
        'advertencia sobre superficie oscura', onDarkWarning, surfaceDark),
  ];

  static double contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final lighter = la > lb ? la : lb;
    final darker = la > lb ? lb : la;
    return (lighter + 0.05) / (darker + 0.05);
  }
}
