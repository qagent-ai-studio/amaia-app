import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:amaia/main.dart' show navigatorKey;

class LocationDisclosure {
  static const String prefsKey = 'location_disclosure_accepted';

  static Future<bool> isAccepted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(prefsKey) ?? false;
  }

  static Future<bool> ensureAccepted({BuildContext? context}) async {
    if (await isAccepted()) return true;

    final BuildContext? ctx = context ?? navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return false;

    final bool accepted = await _show(ctx);
    if (accepted) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKey, true);
    }

    return accepted;
  }

  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(prefsKey);
  }

  static Future<bool> _show(BuildContext context) async {
    final bool? result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: true,
      builder: (BuildContext dialogContext) =>
          const _LocationDisclosureDialog(),
    );

    return result ?? false;
  }
}

class _LocationDisclosureDialog extends StatelessWidget {
  const _LocationDisclosureDialog();

  @override
  Widget build(BuildContext context) {
    final paragraph =
        AppTextStyles.body.copyWith(height: 1.5, color: AppColors.textPrimary);
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.location_on_rounded,
              color: AppColors.infoFill, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Amaia recopila datos de ubicación',
              style: AppTextStyles.titleSmall
                  .copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Amaia recopila datos de ubicación precisa (GPS) para determinar dónde te encuentras cuando activas una alerta de emergencia, ya sea desde la aplicación o desde el botón Bluetooth vinculado, y para detectar y vincular ese botón Bluetooth cuando está cerca de tu teléfono.',
            style: paragraph,
            textAlign: AppTheme.paragraphAlign(context),
          ),
          const SizedBox(height: 12),
          Text(
            'Estos datos se recopilan y se usan incluso cuando la aplicación está cerrada o no se está usando, para que la alerta pueda enviar tu ubicación en cualquier momento.',
            style: paragraph.copyWith(fontWeight: FontWeight.w700),
            textAlign: AppTheme.paragraphAlign(context),
          ),
          const SizedBox(height: 12),
          Text(
            'Tu ubicación se comparte por SMS con los contactos de emergencia que registres y con la central de monitoreo de Amaia, únicamente para atender la emergencia. No se usa con fines publicitarios ni se vende a terceros.',
            style: paragraph,
            textAlign: AppTheme.paragraphAlign(context),
          ),
          const SizedBox(height: 12),
          Text(
            'Cuando verificas tu ubicación en la aplicación, Google Maps la usa para mostrarte en un mapa dónde te encuentras.',
            style: paragraph,
            textAlign: AppTheme.paragraphAlign(context),
          ),
          const SizedBox(height: 12),
          Text(
            'Puedes rechazar este acceso ahora y revocarlo en cualquier momento desde Ajustes del sistema > Aplicaciones > Amaia > Permisos. Si lo rechazas, la alerta de emergencia se enviará sin tu ubicación.',
            style: AppTextStyles.secondary
                .copyWith(height: 1.5, color: AppColors.textSecondary),
            textAlign: AppTheme.paragraphAlign(context),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      actions: [
        AppDialogActions(
          children: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'No permitir',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyStrong
                    .copyWith(color: AppColors.textSecondary),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.infoFill,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                'Aceptar y continuar',
                textAlign: TextAlign.center,
                style:
                    AppTextStyles.bodyStrong.copyWith(color: AppColors.onFill),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
