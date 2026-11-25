import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

import '../../domain/models.dart';

class TxPowerDialog extends StatefulWidget {
  const TxPowerDialog({super.key, required this.currentTxPower});

  final int currentTxPower;

  @override
  State<TxPowerDialog> createState() => _TxPowerDialogState();
}

class _TxPowerDialogState extends State<TxPowerDialog> {
  late TxPowerLevel _selected;

  @override
  void initState() {
    super.initState();
    _selected = TxPowerLevel.fromValue(widget.currentTxPower);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Potencia de transmisión',
        style: AppTextStyles.titleSmall.copyWith(color: AppColors.onDark),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: TxPowerLevel.values
            .map(
              (level) => RadioListTile<TxPowerLevel>(
                title: Text(
                  level.label,
                  style: AppTextStyles.body.copyWith(color: AppColors.onDark),
                ),
                value: level,
                groupValue: _selected,
                activeColor: AppColors.onDarkAccent,
                onChanged: (v) => setState(() => _selected = v!),
              ),
            )
            .toList(),
      ),
      actions: [
        AppDialogActions(
          children: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancelar',
                  style: AppTextStyles.bodyStrong
                      .copyWith(color: AppColors.onDarkSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.infoFill,
                foregroundColor: AppColors.onFill,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(context, _selected.value),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ],
    );
  }
}
