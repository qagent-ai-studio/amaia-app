import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TextSize {
  normal('Normal', 1.0),
  grande('Grande', 1.25),
  muyGrande('Muy grande', 1.5);

  const TextSize(this.label, this.factor);

  final String label;
  final double factor;

  static TextSize fromName(String? name) => TextSize.values.firstWhere(
        (size) => size.name == name,
        orElse: () => TextSize.normal,
      );
}

abstract final class TextSizeSetting {
  static const String key = 'text_size';

  static final ValueNotifier<TextSize> current = ValueNotifier(TextSize.normal);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    current.value = TextSize.fromName(prefs.getString(key));
  }

  static Future<void> select(TextSize size) async {
    current.value = size;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, size.name);
  }
}
