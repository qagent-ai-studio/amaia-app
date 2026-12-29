import 'package:amaia/pages/check_step_phone_page.dart';
import 'package:amaia/pages/home_page.dart';
import 'package:amaia/pages/info_page.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/location_check_result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'a11y_harness.dart';

final Position _position = Position(
  latitude: -33.45,
  longitude: -70.66,
  timestamp: DateTime(2027),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

class _FakeMap extends StatefulWidget {
  const _FakeMap({required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_FakeMap> createState() => _FakeMapState();
}

class _FakeMapState extends State<_FakeMap> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onCreated());
  }

  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('interior del mapa'));
}

void main() {
  setUpAll(loadTestEnv);

  void expectNoCoordinates() {
    for (final text in ['33.45', '70.66', 'Coordenadas']) {
      expect(find.textContaining(text), findsNothing);
    }
  }

  group('LocationCheckResult', () {
    late List<LatLng> targets;
    late List<double> zooms;
    setUp(() {
      targets = [];
      zooms = [];
    });

    Widget dialog({Future<bool> Function()? prepare, bool ready = true}) =>
        MaterialApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: Scaffold(
            body: AlertDialog(
              scrollable: true,
              insetPadding: LocationCheckResult.dialogInsets,
              title: const Text('Resultado de verificación'),
              content: LocationCheckResult(
                latitude: -33.45,
                longitude: -70.66,
                prepareMap: prepare ?? () async => true,
                mapBuilder: (target, onReady) {
                  targets.add(target);
                  return _FakeMap(
                    onCreated: () {
                      if (ready) onReady((zoom) async => zooms.add(zoom));
                    },
                  );
                },
              ),
              actions: [
                TextButton(onPressed: () {}, child: const Text('Cerrar')),
              ],
            ),
          ),
        );

    testWidgets('muestra el mapa en la ubicacion, sin coordenadas',
        (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(dialog());
      await tester.pump();
      expect(targets.first, const LatLng(-33.45, -70.66));
      expect(find.text(LocationCheckResult.verifiedMessage), findsOneWidget);
      expectNoCoordinates();
    });

    testWidgets('sin mapa disponible muestra solo el texto', (tester) async {
      configureScreen(tester);
      await tester.pumpWidget(dialog(prepare: () async => false));
      await tester.pump();
      expect(targets, isEmpty);
      expect(find.text(LocationCheckResult.verifiedMessage), findsOneWidget);
      expect(find.bySemanticsLabel(LocationCheckResult.mapLabel), findsNothing);
    });

    testWidgets('el mapa tiene un marcador y no recibe gestos directos',
        (tester) async {
      const target = LatLng(-33.45, -70.66);
      final map = LocationCheckResult.buildMap(target, (_) {}) as GoogleMap;
      expect(map.initialCameraPosition.target, target);
      expect(map.initialCameraPosition.zoom, 18);
      expect(map.markers.single.position, target);
      expect(map.scrollGesturesEnabled, isFalse);
      expect(map.zoomGesturesEnabled, isFalse);
      expect(map.liteModeEnabled, isTrue);
    });

    Future<void> pinch(WidgetTester tester,
        {required double from, required double to, Offset? at}) async {
      final center = at ?? tester.getCenter(find.byType(_FakeMap));
      final first = await tester.startGesture(center - Offset(0, from));
      final second = await tester.startGesture(center + Offset(0, from));
      for (var i = 1; i <= 10; i++) {
        final distance = from + (to - from) * i / 10;
        await first.moveTo(center - Offset(0, distance));
        await second.moveTo(center + Offset(0, distance));
        await tester.pump();
      }
      await first.up();
      await second.up();
      await tester.pump();
    }

    ScrollPosition scroll(WidgetTester tester) => tester
        .state<ScrollableState>(find
            .ancestor(
                of: find.byType(LocationCheckResult),
                matching: find.byType(Scrollable))
            .first)
        .position;

    testWidgets('separar los dedos acerca y juntarlos aleja', (tester) async {
      configureScreen(tester, size: const Size(360, 900));
      await tester.pumpWidget(dialog());
      await tester.pumpAndSettle();
      await pinch(tester, from: 120, to: 30);
      expect(zooms, [17, 16]);
      await pinch(tester, from: 30, to: 120);
      expect(zooms, [17, 16, 17, 18]);
    });

    testWidgets('el zoom respeta sus limites', (tester) async {
      configureScreen(tester, size: const Size(360, 900));
      await tester.pumpWidget(dialog());
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await pinch(tester, from: 30, to: 140);
      }
      expect(zooms.last, LocationCheckResult.maxZoom);
      for (var i = 0; i < 8; i++) {
        await pinch(tester, from: 140, to: 30);
      }
      expect(zooms.last, LocationCheckResult.minZoom);
    });

    testWidgets('un dedo desplaza el dialogo y dos cambian el zoom',
        (tester) async {
      configureScreen(tester, size: const Size(360, 400));
      await tester.pumpWidget(dialog());
      await tester.pumpAndSettle();
      expect(scroll(tester).maxScrollExtent, greaterThan(0));
      await tester.dragFrom(const Offset(180, 295), const Offset(0, -200));
      await tester.pumpAndSettle();
      final offset = scroll(tester).pixels;
      expect(offset, greaterThan(0));
      expect(zooms, isEmpty);
      await pinch(tester, from: 20, to: 60, at: const Offset(180, 200));
      expect(zooms.last, greaterThan(LocationCheckResult.initialZoom));
      expect(scroll(tester).pixels, offset);
    });

    testWidgets('sin el mapa creado el gesto no falla', (tester) async {
      configureScreen(tester, size: const Size(360, 900));
      await tester.pumpWidget(dialog(ready: false));
      await tester.pumpAndSettle();
      await pinch(tester, from: 30, to: 120);
      expect(zooms, isEmpty);
    });

    testWidgets('se lee titulo, confirmacion, mapa y boton', (tester) async {
      configureScreen(tester);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(dialog());
      await tester.pump();
      final order = readingOrder(tester);
      final positions = [
        'Resultado de verificación',
        LocationCheckResult.verifiedMessage,
        LocationCheckResult.mapLabel,
        'Cerrar',
      ].map((label) => indexOfLabel(order, label)).toList();
      expect(positions.first, isNonNegative);
      expect(positions, [...positions]..sort());
      expect(positions.toSet(), hasLength(4));
      expect(indexOfLabel(order, 'interior del mapa'), -1);
      handle.dispose();
    });

    testWidgets('etiquetas, contraste y escala', (tester) async {
      await expectScreenAccessible(tester, dialog);
    });
  });

  group('Info', () {
    Future<void> verify(
        WidgetTester tester, Future<Position> Function() check) async {
      configureScreen(tester, size: const Size(720, 1600));
      await tester.pumpWidget(InfoPage(checkLocation: check));
      await tester.pump();
      await tester.tap(find.text('Verificar'));
      await tester.pumpAndSettle();
    }

    testWidgets('muestra el resultado y se cierra', (tester) async {
      await verify(tester, () async => _position);
      expect(find.byType(LocationCheckResult), findsOneWidget);
      expectNoCoordinates();
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationCheckResult), findsNothing);
    });

    testWidgets('si falla avisa y no abre el resultado', (tester) async {
      await verify(tester, () => Future.error('Permiso denegado'));
      expect(find.text('Permiso denegado'), findsOneWidget);
      expect(find.byType(LocationCheckResult), findsNothing);
    });
  });

  group('verificacion inicial', () {
    Future<void> verify(
        WidgetTester tester, Future<Position> Function() check) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      configureScreen(tester, size: const Size(720, 1600));
      await tester
          .pumpWidget(CheckPhoneStepPage(initialStep: 2, checkLocation: check));
      await tester.pump();
      await tester.tap(find.text('Verificar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      debugDefaultTargetPlatformOverride = null;
    }

    testWidgets('muestra el resultado y permite finalizar', (tester) async {
      await verify(tester, () async => _position);
      expect(find.byType(LocationCheckResult), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Finalizar'), findsOneWidget);
      expectNoCoordinates();

      await tester.tap(find.widgetWithText(TextButton, 'Finalizar'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HomePage), findsOneWidget);
    });

    testWidgets('si falla avisa y no abre el resultado', (tester) async {
      await verify(tester, () => Future.error('Permiso denegado'));
      expect(find.text('Permiso denegado'), findsOneWidget);
      expect(find.byType(LocationCheckResult), findsNothing);
    });
  });
}
