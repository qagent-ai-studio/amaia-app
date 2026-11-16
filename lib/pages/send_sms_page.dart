import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:amaia/services/call-service.dart';
import 'package:amaia/pages/send_sms_view.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:amaia/services/geolocation-service.dart';
import 'package:amaia/services/sms-service.dart';
import 'package:vibration/vibration.dart';
import 'dart:developer';

class SendSmsPage extends StatelessWidget {
  const SendSmsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: AppTheme.builder,
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: const Scaffold(
        body: SafeArea(child: _SendSms()),
      ),
    );
  }
}

class _SendSms extends StatefulWidget {
  const _SendSms();

  @override
  State<_SendSms> createState() => _SendSmsState();
}

class _SendSmsState extends State<_SendSms>
    with SingleTickerProviderStateMixin {
  String phoneAgent = dotenv.env['RECIPIENTS_CALL_EMERGENCY'] as String;
  List<String> recipients =
      dotenv.env['LIST_RECIPIENTS_SMS_EMERGENCY']?.split(',') as List<String>;
  bool isButtonDisabled = false;
  bool statusSendAll = false;
  String _name = '';
  GeolocationService locationStream = GeolocationService();

  @override
  void initState() {
    super.initState();
    _getNameFromStoreLocal();
    callPeriodStream();
  }

  @override
  void dispose() {
    locationStream.stopLocationUpdates();
    super.dispose();
  }

  void callPeriodStream() async {
    try {
      await locationStream.requestLocationPermission();
      locationStream.pediodStreamGeo();
    } catch (error) {
      _alertSnackBar(type: 'error', msg: error.toString());
    }
  }

  _alertSnackBar({required String type, required String msg}) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              type == 'success' ? AppColors.successFill : AppColors.dangerFill,
          content: Text(msg),
          duration: const Duration(milliseconds: 5000),
          width: 280.0,
          padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 15),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5.0),
          ),
          elevation: 3,
        ),
      );
    }
  }

  Future<void> _getNameFromStoreLocal() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _name = prefs.getString('name')!;
    });
  }

  Future<void> _playNotificationSoundAndVibrate() async {
    try {

      bool? hasVibrator = await Vibration.hasVibrator();

      if (hasVibrator == true) {

        await Vibration.vibrate(
          pattern: [0, 500, 200, 500],
          intensities: [0, 255, 0, 255],
        );
      }

      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 200));
      await HapticFeedback.heavyImpact();
    } catch (e) {

      debugPrint('Error al reproducir sonido o vibración: $e');
    }
  }

  Future<void> _sendSMS() async {
    setState(() {
      statusSendAll = true;
      isButtonDisabled = true;
    });

    String geo = await locationStream.getNameFromStoreLocal();
    
    Codec<String, String> stringToBase64 = utf8.fuse(base64);

    String geoencoded = stringToBase64.encode(geo);

    try {
      await SmsService().sms(geoencoded, recipients);

      await _playNotificationSoundAndVibrate();

      _alertSnackBar(type: 'success', msg: 'SMS de ayuda enviado con éxito!');
    } catch (error) {
      _alertSnackBar(type: 'error', msg: error.toString());
    }

    await Future.delayed(const Duration(seconds: 1));

    try {
      await CallService().call(phoneNumber: phoneAgent);
    } catch (error) {
      _alertSnackBar(type: 'error', msg: error.toString());
    }

    setState(() {
      statusSendAll = false;
      isButtonDisabled = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SendSmsView(
      name: _name,
      isSending: statusSendAll,
      onSosPressed: isButtonDisabled ? null : _sendSMS,
    );
  }
}
