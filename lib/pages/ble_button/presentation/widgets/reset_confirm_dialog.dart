import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

class ResetConfirmDialog extends StatelessWidget {
  const ResetConfirmDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppColors.danger, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Restaurar fábrica',
              style: AppTextStyles.titleSmall.copyWith(color: AppColors.danger),
            ),
          ),
        ],
      ),
      content: Text(
        'Esta acción restaurará todos los ajustes del dispositivo a los valores de fábrica. '
        'Esta operación no se puede deshacer.',
        style: AppTextStyles.body
            .copyWith(color: AppColors.textSecondary, height: 1.5),
      ),
      actions: [
        AppDialogActions(
          children: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text('Cancelar',
                  style: AppTextStyles.bodyStrong
                      .copyWith(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.dangerFill,
                foregroundColor: AppColors.onFill,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Restaurar'),
            ),
          ],
        ),
      ],
    );
  }
}
