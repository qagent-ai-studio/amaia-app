import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

class BatteryCard extends StatelessWidget {
  const BatteryCard({
    super.key,
    required this.percent,
    required this.onRefresh,
  });

  final int? percent;
  final VoidCallback onRefresh;

  Color _batteryColor(int pct) {
    if (pct > 60) return AppColors.success;
    if (pct > 25) return AppColors.warning;
    return AppColors.danger;
  }

  IconData _batteryIcon(int pct) {
    if (pct > 90) return Icons.battery_full_rounded;
    if (pct > 70) return Icons.battery_6_bar_rounded;
    if (pct > 50) return Icons.battery_5_bar_rounded;
    if (pct > 30) return Icons.battery_4_bar_rounded;
    if (pct > 15) return Icons.battery_2_bar_rounded;
    return Icons.battery_1_bar_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            if (percent == null)
              Expanded(
                child: Text(
                  'Sin datos de batería',
                  style: AppTextStyles.body
                      .copyWith(color: AppColors.textSecondary),
                ),
              )
            else ...[
              Icon(
                _batteryIcon(percent!),
                color: _batteryColor(percent!),
                size: 40,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Semantics(
                  container: true,
                  label: 'Batería',
                  value: '$percent%',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$percent%',
                        style: AppTextStyles.display
                            .copyWith(color: _batteryColor(percent!)),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: percent! / 100,
                          minHeight: 8,
                          backgroundColor: AppColors.divider,
                          valueColor: AlwaysStoppedAnimation<Color>(
                              _batteryColor(percent!)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            IconButton(
              icon: const Icon(Icons.refresh_rounded,
                  color: AppColors.textSecondary, size: 20),
              onPressed: onRefresh,
              tooltip: 'Leer batería (puede causar desconexión)',
            ),
          ],
        ),
      ),
    );
  }
}
