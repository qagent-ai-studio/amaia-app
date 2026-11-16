import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppColors', () {
    for (final pair in AppColors.pairs) {
      test('${pair.name} alcanza 4,5:1', () {
        expect(
          AppColors.contrastRatio(pair.foreground, pair.background),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });

  group('AppTextStyles', () {
    test('el cuerpo y los estilos grandes tienen al menos 16 sp', () {
      for (final style in [
        ...AppTextStyles.bodyStyles,
        ...AppTextStyles.largeStyles,
      ]) {
        expect(style.fontSize, greaterThanOrEqualTo(16));
      }
    });

    test('el texto secundario tiene al menos 14 sp', () {
      for (final style in AppTextStyles.secondaryStyles) {
        expect(style.fontSize, greaterThanOrEqualTo(14));
      }
    });

    test('el texto por defecto del tema tiene al menos 16 sp', () {
      expect(AppTheme.light.textTheme.bodyMedium!.fontSize, 16);
    });
  });

  group('appLocalizationsDelegates', () {
    testWidgets('las pestañas se anuncian en español', (tester) async {
      late MaterialLocalizations localizations;
      await tester.pumpWidget(MaterialApp(
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(builder: (context) {
          localizations = MaterialLocalizations.of(context);
          return const SizedBox.shrink();
        }),
      ));

      expect(
        localizations.tabLabel(tabIndex: 2, tabCount: 3),
        'Pestaña 2 de 3',
      );
    });
  });

  group('AppTheme.builder', () {
    Future<double> effectiveScale(WidgetTester tester, double system) async {
      tester.platformDispatcher.textScaleFactorTestValue = system;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      late double result;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Builder(builder: (context) {
          result = MediaQuery.textScalerOf(context).scale(1);
          return const SizedBox.shrink();
        }),
      ));
      return result;
    }

    testWidgets('sigue la escala del sistema hasta el limite', (tester) async {
      expect(await effectiveScale(tester, 1.5), 1.5);
    });

    testWidgets('limita la escala a 200 %', (tester) async {
      expect(await effectiveScale(tester, 3.0), 2.0);
    });
  });

  group('AppTheme.paragraphAlign', () {
    Future<TextAlign> alignAt(WidgetTester tester, double system) async {
      tester.platformDispatcher.textScaleFactorTestValue = system;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      late TextAlign result;
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Builder(builder: (context) {
          result = AppTheme.paragraphAlign(context);
          return const SizedBox.shrink();
        }),
      ));
      return result;
    }

    testWidgets('justifica a escala normal', (tester) async {
      expect(await alignAt(tester, 1.0), TextAlign.justify);
    });

    testWidgets('justifica por debajo del umbral', (tester) async {
      expect(await alignAt(tester, 1.2), TextAlign.justify);
    });

    testWidgets('alinea al inicio desde el umbral', (tester) async {
      expect(await alignAt(tester, 1.3), TextAlign.start);
    });

    testWidgets('alinea al inicio a 200 %', (tester) async {
      expect(await alignAt(tester, 2.0), TextAlign.start);
    });
  });
}
