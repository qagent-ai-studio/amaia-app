import 'package:amaia/pages/config_page.dart';
import 'package:amaia/pages/inbox_page.dart';
import 'package:amaia/pages/info_page.dart';
import 'package:amaia/pages/send_sms_page.dart';
import 'package:amaia/services/push/push_bootstrap.dart';
import 'package:amaia/services/push/push_service.dart';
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
  const HomeShell({super.key, this.pages, this.inbox});

  static const int inboxIndex = 3;

  final List<Widget>? pages;
  final InboxSource? inbox;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int currentPageIndex = 0;

  InboxSource? get _inbox => widget.inbox ?? pushService;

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
    final pages = widget.pages ??
        <Widget>[
          const SendSmsPage(),
          const InfoPage(),
          const ConfigPage(),
          if (inbox != null) InboxPage(source: inbox),
        ];
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          setState(() {
            currentPageIndex = index;
          });
        },
        selectedIndex: currentPageIndex,
        destinations: <Widget>[
          const NavigationDestination(
            selectedIcon: Icon(Icons.support_agent),
            icon: Icon(Icons.support_agent),
            label: 'Ayuda',
          ),
          const NavigationDestination(
            selectedIcon: Icon(Icons.info_outline),
            icon: Icon(Icons.info),
            label: 'Información',
          ),
          const NavigationDestination(
            selectedIcon: Icon(Icons.info_outline),
            icon: Icon(Icons.settings),
            label: 'Configuración',
          ),
          if (pages.length > HomeShell.inboxIndex)
            NavigationDestination(
              icon: _inboxIcon(Icons.notifications_none),
              selectedIcon: _inboxIcon(Icons.notifications),
              label: InboxPage.title,
            ),
        ],
      ),
      body: pages[currentPageIndex],
    );
  }

  Widget _inboxIcon(IconData icon) {
    final unread = _inbox?.unreadCount;
    if (unread == null) return Icon(icon);
    return ValueListenableBuilder<int>(
      valueListenable: unread,
      builder: (context, count, _) => Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        child: Icon(icon),
      ),
    );
  }

  void _showInbox() {
    if (!mounted || _inbox?.openedNotification.value == null) return;
    final pages = widget.pages;
    if (pages != null && pages.length <= HomeShell.inboxIndex) return;
    setState(() => currentPageIndex = HomeShell.inboxIndex);
  }
}
