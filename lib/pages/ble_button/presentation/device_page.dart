import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/scrollable_value_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/ble_button_bloc.dart';
import '../domain/models.dart';
import 'logs_page.dart';
import 'permissions_page.dart';
import 'widgets/battery_card.dart';
import 'widgets/device_info_card.dart';
import 'widgets/section_header.dart';

class DevicePage extends StatefulWidget {
  const DevicePage({super.key, required this.mac});

  final String mac;

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BleButtonBloc, BleButtonState>(
      listener: (context, state) {
        if (state is BleButtonDisconnected) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Dispositivo desconectado'),
              backgroundColor: AppColors.neutralFill,
            ),
          );
        }
        if (state is BleButtonConnected && state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.dangerFill,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is! BleButtonConnected) {
          return const Scaffold(
            backgroundColor: AppColors.scaffold,
            body: Center(
                child: CircularProgressIndicator(color: AppColors.accent)),
          );
        }

        final info = state.deviceInfo;
        return Scaffold(
          appBar: _buildAppBar(context, state, info),
          body: Container(
            decoration:
                const BoxDecoration(gradient: AppColors.softPageGradient),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                if (state.isLoading)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: AppColors.divider,
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
                  ),
                const SizedBox(height: 16),
                const _ConnectedBadge(),
                const SizedBox(height: 8),
                const SectionHeader(
                  icon: Icons.battery_charging_full_rounded,
                  title: 'Batería',
                ),
                BatteryCard(
                  percent: info?.batteryPercent,
                  onRefresh: () => context
                      .read<BleButtonBloc>()
                      .add(const BatteryReadRequested()),
                ),
                if (info != null) ...[
                  const SizedBox(height: 8),
                  const SectionHeader(
                    icon: Icons.info_outline_rounded,
                    title: 'Información del Dispositivo',
                  ),
                  DeviceInfoCard(info: info, mac: widget.mac),
                ],
                const SizedBox(height: 8),
                const SectionHeader(
                  icon: Icons.tune_rounded,
                  title: 'Configuración',
                ),
                _LogsButton(
                    mac: widget.mac,
                    deviceName: info?.deviceName ?? 'MK Button'),
                const SizedBox(height: 8),
                _PermissionsButton(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  AppBar _buildAppBar(
    BuildContext context,
    BleButtonConnected state,
    DeviceInfo? info,
  ) {
    return AppBar(
      backgroundColor: AppColors.white,
      elevation: 0,
      toolbarHeight: AppTheme.toolbarHeight(context),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_rounded,
            color: AppColors.textPrimary),
        tooltip: 'Volver',
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'TAG Amaia',
            softWrap: true,
            overflow: TextOverflow.visible,
            style:
                AppTextStyles.bodyStrong.copyWith(color: AppColors.textPrimary),
          ),
          ScrollableValueText(
            widget.mac,
            style: AppTextStyles.mono.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ConnectedBadge extends StatelessWidget {
  const _ConnectedBadge();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.successTint,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.circle, color: AppColors.success, size: 8),
              const SizedBox(width: 6),
              Text(
                'Conectado',
                style: AppTextStyles.secondaryStrong
                    .copyWith(color: AppColors.success),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.hint,
    this.initialValue = '',
    this.maxLength = 100,
  });

  final String title;
  final String hint;
  final String initialValue;
  final int maxLength;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        widget.title,
        style: AppTextStyles.titleSmall.copyWith(color: AppColors.textPrimary),
      ),
      content: TextField(
        controller: _controller,
        maxLength: widget.maxLength,
        style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle:
              AppTextStyles.body.copyWith(color: AppColors.textSecondary),
          filled: true,
          fillColor: AppColors.scaffold,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
          counterStyle:
              AppTextStyles.secondary.copyWith(color: AppColors.textSecondary),
        ),
      ),
      actions: [
        AppDialogActions(
          children: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancelar',
                  style: AppTextStyles.bodyStrong
                      .copyWith(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.infoFill,
                foregroundColor: AppColors.onFill,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Navigator.pop(context, _controller.text.trim()),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ],
    );
  }
}

class _LogsButton extends StatelessWidget {
  const _LogsButton({required this.mac, required this.deviceName});

  final String mac;
  final String deviceName;

  @override
  Widget build(BuildContext context) {
    return _NavigationRow(
      icon: Icons.history_rounded,
      iconColor: AppColors.accent,
      iconBackground: AppColors.accentTint,
      title: 'Registros',
      subtitle: 'Historial de presiones del botón',
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => LogsPage(mac: mac, deviceName: deviceName),
          ),
        );
      },
    );
  }
}

class _PermissionsButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _NavigationRow(
      icon: Icons.shield_rounded,
      iconColor: AppColors.warning,
      iconBackground: AppColors.warningTint,
      title: 'Configurar Permisos',
      subtitle: 'Necesarios para abrir la app en segundo plano',
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const PermissionsPage(),
          ),
        );
      },
    );
  }
}

class _NavigationRow extends StatelessWidget {
  const _NavigationRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        child: MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: iconBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: iconColor, size: 22),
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
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: AppColors.textSecondary,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
