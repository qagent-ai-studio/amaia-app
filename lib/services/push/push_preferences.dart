import 'package:amaia/services/amaia_phone.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class PushPreferences {
  Future<String?> phone();

  Future<bool> permissionRequested();

  Future<void> setPermissionRequested();

  Future<String?> registrationId();

  Future<void> setRegistrationId(String id);
}

class SharedPushPreferences implements PushPreferences {
  static const String _permissionKey = 'push_permission_requested';
  static const String _registrationKey = 'push_registration_id';

  @override
  Future<String?> phone() async {
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('phone');
    return phone == null || phone.isEmpty ? null : amaiaPhone(phone);
  }

  @override
  Future<bool> permissionRequested() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_permissionKey) ?? false;
  }

  @override
  Future<void> setPermissionRequested() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_permissionKey, true);
  }

  @override
  Future<String?> registrationId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_registrationKey);
  }

  @override
  Future<void> setRegistrationId(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_registrationKey, id);
  }
}
