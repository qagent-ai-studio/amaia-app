import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/text_size.dart';
import 'package:flutter/material.dart';

class TextSizeCard extends StatelessWidget {
  const TextSizeCard({super.key});

  static const String title = 'Tamaño de letra';
  static const String subtitle = 'Se aplica en toda la app';

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 40),
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MergeSemantics(
                child: Semantics(
                  header: true,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.accentTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.text_fields,
                          color: AppColors.accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: AppTextStyles.bodyStrong
                                  .copyWith(color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              subtitle,
                              style: AppTextStyles.secondary
                                  .copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<TextSize>(
              valueListenable: TextSizeSetting.current,
              builder: (context, current, _) => RadioGroup<TextSize>(
                groupValue: current,
                onChanged: _select,
                child: Column(
                  children: [
                    for (final size in TextSize.values)
                      RadioListTile<TextSize>(
                        value: size,
                        activeColor: AppColors.accent,
                        title: Text(
                          size.label,
                          style: AppTextStyles.body
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _select(TextSize? size) {
    if (size != null) TextSizeSetting.select(size);
  }
}
