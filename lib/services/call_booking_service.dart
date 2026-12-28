import 'package:amaia/services/amaia_phone.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

enum CallBookingResult { opened, noPhone, notConfigured, failed }

typedef CallBookingLauncher = Future<bool> Function(Uri uri, LaunchMode mode);

class CallBookingService {
  CallBookingService({
    required this.baseUrl,
    required Future<String?> Function() phone,
    required Future<String?> Function() name,
    CallBookingLauncher? launch,
  })  : _phone = phone,
        _name = name,
        _launch = launch ?? _launchUrl;

  factory CallBookingService.fromEnv() => CallBookingService(
        baseUrl: dotenv.env['URL_BOOKING_CALENDAR'] ?? '',
        phone: () => _preference('phone'),
        name: () => _preference('name'),
      );

  final String baseUrl;
  final Future<String?> Function() _phone;
  final Future<String?> Function() _name;
  final CallBookingLauncher _launch;

  Future<Uri?> bookingUri() async {
    final base = Uri.tryParse(baseUrl.trim());
    if (base == null || !base.hasScheme || base.host.isEmpty) return null;
    final phone = await _phone();
    if (phone == null) return null;
    final name = await _name();
    final international = amaiaPhone(phone);
    return base.replace(queryParameters: {
      ...base.queryParameters,
      if (name != null) 'name': name,
      'attendeePhoneNumber': international,
      'metadata[phone]': international,
    });
  }

  Future<CallBookingResult> open() async {
    final base = Uri.tryParse(baseUrl.trim());
    if (base == null || !base.hasScheme || base.host.isEmpty) {
      return CallBookingResult.notConfigured;
    }
    final uri = await bookingUri();
    if (uri == null) return CallBookingResult.noPhone;
    if (await _tryLaunch(uri, LaunchMode.inAppBrowserView)) {
      return CallBookingResult.opened;
    }
    if (await _tryLaunch(uri, LaunchMode.externalApplication)) {
      return CallBookingResult.opened;
    }
    return CallBookingResult.failed;
  }

  Future<bool> _tryLaunch(Uri uri, LaunchMode mode) async {
    try {
      return await _launch(uri, mode);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _launchUrl(Uri uri, LaunchMode mode) =>
      launchUrl(uri, mode: mode);

  static Future<String?> _preference(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(key)?.trim();
    return value == null || value.isEmpty ? null : value;
  }
}
