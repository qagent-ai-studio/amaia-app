import 'package:amaia/pages/alerts_page.dart';
import 'package:amaia/pages/config_page.dart';
import 'package:amaia/pages/info_page.dart';
import 'package:amaia/pages/reminders/reminders_page.dart';
import 'package:amaia/pages/send_sms_page.dart';
import 'package:amaia/services/push/push_bootstrap.dart';
import 'package:amaia/services/push/push_service.dart';
import 'package:amaia/services/reminders/reminders_bootstrap.dart';
import 'package:amaia/services/reminders/reminders_repository.dart';
import 'package:amaia/services/video_calls/video_calls_repository.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:flutter/material.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
        canPop: false,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            builder: AppTheme.builder,
            locale: appLocale,
            supportedLocales: appSupportedLocales,
            localizationsDelegates: appLocalizationsDelegates,
            home: const Scaffold(
              body: HomeShell(),
            )));
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    this.pages,
    this.inbox,
    this.reminders,
    this.videoCalls,
  });

  static const int alertsIndex = 2;

  final List<Widget>? pages;
  final InboxSource? inbox;
  final RemindersSource? reminders;
  final VideoCallsSource? videoCalls;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int currentPageIndex = 0;

  InboxSource? get _inbox => widget.inbox ?? pushService;

  RemindersSource? get _reminders => widget.reminders ?? remindersRepository;

  VideoCallsSource? get _videoCalls =>
      widget.videoCalls ?? videoCallsRepository;

  @override
  void initState() {
    super.initState();
    _inbox?.openedNotification.addListener(_showInbox);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showInbox());
  }

  @override
  void dispose() {
    _inbox?.openedNotification.removeListener(_showInbox);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inbox = _inbox;
    final reminders = _reminders;
    final pages = widget.pages ??
        <Widget>[
          const SendSmsPage(),
          const InfoPage(),
          if (inbox != null)
            AlertsPage(
              inbox: inbox,
              reminders: reminders == null
                  ? const SizedBox.shrink()
                  : RemindersPage(
                      source: reminders,
                      videoCalls: _videoCalls,
                    ),
            ),
          const ConfigPage(),
        ];
    final hasAlerts = pages.length > HomeShell.alertsIndex + 1;
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          setState(() {
            currentPageIndex = index;
          });
        },
        selectedIndex: currentPageIndex,
        indicatorColor: AppColors.infoTint,
        destinations: <Widget>[
          const NavigationDestination(
            selectedIcon:
                Icon(Icons.support_agent, color: AppColors.navSelected),
            icon: Icon(Icons.support_agent_outlined),
            label: 'Ayuda',
          ),
          const NavigationDestination(
            selectedIcon: Icon(Icons.info, color: AppColors.navSelected),
            icon: Icon(Icons.info_outline),
            label: 'Info',
          ),
          if (hasAlerts)
            NavigationDestination(
              icon: _inboxIcon(Icons.notifications_none),
              selectedIcon: _inboxIcon(
                Icons.notifications,
                color: AppColors.navSelected,
              ),
              label: AlertsPage.title,
            ),
          const NavigationDestination(
            selectedIcon: Icon(Icons.settings, color: AppColors.navSelected),
            icon: Icon(Icons.settings_outlined),
            label: 'Ajustes',
          ),
        ],
      ),
      body: pages[currentPageIndex],
    );
  }

  Widget _inboxIcon(IconData icon, {Color? color}) {
    final unread = _inbox?.unreadCount;
    if (unread == null) return Icon(icon, color: color);
    return ValueListenableBuilder<int>(
      valueListenable: unread,
      builder: (context, count, _) => Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Icon(icon, color: color),
      ),
    );
  }

  void _showInbox() {
    if (!mounted || _inbox?.openedNotification.value == null) return;
    final pages = widget.pages;
    if (pages != null && pages.length <= HomeShell.alertsIndex + 1) return;
    setState(() => currentPageIndex = HomeShell.alertsIndex);
  }
}
