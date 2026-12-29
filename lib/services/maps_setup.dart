import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class MapsSetup {
  static const MethodChannel channel =
      MethodChannel('com.mistatas.amaia.shared');
  static const String setKeyMethod = 'setMapsKey';

  static Future<bool> prepare() async {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _key('GOOGLE_MAPS_KEY_ANDROID').isNotEmpty;
      case TargetPlatform.iOS:
        final key = _key('GOOGLE_MAPS_KEY_IOS');
        if (key.isEmpty) return false;
        try {
          return await channel.invokeMethod<bool>(setKeyMethod, key) ?? false;
        } on PlatformException {
          return false;
        } on MissingPluginException {
          return false;
        }
      default:
        return false;
    }
  }

  static String _key(String name) => dotenv.env[name]?.trim() ?? '';
}
