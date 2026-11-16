import 'package:amaia/pages/ble_button/bloc/ble_button_bloc.dart';
import 'package:amaia/pages/ble_button/domain/button_press_log.dart';
import 'package:amaia/pages/ble_button/domain/models.dart';
import 'package:amaia/pages/ble_button/domain/saved_device.dart';
import 'package:amaia/pages/ble_button/presentation/device_page.dart';
import 'package:amaia/pages/ble_button/presentation/logs_page.dart';
import 'package:amaia/pages/ble_button/presentation/permissions_page.dart';
import 'package:amaia/pages/ble_button/presentation/scan_page.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/adv_interval_dialog.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/battery_card.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/button_press_card.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/password_dialog.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/reset_confirm_dialog.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/section_header.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/settings_card.dart';
import 'package:amaia/pages/ble_button/presentation/widgets/tx_power_dialog.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/scrollable_value_text.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'a11y_harness.dart';

class MockBleBloc extends MockBloc<BleButtonEvent, BleButtonState>
    implements BleButtonBloc {}

const _mac = 'AA:BB:CC:DD:EE:FF';

const _info = DeviceInfo(
  deviceName: 'MK Button',
  firmwareVersion: '1.0',
  hardwareVersion: '1.0',
  batteryPercent: 15,
  advIntervalMs: 500,
  txPower: 0,
  isPasswordEnabled: true,
);

Widget _themed(Widget home, {BleButtonState? state}) {
  final app = MaterialApp(
    theme: AppTheme.light,
    builder: AppTheme.builder,
    home: home,
  );
  if (state == null) return app;
  final bloc = MockBleBloc();
  whenListen(bloc, const Stream<BleButtonState>.empty(), initialState: state);
  return BlocProvider<BleButtonBloc>.value(value: bloc, child: app);
}

Widget _inScaffold(Widget child, {Color? background}) => _themed(
      Scaffold(
        backgroundColor: background ?? AppColors.scaffold,
        body: ListView(children: [child]),
      ),
    );

Widget _opener(Widget Function() dialog) => _themed(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => dialog(),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );

