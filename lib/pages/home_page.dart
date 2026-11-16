import 'package:amaia/pages/config_page.dart';
import 'package:amaia/pages/info_page.dart';
import 'package:amaia/pages/send_sms_page.dart';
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
  const HomeShell({super.key, this.pages});

  final List<Widget>? pages;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int currentPageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = widget.pages ??
        const <Widget>[SendSmsPage(), InfoPage(), ConfigPage()];
    return Scaffold(
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          setState(() {
            currentPageIndex = index;
          });
        },
        selectedIndex: currentPageIndex,
        destinations: const <Widget>[
          NavigationDestination(
            selectedIcon: Icon(Icons.support_agent),
            icon: Icon(Icons.support_agent),
            label: 'Ayuda',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.info_outline),
            icon: Icon(Icons.info),
            label: 'Información',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.info_outline),
            icon: Icon(Icons.settings),
            label: 'Configuración',
          ),
        ],
      ),
      body: pages[currentPageIndex],
    );
  }
}
