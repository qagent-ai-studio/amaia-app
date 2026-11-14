import 'dart:math' as math;

import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

class SendSmsView extends StatelessWidget {
  const SendSmsView({
    super.key,
    required this.name,
    required this.isSending,
    required this.onSosPressed,
  });

  static const String sosLabel =
      'SOS. Envía un SMS de ayuda y llama a la central';
  static const String sendingLabel =
      'Enviando SMS de ayuda y llamando a la central';
  static const double sosDiameter = 200;

  static const double _minSosArea = 224;

  final String name;
  final bool isSending;
  final VoidCallback? onSosPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 30, 10, 20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sosArea = math.min(
              constraints.maxHeight,
              math.max(_minSosArea, constraints.maxHeight * 0.5),
            );
            return Column(
              children: [
                Expanded(
                  child: Semantics(
                    container: true,
                    sortKey: const OrdinalSortKey(1),
                    child: _buildGreeting(),
                  ),
                ),
                SizedBox(
                  height: sosArea,
                  child: Center(
                    child: _SosButton(
                      isSending: isSending,
                      onPressed: onSosPressed,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildGreeting() {
    return ListView(
      children: [
        const AppLogo(),
        const SizedBox(height: 30),
        Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            children: [
              TextSpan(
                text: 'Hola ',
                style: AppTextStyles.titleSmall.copyWith(
                  fontWeight: FontWeight.w300,
                  color: AppColors.textPrimary,
                ),
              ),
              TextSpan(
                text: name,
                style: AppTextStyles.titleSmall.copyWith(color: AppColors.name),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '¿Tienes una emergencia?',
          textAlign: TextAlign.center,
          style: AppTextStyles.headline.copyWith(color: AppColors.brand),
        ),
        const SizedBox(height: 5),
        Text.rich(
          textAlign: TextAlign.center,
          TextSpan(
            children: [
              TextSpan(
                text: 'Haz clic en el botón ',
                style:
                    AppTextStyles.body.copyWith(color: AppColors.textSecondary),
              ),
              TextSpan(
                text: 'SOS',
                style: AppTextStyles.body.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.brand,
                ),
              ),
              TextSpan(
                text: ' para llamar ...',
                style:
                    AppTextStyles.body.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SosButton extends StatelessWidget {
  const _SosButton({required this.isSending, required this.onPressed});

  static const double _maxContentScale = 1.3;

  final bool isSending;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: isSending ? SendSmsView.sendingLabel : SendSmsView.sosLabel,
      sortKey: const OrdinalSortKey(0),
      onTap: onPressed,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: SendSmsView.sosDiameter,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.sosGradient,
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 10,
                spreadRadius: 12,
                blurStyle: BlurStyle.inner,
              ),
            ],
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: AppColors.black,
              shape: const CircleBorder(
                side: BorderSide(width: 12, color: AppColors.white),
              ),
              padding: const EdgeInsets.all(16),
              shadowColor: Colors.transparent,
              elevation: 6,
              fixedSize:
                  const Size.square(SendSmsView.sosDiameter),
            ),
            onPressed: onPressed,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _maxContentScale,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSending)
                    const SizedBox.square(
                      dimension: 51,
                      child: Center(
                        child:
                            CircularProgressIndicator(color: AppColors.onFill),
                      ),
                    )
                  else
                    const Icon(Icons.call, color: AppColors.onFill, size: 50),
                  Text(
                    isSending ? 'Llamando ...' : 'SOS',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.titleSmall
                        .copyWith(color: AppColors.onFill),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
