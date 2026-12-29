import 'package:amaia/pages/check_step_phone_page.dart';
import 'package:amaia/pages/close_page.dart';
import 'package:amaia/pages/config_page.dart';
import 'package:amaia/pages/home_page.dart';
import 'package:amaia/pages/info_page.dart';
import 'package:amaia/services/support_contact.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/theme/text_size.dart';
import 'package:amaia/widgets/location_disclosure.dart';
import 'package:amaia/widgets/text_size_card.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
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
      expect(indexOfLabel(order, 'Ajustes'), greaterThan(nav));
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

    Future<List<Offset>> permissionButtons(WidgetTester tester, double scale,
        {Size size = referenceScreen}) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      configureScreen(tester, scale: scale, size: size);
      await tester.pumpWidget(const InfoPage());
      await tester.pump();
      final sms = find.widgetWithText(TextButton, 'SMS');
      await tester.scrollUntilVisible(sms, 200,
          scrollable: find.byType(Scrollable).first);
      final centers = [
        for (final label in ['Llamada', 'Geolocalización', 'SMS'])
          tester.getCenter(find.widgetWithText(TextButton, label)),
      ];
      debugDefaultTargetPlatformOverride = null;
      return centers;
    }

    testWidgets('TalkBack enfoca cada botón de la tarjeta por separado',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      configureScreen(tester, size: const Size(720, 1000));
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const InfoPage());
      await tester.pump();
      await tester.scrollUntilVisible(
          find.widgetWithText(TextButton, 'SMS'), 200,
          scrollable: find.byType(Scrollable).first);
      for (final label in ['Llamada', 'Geolocalización', 'SMS']) {
        expect(
          tester.getSemantics(find.widgetWithText(TextButton, label)),
          matchesSemantics(
            label: label,
            isButton: true,
            hasTapAction: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
      }
      final text = tester.getSemantics(find.text('Permisos requeridos'));
      expect(text.label, startsWith('Permisos requeridos'));
      expect(text.label, isNot(contains('Geolocalización\nSMS')));
      expect(text.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      handle.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    Future<void> tapSupport(
        WidgetTester tester, String label, SupportContact support) async {
      configureScreen(tester, size: const Size(720, 1600));
      await tester.pumpWidget(InfoPage(support: support));
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('muestra la presentacion y el contacto de soporte',
        (tester) async {
      configureScreen(tester, size: const Size(720, 1600));
      await tester.pumpWidget(const InfoPage());
      await tester.pump();
      expect(find.text('Presentación'), findsNothing);
      expect(
        find.text(
            'Somos Mistatas, líderes en seguridad para personas mayores. Nuestra app AMAIA te conecta con tu red de apoyo ante una emergencia.'),
        findsOneWidget,
      );
      expect(find.textContaining('empresa líder'), findsNothing);
      expect(find.text('Para hablar con soporte técnico'), findsOneWidget);
      expect(
        find.text('Si necesitas ayuda con AMAIA, contáctanos:\n'
            'Teléfono: +56(2)32362906\n'
            'WhatsApp: +56999800342'),
        findsOneWidget,
      );
      for (final old in ['ejecutivo', '32 2800 410', '9 5421 9767']) {
        expect(find.textContaining(old), findsNothing);
      }
    });

    testWidgets('sin un numero configurado oculta su dato y su boton',
        (tester) async {
      Future<void> show(String phone, String whatsApp) async {
        configureScreen(tester, size: const Size(720, 1600));
        await tester.pumpWidget(InfoPage(
            support: SupportContact(phone: phone, whatsApp: whatsApp)));
        await tester.pump();
      }

      await show('', '+56999800342');
      expect(find.widgetWithText(TextButton, 'Llamar'), findsNothing);
      expect(find.textContaining('Teléfono:'), findsNothing);
      expect(find.widgetWithText(TextButton, 'WhatsApp'), findsOneWidget);

      await show('', '');
      expect(find.text('Para hablar con soporte técnico'), findsNothing);
    });

    testWidgets('Llamar usa el telefono de soporte y no el de emergencia',
        (tester) async {
      final calls = <String>[];
      await tapSupport(tester, 'Llamar',
          SupportContact.fromEnv(call: (number) async => calls.add(number)));
      expect(calls, ['+56232362906']);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('avisa si no se pudo llamar', (tester) async {
      await tapSupport(tester, 'Llamar',
          SupportContact.fromEnv(call: (_) => Future.error('sin permiso')));
      expect(find.text('No se pudo iniciar la llamada a soporte.'),
          findsOneWidget);
    });

    testWidgets('WhatsApp abre el chat de soporte', (tester) async {
      final opened = <String>[];
      await tapSupport(
        tester,
        'WhatsApp',
        SupportContact.fromEnv(launch: (uri, _) async {
          opened.add(uri.toString());
          return true;
        }),
      );
      expect(opened, [
        'https://wa.me/56999800342?text=Hola%2C%20necesito%20ayuda%20con%20AMAIA'
      ]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('avisa si no se pudo abrir WhatsApp', (tester) async {
      await tapSupport(tester, 'WhatsApp',
          SupportContact.fromEnv(launch: (_, __) async => false));
      expect(find.text('No se pudo abrir WhatsApp.'), findsOneWidget);
    });

    for (final (platform, text, buttons) in [
      (
        TargetPlatform.android,
        'AMAIA necesita permisos de llamadas, SMS y ubicación para enviar correctamente tus alertas de emergencia.',
        ['Llamada', 'Geolocalización', 'SMS'],
      ),
      (
        TargetPlatform.iOS,
        'AMAIA necesita permiso de ubicación para enviar correctamente tus alertas de emergencia.',
        ['Geolocalización'],
      ),
    ]) {
      testWidgets('permisos requeridos en ${platform.name}', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        configureScreen(tester, size: const Size(720, 1600));
        await tester.pumpWidget(const InfoPage());
        await tester.pump();
        expect(find.text(text), findsOneWidget);
        for (final label in ['Llamada', 'Geolocalización', 'SMS']) {
          expect(find.widgetWithText(TextButton, label),
              buttons.contains(label) ? findsOneWidget : findsNothing);
        }
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('soporte se lee antes que sus dos botones separados',
        (tester) async {
      configureScreen(tester, size: const Size(720, 1600));
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const InfoPage());
      await tester.pump();
      for (final label in ['Llamar', 'WhatsApp']) {
        expect(
          tester.getSemantics(find.widgetWithText(TextButton, label)),
          matchesSemantics(
            label: label,
            isButton: true,
            hasTapAction: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasFocusAction: true,
          ),
        );
      }
      final order = readingOrder(tester);
      final card = indexOfLabel(order, 'Para hablar con soporte técnico');
      expect(card, isNonNegative);
      expect(order[card], contains('+56(2)32362906'));
      expect(order[card], contains('+56999800342'));
      expect(order.indexOf('Llamar'), greaterThan(card));
      expect(order.indexOf('WhatsApp'), greaterThan(order.indexOf('Llamar')));
      handle.dispose();
    });

    testWidgets('si caben, los botones van en una fila', (tester) async {
      final centers =
          await permissionButtons(tester, 1.0, size: const Size(720, 1000));
      expect(centers.map((c) => c.dy).toSet(), hasLength(1));
    });

    for (final scale in [1.35, 1.5, 2.0]) {
      testWidgets('si no caben en una fila van en vertical a escala $scale',
          (tester) async {
        final centers = await permissionButtons(tester, scale);
        expect(centers[0].dy, lessThan(centers[1].dy));
        expect(centers[1].dy, lessThan(centers[2].dy));
        expect(centers.map((c) => c.dx.round()).toSet(), hasLength(1));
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

  group('Tamaño de letra en Ajustes', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    tearDown(() => TextSizeSetting.current.value = TextSize.normal);

    double scaleOf(WidgetTester tester) =>
        MediaQuery.textScalerOf(tester.element(find.text(TextSizeCard.title)))
            .scale(1);

    testWidgets('muestra los tres tamaños con Normal elegido', (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(const ConfigPage());
      await tester.scrollUntilVisible(find.text('Muy grande'), 100);
      for (final size in TextSize.values) {
        expect(find.text(size.label), findsOneWidget);
      }
      final normal = tester.widget<RadioListTile<TextSize>>(
          find.widgetWithText(RadioListTile<TextSize>, 'Normal'));
      expect(normal.value, TextSizeSetting.current.value);
    });

    testWidgets('elegir Muy grande agranda la letra y se guarda',
        (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(const ConfigPage());
      await tester.scrollUntilVisible(find.text('Muy grande'), 100);
      expect(scaleOf(tester), 1.0);

      await tester.tap(find.text('Muy grande'));
      await tester.pumpAndSettle();

      expect(TextSizeSetting.current.value, TextSize.muyGrande);
      expect(scaleOf(tester), closeTo(1.5, 0.001));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TextSizeSetting.key), 'muyGrande');
    });

    testWidgets('cada opcion se anuncia como seleccionable', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(const ConfigPage());
      await tester.scrollUntilVisible(find.text('Grande'), 100);
      Finder radio(String label) => find.descendant(
            of: find.widgetWithText(RadioListTile<TextSize>, label),
            matching: find.byType(Radio<TextSize>),
          );
      expect(
        tester.getSemantics(radio('Normal')),
        isSemantics(
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      expect(
        tester.getSemantics(radio('Grande')),
        isSemantics(
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      handle.dispose();
    });

    for (final size in TextSize.values) {
      testWidgets('Ajustes se ve completo con ${size.label}', (tester) async {
        TextSizeSetting.current.value = size;
        await expectScreenAccessible(tester, () => const ConfigPage());
      });
    }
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
          expect(find.textContaining('Google Maps'), findsOneWidget);
          expect(indexOfLabel(readingOrder(tester), 'Detras'), -1);
        },
      );
    });
  });
}
