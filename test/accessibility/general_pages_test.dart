import 'package:amaia/pages/check_step_phone_page.dart';
import 'package:amaia/pages/close_page.dart';
import 'package:amaia/pages/config_page.dart';
import 'package:amaia/pages/home_page.dart';
import 'package:amaia/pages/info_page.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/location_disclosure.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'a11y_harness.dart';

void main() {
  setUpAll(loadTestEnv);

  Widget themed(Widget home) => MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        locale: appLocale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: home,
      );

  group('HomeShell', () {
    Widget shell() => themed(const HomeShell(
          pages: [
            Center(child: Text('Contenido')),
            SizedBox.shrink(),
            SizedBox.shrink(),
          ],
        ));

    testWidgets('la navegacion aparece despues del contenido', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(shell());
      final order = readingOrder(tester);
      final content = indexOfLabel(order, 'Contenido');
      final nav = indexOfLabel(order, 'Ayuda');
      expect(content, isNonNegative);
      expect(nav, greaterThan(content));
      expect(indexOfLabel(order, 'Configuración'), greaterThan(nav));
      handle.dispose();
    });

    testWidgets('etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(tester, shell);
    });

    testWidgets('las pestañas se anuncian en español', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(shell());
      await tester.pump();
      final order = readingOrder(tester);
      expect(order.any((label) => label.contains('Pestaña 1 de 3')), isTrue);
      expect(order.any((label) => label.contains('Tab ')), isFalse);
      handle.dispose();
    });
  });

  group('CheckPhoneStepPage', () {
    for (final step in [0, 1]) {
      testWidgets('paso $step iOS y Android', (tester) async {
        await expectScreenAccessible(
            tester, () => CheckPhoneStepPage(initialStep: step));
      });
    }

    testWidgets('paso de ubicacion en iOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await expectScreenAccessible(
          tester, () => const CheckPhoneStepPage(initialStep: 2));
      debugDefaultTargetPlatformOverride = null;
    });

    for (final step in [2, 3, 4]) {
      testWidgets('paso $step en Android', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        await expectScreenAccessible(
            tester, () => CheckPhoneStepPage(initialStep: step));
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('el boton de permiso describe su accion', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const CheckPhoneStepPage(initialStep: 2));
      expect(
        find.bySemanticsLabel('Verificar permiso de llamada telefónica'),
        findsOneWidget,
      );
      handle.dispose();
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('InfoPage', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('etiquetas, contraste y escala en ${platform.name}',
          (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        await expectScreenAccessible(tester, () => const InfoPage());
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });

  group('ConfigPage', () {
    testWidgets('etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(tester, () => const ConfigPage());
    });

    testWidgets('la fila es un solo elemento con ambos textos', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const ConfigPage());
      expect(
        find.bySemanticsLabel(RegExp(
            r'Configuración de dispositivos\s+Configura acá tus dispositivos BLE')),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('ClosePageView', () {
    testWidgets('etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(
          tester, () => themed(const Scaffold(body: ClosePageView())));
    });
  });

  group('LocationDisclosure', () {
    testWidgets('etiquetas, contraste, escala y pantalla bloqueada detras',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await expectScreenAccessible(
        tester,
        () => themed(Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  LocationDisclosure.ensureAccepted(context: context),
              child: const Text('Detras'),
            ),
          ),
        )),
        prepare: (tester) async {
          await tester.tap(find.text('Detras'));
          await tester.pump();
          await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 50)));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(find.text('Aceptar y continuar'), findsOneWidget);
          expect(indexOfLabel(readingOrder(tester), 'Detras'), -1);
        },
      );
    });
  });
}
