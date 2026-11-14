import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class VersionLabel extends StatelessWidget {
  const VersionLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      textAlign: TextAlign.center,
      TextSpan(
        children: [
          TextSpan(
            text: 'V',
            style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          ),
          TextSpan(
            text: dotenv.env['VERSION'] as String,
            style: AppTextStyles.body.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.brand,
            ),
          ),
        ],
      ),
    );
  }
}
