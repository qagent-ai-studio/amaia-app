import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});

  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage>
    with WidgetsBindingObserver {
  static const platform = MethodChannel('com.example.app/mk_button');

  bool _isBatteryOptimizationDisabled = false;
  bool _hasNotificationPermission = false;
  bool _hasOverlayPermission = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    setState(() => _isLoading = true);

    try {
      final results = await platform.invokeMethod<Map>('checkPermissions');
      if (results != null && mounted) {
        setState(() {
          _isBatteryOptimizationDisabled =
              results['batteryOptimizationDisabled'] as bool? ?? false;
          _hasNotificationPermission =
              results['notificationPermission'] as bool? ?? false;
          _hasOverlayPermission =
              results['overlayPermission'] as bool? ?? false;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _requestBatteryOptimization() async {
    try {
      await platform.invokeMethod('requestBatteryOptimization');
    } catch (e) {
      _showError('Error al solicitar permiso de batería');
    }
  }

  Future<void> _requestNotificationPermission() async {
    try {
      await platform.invokeMethod('requestNotificationPermission');
    } catch (e) {
      _showError('Error al solicitar permiso de notificaciones');
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: AppColors.dangerFill,
        ),
      );
    }
  }

  Future<void> _requestOverlayPermission() async {
    try {
      await platform.invokeMethod('requestOverlayPermission');
    } catch (e) {
      _showError('Error al solicitar permiso de overlay');
    }
  }

  bool get _allPermissionsGranted =>
      _isBatteryOptimizationDisabled &&
      _hasNotificationPermission &&
      _hasOverlayPermission;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        toolbarHeight: AppTheme.toolbarHeight(context),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppColors.textPrimary),
          tooltip: 'Volver',
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Permisos Requeridos',
          softWrap: true,
          overflow: TextOverflow.visible,
          style:
              AppTextStyles.bodyStrong.copyWith(color: AppColors.textPrimary),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.softPageGradient),
        child: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.accent,
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildInfoCard(),
                    const SizedBox(height: 24),
                    _buildPermissionTile(
                      icon: Icons.battery_charging_full_rounded,
                      title: 'Optimización de Batería',
                      description:
                          'Permite que el servicio funcione en segundo plano sin ser detenido',
                      isGranted: _isBatteryOptimizationDisabled,
                      onTap: _requestBatteryOptimization,
                    ),
                    const SizedBox(height: 12),
                    _buildPermissionTile(
                      icon: Icons.notifications_rounded,
                      title: 'Notificaciones',
                      description:
                          'Muestra el estado de conexión del botón en la barra de notificaciones',
                      isGranted: _hasNotificationPermission,
                      onTap: _requestNotificationPermission,
                    ),
                    const SizedBox(height: 12),
                    _buildPermissionTile(
                      icon: Icons.web_asset_rounded,
                      title: 'Mostrar sobre otras apps',
                      description:
                          'Permite mostrar una ventana flotante cuando se presiona el botón',
                      isGranted: _hasOverlayPermission,
                      onTap: _requestOverlayPermission,
                    ),
                    const SizedBox(height: 32),
                    if (_allPermissionsGranted) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              color: AppColors.success,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '¡Todos los permisos concedidos!\nEl servicio funcionará correctamente.',
                                style: AppTextStyles.secondaryStrong
                                    .copyWith(color: AppColors.success),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.infoFill,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                        child: Text(
                          'Continuar',
                          style: AppTextStyles.bodyStrong
                              .copyWith(color: AppColors.onFill),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.infoFill,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.onFill,
                size: 24,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  '¿Por qué son necesarios?',
                  style: AppTextStyles.titleSmall
                      .copyWith(color: AppColors.onFill),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Para que el botón BLE pueda abrir la app cuando está cerrada, necesitamos estos permisos especiales de Android.',
            style: AppTextStyles.body
                .copyWith(color: AppColors.onFill, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionTile({
    required IconData icon,
    required String title,
    required String description,
    required bool isGranted,
    required VoidCallback onTap,
  }) {
    final statusColor = isGranted ? AppColors.success : AppColors.textPrimary;
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          enabled: !isGranted,
          value: isGranted ? 'Concedido' : 'Pendiente',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: isGranted ? null : onTap,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isGranted ? AppColors.success : Colors.transparent,
                  width: 1,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isGranted
                          ? AppColors.successTint
                          : AppColors.accentTint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: isGranted ? AppColors.success : AppColors.accent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.bodyStrong
                              .copyWith(color: statusColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: AppTextStyles.secondary
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    isGranted
                        ? Icons.check_circle_rounded
                        : Icons.arrow_forward_ios_rounded,
                    color:
                        isGranted ? AppColors.success : AppColors.textSecondary,
                    size: isGranted ? 28 : 20,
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
