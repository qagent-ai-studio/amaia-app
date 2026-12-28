import 'dart:async';

import 'package:amaia/db/database_helper.dart';
import 'package:amaia/models/information.dart';
import 'package:amaia/pages/check_step_phone_page.dart';
import 'package:amaia/theme/app_colors.dart';
import 'package:amaia/theme/app_localizations.dart';
import 'package:amaia/theme/app_text_styles.dart';
import 'package:amaia/theme/app_theme.dart';
import 'package:amaia/widgets/app_logo.dart';
import 'package:amaia/widgets/version_label.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClosePage extends StatelessWidget {
  const ClosePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: AppTheme.builder,
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: const Scaffold(
        body: SafeArea(child: _Close()),
      ),
    );
  }
}

class _Close extends StatefulWidget {
  const _Close();

  @override
  State<_Close> createState() => _CloseState();
}

class _CloseState extends State<_Close> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 5), () async {
      Information? infoAlive;
      final DatabaseHelper dbHelper = DatabaseHelper();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active', '0');
      await prefs.remove('phone');
      await prefs.remove('name');

      final List<Map<String, dynamic>> tableAlive = await dbHelper.getItems();

      if (tableAlive.isNotEmpty) {
        infoAlive = Information.fromMap(tableAlive[0]);
        await dbHelper.updateItem(infoAlive.id, {
          'id': infoAlive.id,
          'name': 'alive',
          'value': 0,
        });
      }

      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const CheckPhoneStepPage()),
          (Route<dynamic> route) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return const ClosePageView();
  }
}

class ClosePageView extends StatelessWidget {
  const ClosePageView({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.pageGradient),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 40, 10, 20),
        child: ListView(
          children: <Widget>[
            const AppLogo(),
            const SizedBox(height: 10),
            const VersionLabel(),
            const SizedBox(height: 20),
            const ListTile(contentPadding: EdgeInsets.fromLTRB(15, 10, 25, 0)),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox.square(
                  dimension: 51,
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.textSecondary),
                  ),
                ),
                Text(
                  'Cerrando cuenta ...',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.secondary
                      .copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
