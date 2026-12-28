import 'package:amaia/widgets/app_dialog_actions.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/scrollable_value_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/ble_button_bloc.dart';
import '../data/device_storage.dart';
import '../domain/models.dart';
import '../domain/saved_device.dart';
import 'device_page.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key, this.savedDevicesLoader});

  @visibleForTesting
  final Future<List<SavedDevice>> Function()? savedDevicesLoader;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  List<SavedDevice> _savedDevices = [];

  @override
  void initState() {
    super.initState();
    _loadSavedDevices();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BleButtonBloc>().add(const AutoReconnectRequested());
    });
  }

  Future<void> _loadSavedDevices() async {
    final devices = await (widget.savedDevicesLoader ??
        DeviceStorage.instance.getAllDevices)();
    if (mounted) setState(() => _savedDevices = devices);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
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
        title: Text(
          'MK Button BLE',
          softWrap: true,
          overflow: TextOverflow.visible,
          style: AppTextStyles.title.copyWith(color: AppColors.textPrimary),
        ),
        centerTitle: false,
        actions: [
          BlocBuilder<BleButtonBloc, BleButtonState>(
            builder: (context, state) {
              final isActivelyScan =
                  state is BleButtonScanning && state.savedDevices.isEmpty;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  icon: isActivelyScan
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.accent,
                          ),
                        )
                      : const Icon(Icons.radar_rounded,
                          color: AppColors.accent),
                  onPressed: () => isActivelyScan
                      ? context.read<BleButtonBloc>().add(const ScanStopped())
                      : context.read<BleButtonBloc>().add(const ScanStarted()),
                  tooltip:
                      isActivelyScan ? 'Detener escaneo' : 'Iniciar escaneo',
                ),
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<BleButtonBloc, BleButtonState>(
        listener: (context, state) {
          if (state is BleButtonConnected && state.mac.isNotEmpty) {
            Navigator.of(context).push(
              PageRouteBuilder<void>(
                transitionDuration: Duration.zero,
                reverseTransitionDuration: Duration.zero,
                pageBuilder: (_, __, ___) => BlocProvider.value(
                  value: context.read<BleButtonBloc>(),
                  child: DevicePage(mac: state.mac),
                ),
              ),
            );
          }
          if (state is BleButtonDisconnected) {
            _loadSavedDevices();
          }
          if (state is BleButtonError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.dangerFill,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is BleButtonInitial) {
            return const SizedBox.shrink();
          }
          if (state is BleButtonDisconnected) {
            if (_savedDevices.isNotEmpty) {
              return _DeviceList(
                savedDevices: _savedDevices,
                scannedDevices: const [],
              );
            }
            return _EmptyState(
              onScan: () =>
                  context.read<BleButtonBloc>().add(const ScanStarted()),
            );
          }
          if (state is BleButtonScanning) {
            return _DeviceList(
              savedDevices: state.savedDevices,
              scannedDevices: state.devices,
            );
          }
          if (state is BleButtonConnecting) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppColors.accent),
                    const SizedBox(height: 16),
                    Text(
                      'Conectando a ${state.mac}...',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
      floatingActionButton: BlocBuilder<BleButtonBloc, BleButtonState>(
        builder: (context, state) {
          final isActivelyScan =
              state is BleButtonScanning && state.savedDevices.isEmpty;
          return FloatingActionButton.extended(
            onPressed: () => isActivelyScan
                ? context.read<BleButtonBloc>().add(const ScanStopped())
                : context.read<BleButtonBloc>().add(const ScanStarted()),
            backgroundColor:
                isActivelyScan ? AppColors.dangerFill : AppColors.infoFill,
            foregroundColor: AppColors.onFill,
            icon: Icon(
                isActivelyScan ? Icons.stop_rounded : Icons.search_rounded),
            label: Text(isActivelyScan ? 'Detener' : 'Escanear'),
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.accentTint,
                borderRadius: BorderRadius.circular(100),
              ),
              child: const Icon(
                Icons.bluetooth_rounded,
                size: 64,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Buscar dispositivos',
              textAlign: TextAlign.center,
              style:
                  AppTextStyles.heading.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              'Presiona Escanear para encontrar\ndispositivos MK Button cercanos',
              textAlign: TextAlign.center,
              style:
                  AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchingIndicator extends StatelessWidget {
  const _SearchingIndicator();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Buscando dispositivos...',
              textAlign: TextAlign.center,
              style:
                  AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList({
    required this.savedDevices,
    required this.scannedDevices,
  });

  final List<SavedDevice> savedDevices;
  final List<ScannedDevice> scannedDevices;

  @override
  Widget build(BuildContext context) {
    if (savedDevices.isEmpty && scannedDevices.isEmpty) {
      return const _SearchingIndicator();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        if (savedDevices.isNotEmpty) ...[
          const _SectionTitle(title: 'Mis Dispositivos'),
          const SizedBox(height: 8),
          ...savedDevices.map((device) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _SavedDeviceTile(device: device),
              )),
          const SizedBox(height: 16),
        ],
        if (scannedDevices.isNotEmpty) ...[
          const _SectionTitle(title: 'Dispositivos Cercanos'),
          const SizedBox(height: 8),
          ...scannedDevices.map((device) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ScannedDeviceTile(device: device),
              )),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        title,
        style: AppTextStyles.secondaryStrong
            .copyWith(color: AppColors.accent, letterSpacing: 0.5),
      ),
    );
  }
}

class _SavedDeviceTile extends StatelessWidget {
  const _SavedDeviceTile({required this.device});

  final SavedDevice device;

  void _connectToDevice(BuildContext context) {
    context.read<BleButtonBloc>().add(DeviceConnectRequested(
          mac: device.mac,
          password: device.password,
        ));
  }

  void _deleteDevice(BuildContext context) {
    showDialog<bool>(
      context: context,
      barrierLabel: 'Cerrar',
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          '¿Eliminar dispositivo?',
          style:
              AppTextStyles.titleSmall.copyWith(color: AppColors.textPrimary),
        ),
        content: Text(
          '¿Deseas eliminar "${device.name}" de tus dispositivos guardados?',
          style: AppTextStyles.body.copyWith(color: AppColors.textSecondary),
        ),
        actions: [
          AppDialogActions(
            children: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text('Cancelar',
                    style: AppTextStyles.bodyStrong
                        .copyWith(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.dangerFill,
                  foregroundColor: AppColors.onFill,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  Navigator.of(dialogContext).pop(true);
                  context
                      .read<BleButtonBloc>()
                      .add(SavedDeviceDeleteRequested(mac: device.mac));
                },
                child: const Text('Eliminar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        excludeFromSemantics: true,
        onTap: () => _connectToDevice(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: MergeSemantics(
                  child: Semantics(
                    button: true,
                    onTap: () => _connectToDevice(context),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.accentTint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.bluetooth_connected_rounded,
                            color: AppColors.success,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                device.name,
                                style: AppTextStyles.bodyStrong
                                    .copyWith(color: AppColors.textPrimary),
                              ),
                              const SizedBox(height: 3),
                              ScrollableValueText(
                                device.mac,
                                style: AppTextStyles.mono
                                    .copyWith(color: AppColors.textSecondary),
                              ),
                              if (device.lastConnectedAt != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  'Última conexión: ${_formatDate(device.lastConnectedAt!)}',
                                  style: AppTextStyles.secondary
                                      .copyWith(color: AppColors.textSecondary),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.danger, size: 20),
                onPressed: () => _deleteDevice(context),
                tooltip: 'Eliminar dispositivo',
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'Hace ${diff.inHours}h';
    if (diff.inDays < 7) return 'Hace ${diff.inDays}d';
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _ScannedDeviceTile extends StatelessWidget {
  const _ScannedDeviceTile({required this.device});

  final ScannedDevice device;

  Color _rssiColor(int rssi) {
    if (rssi > -60) return AppColors.success;
    if (rssi > -80) return AppColors.warning;
    return AppColors.danger;
  }

  void _showPasswordPrompt(BuildContext context) {
    final bloc = context.read<BleButtonBloc>();
    final controller = TextEditingController(text: 'Moko4321');

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return BlocProvider.value(
          value: bloc,
          child: BlocListener<BleButtonBloc, BleButtonState>(
            listener: (_, state) {
              if (state is BleButtonConnecting || state is BleButtonConnected) {
                if (Navigator.of(dialogContext).canPop()) {
                  Navigator.of(dialogContext).pop();
                }
              }
            },
            child: AlertDialog(
              scrollable: true,
              backgroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              title: Text(
                'Contraseña del dispositivo',
                style: AppTextStyles.titleSmall
                    .copyWith(color: AppColors.textPrimary),
              ),
              content: TextField(
                controller: controller,
                style:
                    AppTextStyles.body.copyWith(color: AppColors.textPrimary),
                decoration: const InputDecoration(labelText: 'Contraseña'),
                autofocus: true,
              ),
              actions: [
                AppDialogActions(
                  children: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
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
                      onPressed: () {
                        final password = controller.text.isEmpty
                            ? '123456'
                            : controller.text;
                        bloc.add(DeviceConnectRequested(
                          mac: device.mac,
                          password: password,
                        ));
                      },
                      child: const Text('Conectar'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final signalColor = _rssiColor(device.rssi);
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _showPasswordPrompt(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.accentTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.devices_rounded,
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
                          device.name,
                          style: AppTextStyles.bodyStrong
                              .copyWith(color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 3),
                        ScrollableValueText(
                          device.mac,
                          style: AppTextStyles.mono
                              .copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.signal_wifi_4_bar_rounded,
                              color: signalColor,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${device.rssi} dBm',
                                style: AppTextStyles.secondaryStrong
                                    .copyWith(color: signalColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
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
