import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/services/background-service.dart';
import 'package:amaia/services/call-service.dart';
import 'package:amaia/services/geolocation-service.dart';
import 'package:amaia/services/sms-service.dart';
import 'package:amaia/services/support_contact.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/app_logo.dart';
import 'package:amaia/widgets/location_check_result.dart';
import 'package:amaia/widgets/version_label.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show Position;

class InfoPage extends StatelessWidget {
  const InfoPage({super.key, this.support, this.checkLocation});

  final SupportContact? support;
  final Future<Position> Function()? checkLocation;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: AppTheme.builder,
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: Scaffold(
        body: SafeArea(
            child: _Info(
          support: support ?? SupportContact.fromEnv(),
          checkLocation: checkLocation ?? GeolocationService().checkCurrentGeo,
        )),
      ),
    );
  }
}

class _Info extends StatefulWidget {
  const _Info({required this.support, required this.checkLocation});

  final SupportContact support;
  final Future<Position> Function() checkLocation;

  @override
  State<_Info> createState() => _InfoState();
}

class _InfoState extends State<_Info> {
  bool statusSendLocation = false;

  _alertSnackBar({required String type, required String msg}) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              type == 'success' ? AppColors.successFill : AppColors.dangerFill,
          content: Text(msg),
          duration: const Duration(milliseconds: 5000),
          width: 280.0, // Width of the SnackBar.
          padding: const EdgeInsets.symmetric(
              horizontal: 10, // Inner padding for SnackBar content.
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

  Future<void> _callSupport() async {
    final called = await widget.support.call();
    if (!mounted || called) return;
    _alertSnackBar(
        type: 'error', msg: 'No se pudo iniciar la llamada a soporte.');
  }

  Future<void> _openSupportWhatsApp() async {
    final opened = await widget.support.openWhatsApp();
    if (!mounted || opened) return;
    _alertSnackBar(type: 'error', msg: 'No se pudo abrir WhatsApp.');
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
      final position = await widget.checkLocation();
      if (context.mounted) {
        showDialog<String>(
            context: context,
            barrierLabel: 'Cerrar',
            builder: (BuildContext context) => AlertDialog(
                  scrollable: true,
                  insetPadding: LocationCheckResult.dialogInsets,
                  title: const Text('Resultado de verificación'),
                  content: LocationCheckResult(
                    latitude: position.latitude,
                    longitude: position.longitude,
                  ),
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
            const SizedBox(height: 20),
            ListTile(
              contentPadding: const EdgeInsets.fromLTRB(15, 10, 25, 0),
              subtitle: Text(
                'Somos Mistatas, líderes en seguridad para personas mayores. Nuestra app AMAIA te conecta con tu red de apoyo ante una emergencia.',
                textAlign: AppTheme.paragraphAlign(context),
              ),
            ),
            if (widget.support.hasPhone || widget.support.hasWhatsApp)
              cardSupport(),
            cardPermissions(),
            cardCheckLocation(),
          ],
        ),
      ),
    );
  }

  Widget cardSupport() {
    final support = widget.support;
    final showIcon = MediaQuery.textScaleFactorOf(context) < 2.0;
    return _infoCard(
      color: AppColors.brandFill,
      icon: Icons.call,
      title: 'Para hablar con soporte técnico',
      subtitle: [
        'Si necesitas ayuda con AMAIA, contáctanos:',
        if (support.hasPhone) 'Teléfono: ${support.phone}',
        if (support.hasWhatsApp) 'WhatsApp: ${support.whatsApp}',
      ].join('\n'),
      actions: [
        if (support.hasPhone)
          _cardTextButton(label: 'Llamar', onPressed: _callSupport),
        if (support.hasWhatsApp)
          _cardTextButton(label: 'WhatsApp', onPressed: _openSupportWhatsApp),
      ],
      showIcon: showIcon,
    );
  }