Future<void> _openDialog(WidgetTester tester) async {
  await tester.tap(find.text('Abrir'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void _expectScrollsHorizontally(WidgetTester tester, String value) {
  final finder = find.ancestor(
    of: find.text(value),
    matching: find.byType(ScrollableValueText),
  );
  expect(finder, findsWidgets);
}

void main() {
  final saved = SavedDevice(
    mac: _mac,
    name: 'Mi boton',
    password: 'x',
    lastConnectedAt: DateTime(2026, 1, 1),
  );
  const scanned = ScannedDevice(mac: _mac, name: 'Boton cercano', rssi: -70);
  Future<List<SavedDevice>> noSaved() async => [];

  group('widgets', () {
    testWidgets('SectionHeader', (tester) async {
      await expectScreenAccessible(
        tester,
        () => _inScaffold(const SectionHeader(
          icon: Icons.tune_rounded,
          title: 'Información del Dispositivo',
        )),
      );
    });

    for (final percent in [null, 90, 40, 10]) {
      testWidgets('BatteryCard $percent', (tester) async {
        await expectScreenAccessible(
          tester,
          () => _inScaffold(BatteryCard(percent: percent, onRefresh: () {})),
        );
      });
    }

    testWidgets('BatteryCard anuncia etiqueta y valor separados',
        (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
          _inScaffold(BatteryCard(percent: 74, onRefresh: () {})));
      await tester.pump();
      final node = semanticsInReadingOrder(tester)
          .firstWhere((data) => data.label == 'Batería');
      expect(node.value, '74%');
      handle.dispose();
    });

    testWidgets('SettingsCard', (tester) async {
      await expectScreenAccessible(
        tester,
        () => _inScaffold(SettingsCard(
          info: _info,
          onChangePassword: () {},
          onResetDevice: () {},
        )),
      );
    });

    for (final type in ['single', 'double', 'long']) {
      testWidgets('ButtonPressCard $type', (tester) async {
        await expectScreenAccessible(
          tester,
          () => _inScaffold(ButtonPressCard(
            lastPress: ButtonPressEvent(
              pressType: type,
              timestamp: DateTime(2026, 1, 1),
            ),
            notifyEnabled: true,
            onToggleNotify: (_) {},
          )),
        );
      });
    }

    testWidgets('ButtonPressCard vacio y etiqueta del interruptor',
        (tester) async {
      Widget build() => _inScaffold(ButtonPressCard(
            lastPress: null,
            notifyEnabled: false,
            onToggleNotify: (_) {},
          ));
      await expectScreenAccessible(tester, build);
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel('Escuchar presiones'), findsOneWidget);
      handle.dispose();
    });

    final dialogs = <String, Widget Function()>{
      'AdvIntervalDialog': () => const AdvIntervalDialog(currentIntervalMs: 500),
      'TxPowerDialog': () => const TxPowerDialog(currentTxPower: 0),
      'PasswordDialog': () => const PasswordDialog(),
      'ResetConfirmDialog': () => const ResetConfirmDialog(),
    };
    dialogs.forEach((name, dialog) {
      testWidgets(name, (tester) async {
        await expectScreenAccessible(
          tester,
          () => _opener(dialog),
          prepare: _openDialog,
        );
      });
    });
  });

  group('ScanPage', () {
    Widget page(BleButtonState state) => _themed(
          ScanPage(savedDevicesLoader: noSaved),
          state: state,
        );

    testWidgets('estado vacio', (tester) async {
      await expectScreenAccessible(
          tester, () => page(const BleButtonDisconnected()));
      expect(find.byTooltip('Volver'), findsOneWidget);
    });

    testWidgets('buscando', (tester) async {
      await expectScreenAccessible(
          tester, () => page(const BleButtonScanning()));
    });

    testWidgets('conectando', (tester) async {
      await expectScreenAccessible(
          tester, () => page(const BleButtonConnecting(mac: _mac)));
    });

    final list = BleButtonScanning(
      devices: const [
        scanned,
        ScannedDevice(mac: _mac, name: 'Medio', rssi: -50),
        ScannedDevice(mac: _mac, name: 'Lejos', rssi: -90),
      ],
      savedDevices: [saved],
    );

    testWidgets('lista de dispositivos', (tester) async {
      await expectScreenAccessible(tester, () => page(list));
    });

    testWidgets('las filas exponen sus textos y borrar sigue aparte',
        (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(page(list));
      await tester.pump();
      final order = readingOrder(tester);
      final savedRow = order.firstWhere((label) => label.contains('Mi boton'));
      expect(savedRow, contains(_mac));
      expect(savedRow, contains('Última conexión'));
      expect(order, contains('Eliminar dispositivo'));
      expect(savedRow, isNot(contains('Eliminar dispositivo')));
      final scannedRow =
          order.firstWhere((label) => label.contains('Boton cercano'));
      expect(scannedRow, contains(_mac));
      expect(scannedRow, contains('-70 dBm'));
      handle.dispose();
    });

    testWidgets('la MAC se desplaza horizontalmente', (tester) async {
      configureScreen(tester, scale: 2.0);
      await tester.pumpWidget(page(list));
      await tester.pump();
      _expectScrollsHorizontally(tester, _mac);
    });

    testWidgets('dialogo de contrasena', (tester) async {
      await expectScreenAccessible(
        tester,
        () => page(const BleButtonScanning(devices: [scanned])),
        prepare: (tester) async {
          await tester.tap(find.text('Boton cercano'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Conectar'), findsOneWidget);
        },
      );
    });

    testWidgets('dialogo de eliminar', (tester) async {
      await expectScreenAccessible(
        tester,
        () => page(list),
        prepare: (tester) async {
          await tester.tap(find.byTooltip('Eliminar dispositivo'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text('Eliminar'), findsOneWidget);
        },
      );
    });

    testWidgets('la barrera del dialogo se anuncia en espanol',
        (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(page(list));
      await tester.pump();
      await tester.tap(find.byTooltip('Eliminar dispositivo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final order = readingOrder(tester);
      expect(order, contains('Cerrar'));
      expect(order, isNot(contains('Dismiss')));
      handle.dispose();
    });
  });

  group('DevicePage', () {
    Widget page() => _themed(
          const DevicePage(mac: _mac),
          state: const BleButtonConnected(mac: _mac, deviceInfo: _info),
        );

    testWidgets('etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(tester, page);
    });

    testWidgets('sin informacion', (tester) async {
      await expectScreenAccessible(
        tester,
        () => _themed(
          const DevicePage(mac: _mac),
          state: const BleButtonConnected(mac: _mac),
        ),
      );
    });

    testWidgets('cargando', (tester) async {
      await expectScreenAccessible(
        tester,
        () => _themed(
          const DevicePage(mac: _mac),
          state: const BleButtonConnecting(mac: _mac),
        ),
      );
    });

    testWidgets('valores monoespaciados con desplazamiento', (tester) async {
      configureScreen(tester, scale: 2.0);
      await tester.pumpWidget(page());
      await tester.pump();
      _expectScrollsHorizontally(tester, _mac);
    });

    testWidgets('volver tiene etiqueta', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(page());
      await tester.pump();
      expect(readingOrder(tester), contains('Volver'));
      handle.dispose();
    });
  });

  group('PermissionsPage', () {
    void mockPermissions(WidgetTester tester, bool granted) {
      const channel = MethodChannel('com.example.app/mk_button');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => {
          'batteryOptimizationDisabled': granted,
          'notificationPermission': granted,
          'overlayPermission': granted,
        },
      );
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null));
    }

    for (final granted in [false, true]) {
      testWidgets('permisos concedidos: $granted', (tester) async {
        mockPermissions(tester, granted);
        await expectScreenAccessible(
          tester,
          () => _themed(const PermissionsPage()),
          prepare: (tester) async {
            await tester.pump();
            await tester.pump();
          },
        );
      });
    }

    testWidgets('la fila expone su estado', (tester) async {
      mockPermissions(tester, false);
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_themed(const PermissionsPage()));
      await tester.pump();
      await tester.pump();
      final data = semanticsInReadingOrder(tester)
          .firstWhere((node) => node.label.contains('Notificaciones'));
      expect(data.value, 'Pendiente');
      handle.dispose();
    });
  });

  group('LogsPage', () {
    Widget page(List<ButtonPressLog> logs) => _themed(LogsPage(
          mac: _mac,
          deviceName: 'MK Button',
          logsLoader: (_) async => logs,
        ));

    testWidgets('vacio', (tester) async {
      await expectScreenAccessible(tester, () => page(const []));
    });

    final logs = [
      for (final battery in [90, 30, 5, null])
        ButtonPressLog(
          mac: _mac,
          deviceName: 'MK Button',
          pressedAt: DateTime(2026, 1, 2, 3, 4),
          batteryPercent: battery,
        ),
    ];

    testWidgets('con registros', (tester) async {
      await expectScreenAccessible(tester, () => page(logs));
    });

    testWidgets('los registros se desplazan horizontalmente', (tester) async {
      configureScreen(tester, scale: 2.0);
      await tester.pumpWidget(page(logs));
      await tester.pump();
      _expectScrollsHorizontally(tester, '02/01/2026');
    });
  });
}
