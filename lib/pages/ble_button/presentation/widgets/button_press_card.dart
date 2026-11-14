import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/models.dart';

class ButtonPressCard extends StatelessWidget {
  const ButtonPressCard({
    super.key,
    required this.lastPress,
    required this.notifyEnabled,
    required this.onToggleNotify,
  });

  final ButtonPressEvent? lastPress;
  final bool notifyEnabled;
  final ValueChanged<bool> onToggleNotify;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [

            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: MergeSemantics(
                child: Row(
                  children: [
                    const Icon(Icons.notifications_active_rounded,
                        color: AppColors.onDarkAccent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Escuchar presiones',
                        style: AppTextStyles.bodyStrong
                            .copyWith(color: AppColors.onDark),
                      ),
                    ),
                    Switch(
                      value: notifyEnabled,
                      onChanged: onToggleNotify,
                      activeThumbColor: AppColors.onDarkAccent,
                      activeTrackColor:
                          AppColors.onDarkAccent.withValues(alpha: 0.3),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 1, color: AppColors.dividerDark),

            Padding(
              padding: const EdgeInsets.all(20),
              child: lastPress == null
                  ? Column(
                      children: [
                        Icon(
                          Icons.touch_app_outlined,
                          size: 48,
                          color: AppColors.onDarkSecondary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          notifyEnabled
                              ? 'Esperando presión...'
                              : 'Activa las notificaciones para capturar',
                          style: AppTextStyles.secondary
                              .copyWith(color: AppColors.onDarkSecondary),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : _PressDisplay(press: lastPress!),
            ),
          ],
        ),
      ),
    );
  }
}

class _PressDisplay extends StatelessWidget {
  const _PressDisplay({required this.press});

  final ButtonPressEvent press;

  IconData _pressIcon(String type) {
    switch (type) {
      case 'double':
        return Icons.touch_app_rounded;
      case 'long':
        return Icons.pan_tool_rounded;
      default:
        return Icons.ads_click_rounded;
    }
  }

  Color _pressColor(String type) {
    switch (type) {
      case 'double':
        return AppColors.onDarkViolet;
      case 'long':
        return AppColors.onDarkWarning;
      default:
        return AppColors.onDarkAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _pressColor(press.pressType);
    final formatter = DateFormat('HH:mm:ss - dd/MM/yyyy');

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(_pressIcon(press.pressType), color: color, size: 32),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                press.label,
                style: AppTextStyles.titleSmall.copyWith(color: color),
              ),
              const SizedBox(height: 4),
              Text(
                formatter.format(press.timestamp),
                style: AppTextStyles.secondary
                    .copyWith(color: AppColors.onDarkSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