  Widget cardPermissions() {
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final showIcon = MediaQuery.textScaleFactorOf(context) < 2.0;
    return _infoCard(
      color: AppColors.infoFill,
      icon: Icons.settings,
      title: 'Permisos requeridos',
      subtitle: isAndroid
          ? 'AMAIA necesita permisos de llamadas, SMS y ubicación para enviar correctamente tus alertas de emergencia.'
          : 'AMAIA necesita permiso de ubicación para enviar correctamente tus alertas de emergencia.',
      alignment:
          isAndroid ? MainAxisAlignment.spaceBetween : MainAxisAlignment.end,
      actions: [
        if (isAndroid)
          _cardTextButton(
              label: 'Llamada', onPressed: () => _showMyDialog('CALL')),
        _cardTextButton(
            label: 'Geolocalización', onPressed: () => _showMyDialog('GEO')),
        if (isAndroid)
          _cardTextButton(label: 'SMS', onPressed: () => _showMyDialog('SMS')),
      ],
      showIcon: showIcon,
    );
  }

  Widget cardCheckLocation() {
    final showIcon = MediaQuery.textScaleFactorOf(context) < 2.0;
    return _infoCard(
      color: AppColors.successFill,
      icon: Icons.location_pin,
      title: 'Verificar Geolocalización',
      subtitle:
          'Prueba la geolocalización de tu dispositivo para calibrar proximidad.',
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            elevation: 6,
          ),
          onPressed: statusSendLocation ? null : _checkCurrentLocation,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (statusSendLocation)
                const SizedBox.square(
                  dimension: 20,
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.onFill),
                  ),
                ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  !statusSendLocation ? 'Verificar' : 'Verificando ...',
                  textAlign: TextAlign.right,
                  style: AppTextStyles.bodyStrong
                      .copyWith(color: AppColors.onFill),
                ),
              ),
            ],
          ),
        ),
      ],
      showIcon: showIcon,
    );
  }

  Widget cardBackground() {
    return _infoCard(
      color: AppColors.infoFill,
      icon: Icons.settings,
      title: 'Permisos requeridos',
      subtitle:
          'Esta aplicación, requiere de los permisos de Llamada, SMS y Geolocalización. Si no los tiene autorizados, no podrá enviar la alerta de emergencia correspondiente.\n Favor de validar los permisos y autorizarlos',
      alignment: MainAxisAlignment.spaceBetween,
      actions: [
        _cardTextButton(
          label: 'Quitar optimización',
          onPressed: _checkdisableBatteryOptimization,
        ),
        _cardTextButton(label: 'Tareas activas', onPressed: _activeTask),
      ],
    );
  }

  Widget _infoCard({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> actions,
    MainAxisAlignment alignment = MainAxisAlignment.end,
    bool showIcon = true,
  }) {
    // Los textos (título + subtítulo) SIEMPRE se muestran.
    // Solo el ícono se oculta al zoom 200%+ para evitar redundancia.
    final showLeadingIcon =
        showIcon && MediaQuery.textScaleFactorOf(context) < 2.0;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(15),
      elevation: 5,
      color: color,
      child: Column(
        children: [
          // ListTile SEMPRE visible con sus textos
          MergeSemantics(
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(15, 10, 25, 0),
              title: Text(
                title,
                style:
                    AppTextStyles.titleSmall.copyWith(color: AppColors.onFill),
              ),
              subtitle: Text(
                subtitle,
                style: AppTextStyles.body.copyWith(color: AppColors.onFill),
              ),
              // Solo el ícono lateral cambia según zoom
              leading:
                  showLeadingIcon ? Icon(icon, color: AppColors.onFill) : null,
            ),
          ),
          // Botones: en fila horizontal (zoom normal) o columna (zoom 200%+)
          SizedBox(
            width: double.infinity,
            child: MediaQuery.textScaleFactorOf(context) < 2.0
                ? OverflowBar(
                    alignment: alignment,
                    overflowAlignment: OverflowBarAlignment.center,
                    children: actions,
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: actions,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _cardTextButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return TextButton(
      style: TextButton.styleFrom(foregroundColor: AppColors.onFill),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}
