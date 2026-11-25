import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/scrollable_value_text.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/device_storage.dart';
import '../domain/button_press_log.dart';

class LogsPage extends StatefulWidget {
  const LogsPage({
    super.key,
    required this.mac,
    required this.deviceName,
    this.logsLoader,
  });

  final String mac;
  final String deviceName;

  @visibleForTesting
  final Future<List<ButtonPressLog>> Function(String mac)? logsLoader;

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  List<ButtonPressLog> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final logs = await (widget.logsLoader ??
        DeviceStorage.instance.getLogsForDevice)(widget.mac);
    if (mounted)
      setState(() {
        _logs = logs;
        _isLoading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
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
              'Registros',
              softWrap: true,
              overflow: TextOverflow.visible,
              style: AppTextStyles.bodyStrong
                  .copyWith(color: AppColors.textPrimary),
            ),
            Text(
              widget.deviceName,
              softWrap: true,
              overflow: TextOverflow.visible,
              style: AppTextStyles.secondary
                  .copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.softPageGradient),
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accent))
            : _logs.isEmpty
                ? _buildEmpty()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _logs.length,
                    itemBuilder: (_, i) => _LogCard(log: _logs[i]),
                  ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.history_rounded,
                size: 64, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(
              'Sin registros',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyStrong
                  .copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              'Las presiones del botón aparecerán aquí',
              textAlign: TextAlign.center,
              style: AppTextStyles.secondary
                  .copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogCard extends StatelessWidget {
  const _LogCard({required this.log});

  final ButtonPressLog log;

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd/MM/yyyy').format(log.pressedAt);
    final timeStr = DateFormat('HH:mm').format(log.pressedAt);

    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.accentTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.notification_important_rounded,
                color: AppColors.accent,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ScrollableValueText(
                    dateStr,
                    style: AppTextStyles.bodyStrong
                        .copyWith(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 3),
                  ScrollableValueText(
                    timeStr,
                    style: AppTextStyles.secondary
                        .copyWith(color: AppColors.textSecondary),
                  ),
                  if (log.batteryPercent != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          _batteryIcon(log.batteryPercent!),
                          color: _batteryColor(log.batteryPercent!),
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${log.batteryPercent}%',
                            style: AppTextStyles.secondaryStrong.copyWith(
                              color: _batteryColor(log.batteryPercent!),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _batteryIcon(int percent) {
    if (percent >= 80) return Icons.battery_full_rounded;
    if (percent >= 50) return Icons.battery_4_bar_rounded;
    if (percent >= 20) return Icons.battery_2_bar_rounded;
    return Icons.battery_alert_rounded;
  }

  Color _batteryColor(int percent) {
    if (percent >= 50) return AppColors.success;
    if (percent >= 20) return AppColors.warning;
    return AppColors.danger;
  }
}
