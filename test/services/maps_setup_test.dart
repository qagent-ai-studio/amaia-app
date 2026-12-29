import 'package:amaia/services/maps_setup.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void answer(Future<Object?> Function() result) =>
      messenger.setMockMethodCallHandler(MapsSetup.channel, (call) {
        calls.add(call);
        return result();
      });

  void env({String android = '', String ios = ''}) =>
      dotenv.loadFromString(envString: '''
VERSION=1.0.0
GOOGLE_MAPS_KEY_ANDROID=$android
GOOGLE_MAPS_KEY_IOS=$ios
''');

  setUp(calls.clear);

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(MapsSetup.channel, null);
  });

  test('Android solo necesita su clave', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    env(android: 'clave-android');
    expect(await MapsSetup.prepare(), isTrue);
    env(ios: 'clave-ios');
    expect(await MapsSetup.prepare(), isFalse);
    expect(calls, isEmpty);
  });

  test('iOS entrega su clave antes de mostrar el mapa', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    env(ios: 'clave-ios');
    answer(() async => true);
    expect(await MapsSetup.prepare(), isTrue);
    expect(calls.single.method, 'setMapsKey');
    expect(calls.single.arguments, 'clave-ios');
  });

  test('iOS sin clave no llama a la plataforma', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    env(android: 'clave-android');
    answer(() async => true);
    expect(await MapsSetup.prepare(), isFalse);
    expect(calls, isEmpty);
  });

  test('iOS no muestra el mapa si la plataforma falla', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    env(ios: 'clave-ios');
    answer(() async => false);
    expect(await MapsSetup.prepare(), isFalse);
    answer(() => throw PlatformException(code: 'error'));
    expect(await MapsSetup.prepare(), isFalse);
    messenger.setMockMethodCallHandler(MapsSetup.channel, null);
    expect(await MapsSetup.prepare(), isFalse);
  });
}
