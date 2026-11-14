import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('los botones quedan apilados y centrados a $scale',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Scaffold(
          body: AlertDialog(
            scrollable: true,
            title: const Text('Titulo'),
            actions: [
              AppDialogActions(
                children: <Widget>[
                  TextButton(
                    onPressed: () {},
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: () {},
                    child: const Text('Guardar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ));

      expect(tester.takeException(), isNull);
      final primary = tester.getRect(find.byType(ElevatedButton));
      final secondary = tester.getRect(find.byType(TextButton));
      final dialog = tester.getRect(find.byType(AlertDialog));
      expect(primary.bottom, lessThanOrEqualTo(secondary.top));
      expect(primary.center.dx, closeTo(dialog.center.dx, 0.5));
      expect(secondary.center.dx, closeTo(dialog.center.dx, 0.5));
    });
  }
}
