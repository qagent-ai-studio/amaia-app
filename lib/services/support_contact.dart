import 'dart:io' show Platform;

import 'package:amaia/services/amaia_phone.dart';
import 'package:amaia/services/call-service.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:url_launcher/url_launcher.dart';

typedef SupportCaller = Future<void> Function(String phoneNumber);

typedef SupportLauncher = Future<bool> Function(Uri uri, LaunchMode mode);

class SupportContact {
  const SupportContact({
    required this.phone,
    required this.whatsApp,
    SupportCaller? call,
    SupportLauncher? launch,
  })  : _call = call,
        _launch = launch ?? _launchUrl;

  factory SupportContact.fromEnv({
    SupportCaller? call,
    SupportLauncher? launch,
  }) =>
      SupportContact(
        phone: dotenv.env['CONTACT_PHONE']?.trim() ?? '',
        whatsApp: dotenv.env['CONTACT_WHATSAPP']?.trim() ?? '',
        call: call,
        launch: launch,
      );

  static const String whatsAppMessage = 'Hola, necesito ayuda con AMAIA';

  final String phone;
  final String whatsApp;
  final SupportCaller? _call;
  final SupportLauncher _launch;

  bool get hasPhone => phone.isNotEmpty;

  bool get hasWhatsApp => whatsApp.isNotEmpty;

  Future<bool> call() async {
    final number = amaiaPhone(phone);
    try {
      final caller = _call ?? (Platform.isAndroid ? _callPhone : null);
      if (caller == null) {
        return await _launch(
            Uri(scheme: 'tel', path: number), LaunchMode.platformDefault);
      }
      await caller(number);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openWhatsApp() async {
    final number = amaiaPhone(whatsApp).substring(1);
    final text = Uri.encodeComponent(whatsAppMessage);
    try {
      return await _launch(Uri.parse('https://wa.me/$number?text=$text'),
          LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<void> _callPhone(String phoneNumber) =>
      CallService().call(phoneNumber: phoneNumber);

  static Future<bool> _launchUrl(Uri uri, LaunchMode mode) =>
      launchUrl(uri, mode: mode);
}
