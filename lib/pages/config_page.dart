import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/services/background-service.dart';
import 'package:amaia/services/call-service.dart';
import 'package:amaia/services/geolocation-service.dart';
import 'package:amaia/services/sms-service.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/app_logo.dart';
import 'package:amaia/widgets/text_size_card.dart';
import 'package:amaia/widgets/version_label.dart';
import 'package:amaia/widgets/location_check_result.dart';
import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:amaia/pages/ble_button/bloc/ble_button_bloc.dart';
import 'package:amaia/pages/ble_button/data/ble_button_repository.dart';
import 'package:amaia/pages/ble_button/presentation/scan_page.dart';

class ConfigPage extends StatelessWidget {
  const ConfigPage({super.key});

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
        body: SafeArea(child: _Config()),
      ),
    );
  }
}

class _Config extends StatefulWidget {
  const _Config();

  @override
  State<_Config> createState() => _ConfigState();
}

class _ConfigState extends State<_Config> {
  bool statusSendLocation = false;

  _alertSnackBar({required String type, required String msg}) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              type == 'success' ? AppColors.successFill : AppColors.dangerFill,
          content: Text(msg),
          duration: const Duration(milliseconds: 5000),
          width: 280.0,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(5.0),
          ),
          elevation: 3,
        ),
      );
    }
  }

  Future<void> _callExecutive() async {
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) => RepositoryProvider<BleButtonRepository>(
          create: (_) => BleButtonRepositoryImpl(),
          child: BlocProvider(
            create: (context) => BleButtonBloc(
              repository: context.read<BleButtonRepository>(),
            ),
            child: const ScanPage(),
          ),
        ),
      ),
    );
  }

  Future<void> _showMyDialog(String origin) async {
    String statusOrigin = '';

    try {
      if (origin == 'CALL') {
        statusOrigin = await CallService().checkCall();
      } else if (origin == 'SMS') {
        statusOrigin = await SmsService().checkSms();
      } else {
        statusOrigin = await GeolocationService().checkGeo();
      }

      if (context.mounted) {
        showDialog<String>(
            context: context,
            barrierLabel: 'Cerrar',
            builder: (BuildContext context) => AlertDialog(
                  scrollable: true,
                  title: const Text('Validador de Permiso'),
                  content: Text('$origin: $statusOrigin'),
                  actions: [
                    AppDialogActions(
                      children: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.pop(context, 'OK'),
                          child: const Text('Cerrar'),
                        ),
                      ],
                    ),
                  ],
                ));
      }
    } catch (error) {
      _alertSnackBar(
          type: 'error', msg: error is String ? error : 'Permiso denegado!');
    }
  }

  Future<void> _checkCurrentLocation() async {
    setState(() {
      statusSendLocation = true;
    });

    try {
      await GeolocationService().checkCurrentGeo();
      if (context.mounted) {
        showDialog<String>(
            context: context,
            barrierLabel: 'Cerrar',
            builder: (BuildContext context) => AlertDialog(
                  scrollable: true,
                  title: const Text('Resultado de verificación'),
                  content: const Text(LocationCheckResult.verifiedMessage),
                  actions: [
                    AppDialogActions(
                      children: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.pop(context, 'OK'),
                          child: const Text('Cerrar'),
                        ),
                      ],
                    ),
                  ],
                ));
      }
    } catch (error) {
      _alertSnackBar(type: 'error', msg: error.toString());
    }

    setState(() {
      statusSendLocation = false;
    });
  }

  Future<void> _activeTask() async {
    try {
      await BackGroundService().getTasksFromNative();
    } catch (error) {
      _alertSnackBar(type: 'error', msg: 'Error en lista de tareas!');
    }
  }

  Future<void> _checkdisableBatteryOptimization() async {
    try {
      BackGroundService().disableBatteryOptimization();
    } catch (error) {
      _alertSnackBar(type: 'error', msg: 'Error en lista de tareas!');
    }
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 40, 10, 20),
        child: ListView(
          children: <Widget>[
            const AppLogo(),
            const SizedBox(height: 10),
            const VersionLabel(),
            cardExecutive(),
            const TextSizeCard(),
          ],
        ),
      ),
    );
  }

  Widget cardExecutive() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _callExecutive,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.infoTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.bluetooth_searching,
                      color: AppColors.info,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Configuración de dispositivos',
                          style: AppTextStyles.bodyStrong
                              .copyWith(color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Configura acá tus dispositivos BLE',
                          style: AppTextStyles.secondary
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.textSecondary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
