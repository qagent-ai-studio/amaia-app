import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';
import 'text_size.dart';

abstract final class AppTheme {
  static const double maxTextScale = 2.0;
  static const double justifiedTextMaxScale = 1.3;

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.brandFill).copyWith(
      primary: AppColors.accent,
      error: AppColors.danger,
      onSurfaceVariant: AppColors.textSecondary,
    ),
    textTheme: const TextTheme(
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.body,
      bodySmall: AppTextStyles.secondary,
      labelLarge: AppTextStyles.bodyStrong,
      labelMedium: AppTextStyles.secondary,
      labelSmall: AppTextStyles.secondary,
      titleSmall: AppTextStyles.bodyStrong,
    ),
    snackBarTheme: SnackBarThemeData(
      contentTextStyle: AppTextStyles.body.copyWith(color: AppColors.onFill),
    ),
  );

  static Widget builder(BuildContext context, Widget? child) {
    return ValueListenableBuilder<TextSize>(
      valueListenable: TextSizeSetting.current,
      builder: (context, size, _) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: textScaler(
            MediaQueryData.fromView(View.of(context)).textScaler,
            size,
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }

  static TextScaler textScaler(TextScaler system, TextSize size) {
    if (size == TextSize.normal) {
      return system.clamp(maxScaleFactor: maxTextScale);
    }
    const reference = AppTextStyles.bodySize;
    final scale = system.scale(reference) / reference * size.factor;
    return TextScaler.linear(scale.clamp(1.0, maxTextScale));
  }

  static TextAlign paragraphAlign(BuildContext context) {
    final size = AppTextStyles.body.fontSize!;
    final scale = MediaQuery.textScalerOf(context).scale(size) / size;
    return scale < justifiedTextMaxScale ? TextAlign.justify : TextAlign.start;
  }

  static double toolbarHeight(BuildContext context) {
    final scaled = MediaQuery.textScalerOf(context).scale(kToolbarHeight);
    return scaled < kToolbarHeight ? kToolbarHeight : scaled;
  }
}
