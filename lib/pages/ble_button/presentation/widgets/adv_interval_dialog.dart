import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

class AdvIntervalDialog extends StatefulWidget {
  const AdvIntervalDialog({super.key, required this.currentIntervalMs});

  final int currentIntervalMs;

  @override
  State<AdvIntervalDialog> createState() => _AdvIntervalDialogState();
}

class _AdvIntervalDialogState extends State<AdvIntervalDialog> {
  static const _min = 100.0;
  static const _max = 10000.0;
  static const _divisions = 99;

  late double _value;

  @override
  void initState() {
    super.initState();
    _value =
        widget.currentIntervalMs.clamp(_min.toInt(), _max.toInt()).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.surfaceDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Intervalo de publicidad',
        style: AppTextStyles.titleSmall.copyWith(color: AppColors.onDark),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_value.toInt()} ms',
            textAlign: TextAlign.center,
            style: AppTextStyles.displayLarge
                .copyWith(color: AppColors.onDarkAccent),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: 'Intervalo de publicidad en milisegundos',
            child: Slider(
              value: _value,
              min: _min,
              max: _max,
              divisions: _divisions,
              activeColor: AppColors.onDarkAccent,
              inactiveColor: AppColors.dividerDark,
              onChanged: (v) =>
                  setState(() => _value = (v / 100).round() * 100.0),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text('100ms',
                  style: AppTextStyles.secondary
                      .copyWith(color: AppColors.onDarkSecondary)),
              Text('10000ms',
                  style: AppTextStyles.secondary
                      .copyWith(color: AppColors.onDarkSecondary)),
            ],
          ),
        ],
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
              onPressed: () => Navigator.pop(context, _value.toInt()),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ],
    );
  }
}
