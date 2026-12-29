import 'dart:async';

import 'package:amaia/widgets/app_dialog_actions.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:amaia/pages/home_page.dart';
import 'package:amaia/services/alive/alive_bootstrap.dart';
import 'package:amaia/services/call-service.dart';
import 'package:amaia/services/geolocation-service.dart';
import 'package:amaia/services/push/push_bootstrap.dart';
import 'package:amaia/services/reminders/reminders_bootstrap.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:amaia/services/sms-service.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/app_logo.dart';
import 'package:amaia/widgets/location_check_result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:flutter_libphonenumber/flutter_libphonenumber.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class CheckPhoneStepPage extends StatelessWidget {
  const CheckPhoneStepPage(
      {super.key, this.initialStep = 0, this.checkLocation});

  @visibleForTesting
  final int initialStep;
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
            child: _CheckPhoneStep(
          initialStep: initialStep,
          checkLocation: checkLocation ?? GeolocationService().checkCurrentGeo,
        )),
      ),
    );
  }
}

class _CheckPhoneStep extends StatefulWidget {
  const _CheckPhoneStep(
      {required this.initialStep, required this.checkLocation});

  final int initialStep;
  final Future<Position> Function() checkLocation;

  @override
  State<_CheckPhoneStep> createState() => _CheckPhoneStepState();
}

class _CheckPhoneStepState extends State<_CheckPhoneStep> {
  late final PageController pageController =
      PageController(initialPage: widget.initialStep);
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _validatePhone = false;
  bool _validateName = false;
  bool loadValidateNumber = false;
  Object textStatusPermission = {
    'CALL': 'Verificar',
    'SMS': 'Verificar',
    'GEO': 'Verificar'
  };

  final _currentSelectedCountry = CountryWithPhoneCode(
      phoneCode: '56',
      countryCode: 'CL',
      exampleNumberMobileNational: '(2) 2123 4567',
      exampleNumberFixedLineNational: '(2) 2123 4567',
      phoneMaskMobileNational: '(0) 0000 0000',
      phoneMaskFixedLineNational: '(0) 0000 0000',
      exampleNumberMobileInternational: '+56 2 2123 4567',
      exampleNumberFixedLineInternational: '+56 2 2123 4567',
      phoneMaskMobileInternational: '+00 0 0000 0000',
      phoneMaskFixedLineInternational: '+00 0 0000 0000',
      countryName: 'Chile');

  @override
  void initState() {
    super.initState();
  }

  Future<void> _setPhoneFromStoreLocal(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('phone', phone);
    await pushService?.onPhoneValidated();
    unawaited(syncReminders(remindersRepository));
    unawaited(syncVideoCalls(videoCallsRepository));
    unawaited(startAlive());
  }

