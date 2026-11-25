import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/widgets/scrollable_value_text.dart';
import 'package:flutter/material.dart';

import '../../domain/models.dart';

class DeviceInfoCard extends StatelessWidget {
  const DeviceInfoCard({super.key, required this.info, required this.mac});

  final DeviceInfo info;
  final String mac;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [_InfoRow(label: 'MAC Address', value: mac, mono: true)],
        ),
      ),
    );
  }

  Widget _divider() => const Divider(
      height: 1, indent: 16, endIndent: 16, color: AppColors.divider);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.mono = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool mono;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final valueStyle =
        (mono ? AppTextStyles.mono : AppTextStyles.secondary).copyWith(
      color: valueColor ?? AppColors.textPrimary,
      fontWeight: FontWeight.w600,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTextStyles.secondary
                  .copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 2),
            ScrollableValueText(value.isEmpty ? '—' : value, style: valueStyle),
          ],
        ),
      ),
    );
  }
}
