import 'package:amaia/pages/send_sms_view.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'a11y_harness.dart';

Widget _app({bool isSending = false, VoidCallback? onPressed}) {
  return MaterialApp(
    theme: AppTheme.light,
    builder: AppTheme.builder,
    home: Scaffold(
      body: SafeArea(
        child: SendSmsView(
          name: 'Ana',
          isSending: isSending,
          onSosPressed: isSending ? null : onPressed ?? () {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('el toque en SOS invoca el callback', (tester) async {
    configureScreen(tester);
    var pressed = 0;
    await tester.pumpWidget(_app(onPressed: () => pressed++));
    await tester.tap(find.text('SOS').first);
    expect(pressed, 1);
  });

  test('el texto de SOS alcanza 4,5:1 con cada color del degradado', () {
    for (final color in AppColors.sosGradient.colors) {
      expect(AppColors.contrastRatio(AppColors.onFill, color),
          greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('el boton usa el degradado que cumple contraste', (tester) async {
    configureScreen(tester);
    await tester.pumpWidget(_app());
    final decorated = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
    expect(
      decorated.any((box) =>
          box.decoration is BoxDecoration &&
          (box.decoration as BoxDecoration).gradient == AppColors.sosGradient),
      isTrue,
    );
  });

  for (final scale in [1.0, 2.0, 3.0]) {
    testWidgets('sin overflow y SOS visible a escala $scale', (tester) async {
      configureScreen(tester, scale: scale);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_app());
      expect(tester.takeException(), isNull);
      final rect = tester.getRect(find.bySemanticsLabel(SendSmsView.sosLabel));
      final screen = Offset.zero & referenceScreen;
      expect(screen.contains(rect.topLeft), isTrue);
      expect(screen.contains(rect.bottomRight), isTrue);
      handle.dispose();
    });
  }

  testWidgets('SOS en curso no desborda a 200 %', (tester) async {
    configureScreen(tester, scale: 2.0);
    await tester.pumpWidget(_app(isSending: true));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('expone la etiqueta de SOS disponible', (tester) async {
    configureScreen(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    expect(
      tester.getSemantics(find.bySemanticsLabel(SendSmsView.sosLabel)),
      matchesSemantics(
        label: 'SOS. Envía un SMS de ayuda y llama a la central',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('expone la etiqueta en curso y el estado deshabilitado',
      (tester) async {
    configureScreen(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app(isSending: true));
    expect(
      tester.getSemantics(find.bySemanticsLabel(SendSmsView.sendingLabel)),
      matchesSemantics(
        label: 'Enviando SMS de ayuda y llamando a la central',
        isButton: true,
        hasEnabledState: true,
        isEnabled: false,
      ),
    );
    handle.dispose();
  });

  testWidgets('SOS es lo primero del orden de lectura y el logo no tiene nodo',
      (tester) async {
    configureScreen(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    final order = readingOrder(tester);
    expect(order.first, SendSmsView.sosLabel);
    expect(indexOfLabel(order, 'Hola'), greaterThan(0));
    final logo = find.byType(Image);
    expect(tester.widget<Image>(logo).excludeFromSemantics, isTrue);
    handle.dispose();
  });

  testWidgets('cumple las guias de etiquetas y contraste', (tester) async {
    configureScreen(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_app());
    await expectAccessibleGuidelines(tester);
    handle.dispose();
  });
}