  Future<void> _setNameFromStoreLocal(String name) async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('name', name);
  }

  Future<void> _setActiveStoreLocal() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('active', '1');
  }

  Future<void> _showMyDialog(String origin) async {
    final Widget result;
    var textPermissions = textStatusPermission as Map<String, String>;

    setState(() {
      textPermissions[origin] = 'Verificando ...';
    });

    try {
      if (origin == 'CALL') {
        result = Text('$origin: ${await CallService().checkCall()}');
      } else if (origin == 'SMS') {
        result = Text('$origin: ${await SmsService().checkSms()}');
      } else {
        final position = await widget.checkLocation();
        result = LocationCheckResult(
          latitude: position.latitude,
          longitude: position.longitude,
        );
      }

      if (context.mounted) {
        showDialog<String>(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext context) => AlertDialog(
                  scrollable: true,
                  insetPadding: result is LocationCheckResult
                      ? LocationCheckResult.dialogInsets
                      : null,
                  title: const Text('Validador de Permiso'),
                  content: result,
                  actions: [
                    AppDialogActions(
                      children: <Widget>[
                        TextButton(
                          onPressed: () async {
                            setState(() {
                              textPermissions[origin] = 'Verificado';
                            });
                            if (origin == 'CALL' || origin == 'SMS') {
                              Navigator.pop(context, 'OK');
                            } else {
                              await Future.delayed(const Duration(seconds: 1));
                              Navigator.of(context).push(_createRoute());
                            }
                          },
                          child: Text(origin == 'CALL' || origin == 'SMS'
                              ? 'Cerrar'
                              : 'Finalizar'),
                        ),
                      ],
                    ),
                  ],
                ));
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.dangerFill,
            content: Text(error is String ? error : 'Permiso denegado!'),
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

      setState(() {
        textPermissions[origin] = 'Verificar';
      });
    }
  }

  Future<Null> _sendValidatorPhone(String phone) async {
    var parsePhone =
        phone.replaceAll(' ', '').replaceAll('(', '').replaceAll(')', '');

    if (parsePhone.isEmpty || parsePhone.length < 9) {
      setState(() {
        _validatePhone = true;
      });
    } else {
      setState(() {
        loadValidateNumber = true;
      });

      var url = Uri.parse(dotenv.env['URL_CHECK_PHONE'] as String);
      var headers = {'Content-Type': 'application/json'};
      var payload = jsonEncode(<String, String>{
        'phone': parsePhone,
      });

      var response = await http.post(
        url,
        body: payload,
        headers: headers,
        encoding: Encoding.getByName("utf-8"),
      );

      setState(() {
        loadValidateNumber = false;
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.successFill,
              content: const Text('Número válido!'),
              duration: const Duration(milliseconds: 3000),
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

        _setPhoneFromStoreLocal(parsePhone);

        pageController.nextPage(
            duration: const Duration(milliseconds: 500), curve: Curves.easeIn);
      } else if (response.statusCode == 403) {
        if (context.mounted) {
          showDialog<String>(
              context: context,
              barrierLabel: 'Cerrar',
              builder: (BuildContext context) => AlertDialog(
                    scrollable: true,
                    title: const Text('Validador de Número'),
                    content:
                        const Text('Número no existe en nuestros registros!'),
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
      } else {
        if (context.mounted) {
          showDialog<String>(
              context: context,
              barrierLabel: 'Cerrar',
              builder: (BuildContext context) => AlertDialog(
                    scrollable: true,
                    title: const Text('Validador de Número'),
                    content: const Text(
                        'Error interno. Comuníquese con su admininstrador.'),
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
      }
    }
  }

  Widget _getWidgetIcon(String origin) {
    var textPermissions = textStatusPermission as Map<String, String>;

    if (textPermissions[origin] == 'Verificado') {
      return const Icon(
        Icons.check,
        color: AppColors.onFill,
        size: 50.0,
      );
    } else if (textPermissions[origin] == 'Verificando ...') {
      return const SizedBox(
        height: 51.0,
        width: 51.0,
        child:
            Center(child: CircularProgressIndicator(color: AppColors.onFill)),
      );
    } else {
      return Icon(
        origin == 'CALL'
            ? Icons.settings_phone
            : origin == 'SMS'
                ? Icons.sms
                : Icons.location_pin,
        color: AppColors.onFill,
        size: 50.0,
      );
    }
  }

  Route _createRoute() {
    _setActiveStoreLocal();

    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => const HomePage(),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 1.0);
        const end = Offset.zero;
        final tween = Tween(begin: begin, end: end);
        final offsetAnimation = animation.drive(tween);

        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: Stack(
        children: [
          PageView(
            physics: const NeverScrollableScrollPhysics(),
            controller: pageController,
            children: [
              _buildPhoneStep(),
              _buildNameStep(),
              if (isAndroid)
                _buildPermissionStep(
                  origin: 'CALL',
                  permissionName: 'llamada telefónica',
                  description:
                      'Esta APP requiere de los permisos de llamada telefónica para contactar a la central de ayuda. Favor de verificar y autorizar.',
                  startColor: AppColors.stepCallStart,
                  endColor: AppColors.stepCallEnd,
                  showNext: true,
                ),
              if (isAndroid)
                _buildPermissionStep(
                  origin: 'SMS',
                  permissionName: 'envío de SMS',
                  description:
                      'Esta APP requiere de los permisos de envío de SMS para notificar las emergencias. Favor de verificar y autorizar.',
                  startColor: AppColors.stepSmsStart,
                  endColor: AppColors.stepSmsEnd,
                  showNext: true,
                ),
              _buildPermissionStep(
                origin: 'GEO',
                permissionName: 'ubicación',
                description:
                    'Amaia recopila datos de ubicación (GPS) para enviar tu posición a tus contactos de emergencia y a la central de monitoreo cuando activas una alerta, incluso cuando la aplicación está cerrada o no se está usando. Pulsa Verificar para conocer el detalle y autorizar.',
                startColor: AppColors.stepGeoStart,
                endColor: AppColors.stepGeoEnd,
                showNext: false,
              ),
            ],
          ),
          Container(
            alignment: const Alignment(0, 0.9),
            child: ExcludeSemantics(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SmoothPageIndicator(controller: pageController, count: 4),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepLayout({
    required Widget header,
    required Widget content,
    Widget? footer,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(10, 40, 10, 56),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  constraints.maxHeight > 96 ? constraints.maxHeight - 96 : 0,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                header,
                const SizedBox(height: 16),
                content,
                const SizedBox(height: 16),
                footer ?? const SizedBox.shrink(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhoneStep() {
    return _buildStepLayout(
      header: Column(
        children: [
          const AppLogo(),
          const SizedBox(height: 30),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 0, 10),
            child: Text(
              'Ingresa tu número de celular asociado a este dispositivo.',
              textAlign: AppTheme.paragraphAlign(context),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.phone),
              label: const Text(
                'Ingrese número',
                softWrap: true,
                maxLines: 3,
              ),
              errorText: _validatePhone ? 'Valor debe ser 9 dígitos' : null,
              hintText: '9 dígitos',
            ),
            controller: _phoneController,
            inputFormatters: [
              LibPhonenumberTextFormatter(
                phoneNumberType: PhoneNumberType.mobile,
                phoneNumberFormat: PhoneNumberFormat.national,
                country: _currentSelectedCountry,
                inputContainsCountryCode: true,
                shouldKeepCursorAtEndOfInput: true,
              ),
            ],
            onChanged: (text) => setState(() {
              _validatePhone = text.isEmpty;
            }),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextButton(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                _sendValidatorPhone(_phoneController.text);
              },
              child: loadValidateNumber
                  ? Semantics(
                      label: 'Validando número',
                      child: const SizedBox.square(
                        dimension: 18,
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.accent),
                        ),
                      ),
                    )
                  : const Text('Validar'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNameStep() {
    return _buildStepLayout(
      header: const AppLogo(),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.person),
              labelText: 'Ingrese solo su nombre',
              errorText: _validateName ? 'Debe ingresar un nombre' : null,
              hintText: '',
            ),
            controller: _usernameController,
            onChanged: (text) => setState(() {
              _validateName = text.isEmpty;
            }),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextButton(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();

                if (_usernameController.text.isNotEmpty) {
                  _setNameFromStoreLocal(_usernameController.text);

                  pageController.nextPage(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeIn,
                  );
                }
              },
              child: const Text('Siguiente'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionStep({
    required String origin,
    required String permissionName,
    required String description,
    required Color startColor,
    required Color endColor,
    required bool showNext,
  }) {
    final status = (textStatusPermission as Map<String, String>)[origin]!;
    return _buildStepLayout(
      header: Column(
        children: [
          const AppLogo(),
          const SizedBox(height: 20),
          Text(description, textAlign: AppTheme.paragraphAlign(context)),
        ],
      ),
      content: _StepCircleButton(
        semanticLabel: '$status permiso de $permissionName',
        startColor: startColor,
        endColor: endColor,
        onPressed: status == 'Verificando ...' || status == 'Verificado'
            ? null
            : () => _showMyDialog(origin),
        icon: _getWidgetIcon(origin),
        label: status,
      ),
      footer: showNext
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: TextButton(
                onPressed: status != 'Verificado'
                    ? null
                    : () => pageController.nextPage(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeIn,
                        ),
                child: const Text('Siguiente'),
              ),
            )
          : null,
    );
  }
}

class _StepCircleButton extends StatelessWidget {
  const _StepCircleButton({
    required this.semanticLabel,
    required this.startColor,
    required this.endColor,
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  static const double _baseDiameter = 170;

  final String semanticLabel;
  final Color startColor;
  final Color endColor;
  final VoidCallback? onPressed;
  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaled = MediaQuery.textScalerOf(context).scale(_baseDiameter);
        final diameter =
            math.min(scaled, constraints.maxWidth * 0.9).toDouble();
        return SizedBox.square(
          dimension: diameter,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [startColor, endColor],
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 10,
                  spreadRadius: 12,
                  blurStyle: BlurStyle.inner,
                ),
              ],
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: AppColors.disabledOverlay,
                shape: const CircleBorder(
                  side: BorderSide(width: 10, color: AppColors.ringOnStep),
                ),
                padding: const EdgeInsets.all(14),
                shadowColor: Colors.transparent,
                elevation: 6,
                fixedSize: Size.square(diameter),
              ),
              onPressed: onPressed,
              child: Semantics(
                label: semanticLabel,
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    icon,
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.titleSmall
                          .copyWith(color: AppColors.onFill),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
