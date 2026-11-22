import 'package:amaia/pages/inbox_page.dart';
import 'package:amaia/services/push/push_service.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:flutter/material.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({
    super.key,
    required this.inbox,
    required this.reminders,
  });

  static const String title = 'Alertas';
  static const String remindersTab = 'Mis recordatorios';
  static const String notificationsTab = InboxPage.title;
  static const int remindersIndex = 0;
  static const int notificationsIndex = 1;

  final InboxSource inbox;
  final Widget reminders;

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.inbox.openedNotification.value == null
        ? AlertsPage.remindersIndex
        : AlertsPage.notificationsIndex,
  );

  @override
  void initState() {
    super.initState();
    widget.inbox.openedNotification.addListener(_showNotifications);
  }

  @override
  void dispose() {
    widget.inbox.openedNotification.removeListener(_showNotifications);
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Semantics(
                header: true,
                child: Text(
                  AlertsPage.title,
                  style: AppTextStyles.heading
                      .copyWith(color: AppColors.textPrimary),
                ),
              ),
            ),
            TabBar(
              controller: _tabs,
              labelColor: AppColors.accent,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.accent,
              labelStyle: AppTextStyles.bodyStrong,
              unselectedLabelStyle: AppTextStyles.body,
              dividerColor: AppColors.divider,
              tabs: [
                const Tab(text: AlertsPage.remindersTab),
                Tab(child: _notificationsLabel()),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  widget.reminders,
                  InboxPage(source: widget.inbox, embedded: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _notificationsLabel() {
    return ValueListenableBuilder<int>(
      valueListenable: widget.inbox.unreadCount,
      builder: (context, count, _) => Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        offset: const Offset(14, -6),
        child: const Text(AlertsPage.notificationsTab),
      ),
    );
  }

  void _showNotifications() {
    if (widget.inbox.openedNotification.value == null) return;
    _tabs.animateTo(AlertsPage.notificationsIndex);
  }
}
