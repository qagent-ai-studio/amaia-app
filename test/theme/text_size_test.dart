import 'package:amaia/theme/text_size.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(() => TextSizeSetting.current.value = TextSize.normal);

  test('sin preferencia guardada usa Normal', () async {
    SharedPreferences.setMockInitialValues({});
    await TextSizeSetting.load();
    expect(TextSizeSetting.current.value, TextSize.normal);
  });

  test('recupera el tamaño guardado', () async {
    SharedPreferences.setMockInitialValues({TextSizeSetting.key: 'muyGrande'});
    await TextSizeSetting.load();
    expect(TextSizeSetting.current.value, TextSize.muyGrande);
  });

  test('un valor desconocido vuelve a Normal', () async {
    SharedPreferences.setMockInitialValues({TextSizeSetting.key: 'enorme'});
    await TextSizeSetting.load();
    expect(TextSizeSetting.current.value, TextSize.normal);
  });

  test('elegir un tamaño lo guarda para la proxima apertura', () async {
    SharedPreferences.setMockInitialValues({});
    await TextSizeSetting.select(TextSize.grande);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(TextSizeSetting.key), 'grande');
    TextSizeSetting.current.value = TextSize.normal;
    await TextSizeSetting.load();
    expect(TextSizeSetting.current.value, TextSize.grande);
  });
}
