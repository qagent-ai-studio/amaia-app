import 'dart:math' as math;

import 'package:amaia/services/maps_setup.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

typedef MapZoom = Future<void> Function(double zoom);
typedef LocationMapBuilder = Widget Function(
    LatLng target, ValueChanged<MapZoom> onReady);

class LocationCheckResult extends StatefulWidget {
  const LocationCheckResult({
    super.key,
    required this.latitude,
    required this.longitude,
    this.prepareMap = MapsSetup.prepare,
    this.mapBuilder = buildMap,
  });

  static const String verifiedMessage = 'Ubicación verificada correctamente.';
  static const String mapLabel = 'Mapa con tu ubicación actual';
  static const double mapHeight = 320;
  static const double initialZoom = 18;
  static const double minZoom = 10;
  static const double maxZoom = 19;
  static const EdgeInsets dialogInsets =
      EdgeInsets.symmetric(horizontal: 16, vertical: 24);

  final double latitude;
  final double longitude;
  final Future<bool> Function() prepareMap;
  final LocationMapBuilder mapBuilder;

  static Widget buildMap(LatLng target, ValueChanged<MapZoom> onReady) =>
      GoogleMap(
        initialCameraPosition:
            CameraPosition(target: target, zoom: initialZoom),
        onMapCreated: (controller) => onReady((zoom) =>
            controller.animateCamera(CameraUpdate.newLatLngZoom(target, zoom))),
        markers: {
          Marker(markerId: const MarkerId('location'), position: target),
        },
        liteModeEnabled: defaultTargetPlatform == TargetPlatform.android,
        mapToolbarEnabled: false,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        compassEnabled: false,
        rotateGesturesEnabled: false,
        scrollGesturesEnabled: false,
        tiltGesturesEnabled: false,
        zoomGesturesEnabled: false,
      );

  @override
  State<LocationCheckResult> createState() => _LocationCheckResultState();
}

class _LocationCheckResultState extends State<LocationCheckResult> {
  late final Future<bool> _mapReady;
  MapZoom? _applyZoom;
  double _zoom = LocationCheckResult.initialZoom;
  double _pinchStartZoom = LocationCheckResult.initialZoom;
  bool _applyingZoom = false;

  @override
  void initState() {
    super.initState();
    _mapReady = widget.prepareMap();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          LocationCheckResult.verifiedMessage,
          style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
        ),
        FutureBuilder<bool>(
          future: _mapReady,
          builder: (context, snapshot) =>
              snapshot.data == true ? _map() : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _map() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        container: true,
        image: true,
        label: LocationCheckResult.mapLabel,
        child: ExcludeSemantics(
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              _PinchGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<_PinchGestureRecognizer>(
                _PinchGestureRecognizer.new,
                (recognizer) => recognizer
                  ..onStart = _onPinchStart
                  ..onUpdate = _onPinchUpdate,
              ),
            },
            child: IgnorePointer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: double.maxFinite,
                  height: LocationCheckResult.mapHeight,
                  child: widget.mapBuilder(
                      LatLng(widget.latitude, widget.longitude),
                      (applyZoom) => _applyZoom = applyZoom),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _onPinchStart(ScaleStartDetails details) => _pinchStartZoom = _zoom;

  void _onPinchUpdate(ScaleUpdateDetails details) {
    if (details.pointerCount < 2 || details.scale <= 0) return;
    final zoom = (_pinchStartZoom + math.log(details.scale) / math.ln2)
        .roundToDouble()
        .clamp(LocationCheckResult.minZoom, LocationCheckResult.maxZoom);
    if (zoom == _zoom) return;
    _zoom = zoom;
    _syncZoom();
  }

  Future<void> _syncZoom() async {
    final applyZoom = _applyZoom;
    if (applyZoom == null || _applyingZoom) return;
    _applyingZoom = true;
    try {
      double applied;
      do {
        applied = _zoom;
        await applyZoom(applied);
      } while (mounted && applied != _zoom);
    } finally {
      _applyingZoom = false;
    }
  }
}

class _PinchGestureRecognizer extends ScaleGestureRecognizer {
  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (event is PointerDownEvent && pointerCount >= 2) {
      resolve(GestureDisposition.accepted);
    }
  }
}
