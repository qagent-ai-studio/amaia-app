import 'package:amaia/services/call_booking_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

const _base =
    'https://cal.com/mistatas-comunicaciones-zxp42q/reserva-video-llamada';

class _Launcher {
  _Launcher(this.results);

  final Map<LaunchMode, Object> results;
  final List<(Uri, LaunchMode)> calls = [];

  Future<bool> call(Uri uri, LaunchMode mode) async {
    calls.add((uri, mode));
    final result = results[mode] ?? false;
    if (result is Exception) throw result;
    return result as bool;
  }
}

CallBookingService _service({
  String baseUrl = _base,
  String? phone = '912345678',
  String? name = 'María José Núñez',
  _Launcher? launcher,
}) {
  final launch = launcher ?? _Launcher({LaunchMode.inAppBrowserView: true});
  return CallBookingService(
    baseUrl: baseUrl,
    phone: () async => phone,
    name: () async => name,
    launch: launch.call,
  );
}

void main() {
  test('arma la URL con nombre, telefono y metadata', () async {
    final uri = await _service().bookingUri();

    expect(
      uri.toString(),
      '$_base?name=Mar%C3%ADa+Jos%C3%A9+N%C3%BA%C3%B1ez'
      '&attendeePhoneNumber=%2B56912345678'
      '&metadata%5Bphone%5D=%2B56912345678',
    );
    expect(uri!.queryParameters, {
      'name': 'María José Núñez',
      'attendeePhoneNumber': '+56912345678',
      'metadata[phone]': '+56912345678',
    });
  });

  test('sin nombre omite el parametro', () async {
    final uri = await _service(name: null).bookingUri();

    expect(uri!.queryParameters.containsKey('name'), isFalse);
    expect(uri.queryParameters['attendeePhoneNumber'], '+56912345678');
  });

  test('conserva los parametros que ya trae la URL base', () async {
    final uri = await _service(baseUrl: '$_base?lng=es').bookingUri();

    expect(uri!.queryParameters['lng'], 'es');
    expect(uri.queryParameters['metadata[phone]'], '+56912345678');
  });

  test('abre en el navegador integrado', () async {
    final launcher = _Launcher({LaunchMode.inAppBrowserView: true});

    final result = await _service(launcher: launcher).open();

    expect(result, CallBookingResult.opened);
    expect(
        launcher.calls.map((call) => call.$2), [LaunchMode.inAppBrowserView]);
  });

  test('si el integrado falla reintenta en el navegador externo', () async {
    final launcher = _Launcher({
      LaunchMode.inAppBrowserView: Exception('sin custom tabs'),
      LaunchMode.externalApplication: true,
    });

    final result = await _service(launcher: launcher).open();

    expect(result, CallBookingResult.opened);
    expect(launcher.calls.map((call) => call.$2),
        [LaunchMode.inAppBrowserView, LaunchMode.externalApplication]);
  });

  test('si ningun navegador abre devuelve error', () async {
    final launcher = _Launcher({});

    expect(await _service(launcher: launcher).open(), CallBookingResult.failed);
    expect(launcher.calls, hasLength(2));
  });

  test('sin telefono no abre nada', () async {
    final launcher = _Launcher({LaunchMode.inAppBrowserView: true});

    final result = await _service(phone: null, launcher: launcher).open();

    expect(result, CallBookingResult.noPhone);
    expect(launcher.calls, isEmpty);
  });

  test('sin URL configurada no abre nada', () async {
    for (final baseUrl in ['', '   ', 'no-es-una-url']) {
      final launcher = _Launcher({LaunchMode.inAppBrowserView: true});

      final result =
          await _service(baseUrl: baseUrl, launcher: launcher).open();

      expect(result, CallBookingResult.notConfigured);
      expect(launcher.calls, isEmpty);
    }
  });
}
