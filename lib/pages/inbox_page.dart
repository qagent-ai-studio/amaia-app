import 'package:amaia/services/push/push_notification_item.dart';
import 'package:amaia/services/push/push_service.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class InboxPage extends StatefulWidget {
  const InboxPage({super.key, required this.source, this.embedded = false});

  static const String title = 'Notificaciones';
  static const String refreshLabel = 'Actualizar notificaciones';
  static const String emptyMessage = 'No tienes notificaciones.';
  static const String offlineBanner =
      'Sin conexión. Las notificaciones pueden no estar actualizadas.';
  static const String offlineEmptyMessage =
      'No hay conexión para cargar las notificaciones.';
  static const String retryLabel = 'Reintentar';
  static const String loadingLabel = 'Cargando notificaciones';
  static const String readLabel = 'Leído';
  static const String unreadLabel = 'No leído';
  static const String unreadSection = 'No leídas';
  static const String readSection = 'Leídas';
  static const String noUnreadMessage = 'No tienes notificaciones nuevas.';

  final InboxSource source;
  final bool embedded;

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  InboxResult? _result;
  bool _loading = true;
  String? _highlightedId;

  @override
  void initState() {
    super.initState();
    widget.source.inboxVersion.addListener(_load);
    widget.source.openedNotification.addListener(_onOpened);
    _onOpened();
    _load();
  }

  @override
  void dispose() {
    widget.source.inboxVersion.removeListener(_load);
    widget.source.openedNotification.removeListener(_onOpened);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final refresh = IconButton(
      tooltip: InboxPage.refreshLabel,
      icon: const Icon(Icons.refresh, color: AppColors.textPrimary),
      onPressed: _loading ? null : _load,
    );
    if (widget.embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
            child: Align(alignment: Alignment.centerRight, child: refresh),
          ),
          Expanded(child: _content()),
        ],
      );
    }
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        InboxPage.title,
                        style: AppTextStyles.heading
                            .copyWith(color: AppColors.textPrimary),
                      ),
                    ),
                  ),
                  refresh,
                ],
              ),
            ),
            Expanded(child: _content()),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    final result = _result;
    if (result == null) {
      return const Center(
        child:
            CircularProgressIndicator(semanticsLabel: InboxPage.loadingLabel),
      );
    }
    if (result.items.isEmpty) {
      return result.offline
          ? _offlineEmpty()
          : _message(InboxPage.emptyMessage);
    }
    final unread = result.items.where((item) => !item.read).toList();
    final read = result.items.where((item) => item.read).toList();
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (result.offline) _offlineBanner(),
          _sectionHeader('${InboxPage.unreadSection} (${unread.length})'),
          if (unread.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                InboxPage.noUnreadMessage,
                style:
                    AppTextStyles.body.copyWith(color: AppColors.textSecondary),
              ),
            ),
          for (final item in unread) _tile(item),
          if (read.isNotEmpty) ...[
            _sectionHeader(InboxPage.readSection),
            for (final item in read) _tile(item),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 10),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style:
              AppTextStyles.titleSmall.copyWith(color: AppColors.textPrimary),
        ),
      ),
    );
  }

  Widget _tile(PushNotificationItem item) => _InboxTile(
        item: item,
        highlighted: item.id == _highlightedId,
        dateText: _dateFormat.format(item.sentAt),
        onOpen: () => _markRead(item),
      );

  Widget _offlineBanner() {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.warningTint,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          InboxPage.offlineBanner,
          style: AppTextStyles.body.copyWith(color: AppColors.warning),
        ),
      ),
    );
  }

  Widget _offlineEmpty() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          InboxPage.offlineEmptyMessage,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: 16),
        Center(
          child: FilledButton(
            onPressed: _load,
            child: const Text(InboxPage.retryLabel),
          ),
        ),
      ],
    );
  }

  Widget _message(String text) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    final result = await widget.source.loadInbox();
    if (!mounted) return;
    setState(() {
      _result = result;
      _loading = false;
    });
  }

  void _onOpened() {
    final id = widget.source.openedNotification.value;
    if (id == null) return;
    setState(() => _highlightedId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.source.consumeOpenedNotification();
      _load();
    });
  }

  Future<void> _markRead(PushNotificationItem item) async {
    final result = _result;
    if (result == null) return;
    setState(() {
      _result = InboxResult(
        items: [
          for (final current in result.items)
            current.id == item.id ? current.copyWith(read: true) : current,
        ],
        offline: result.offline,
      );
    });
    await widget.source.markRead(item.id);
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile({
    required this.item,
    required this.highlighted,
    required this.dateText,
    required this.onOpen,
  });

  final PushNotificationItem item;
  final bool highlighted;
  final String dateText;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final statusText = item.read ? InboxPage.readLabel : InboxPage.unreadLabel;
    final reminder = item.type == PushNotificationType.reminder;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: highlighted
            ? const BorderSide(color: AppColors.brand, width: 2)
            : BorderSide.none,
      ),
      child: MergeSemantics(
        child: Semantics(
          button: !item.read,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: item.read ? null : onOpen,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color:
                          reminder ? AppColors.accentTint : AppColors.infoTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      reminder
                          ? Icons.calendar_month_rounded
                          : Icons.info_outline_rounded,
                      color: reminder ? AppColors.accent : AppColors.info,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: AppTextStyles.bodyStrong
                              .copyWith(color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.body,
                          style: AppTextStyles.secondary
                              .copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(
                              dateText,
                              style: AppTextStyles.secondary
                                  .copyWith(color: AppColors.textSecondary),
                            ),
                            Text(
                              statusText,
                              style: AppTextStyles.secondaryStrong.copyWith(
                                color: item.read
                                    ? AppColors.textSecondary
                                    : AppColors.brand,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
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
