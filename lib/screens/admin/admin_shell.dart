import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import 'admin_home_screen.dart';
import 'admin_payments_screen.dart';
import 'admin_policies_screen.dart';
import 'farmers_list_screen.dart';
import 'risk_exposure_screen.dart';
import 'settings_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final Widget page;
    switch (_index) {
      case 1:
        page = const FarmersListScreen();
      case 2:
        page = const AdminPoliciesScreen();
      case 3:
        page = const RiskExposureScreen();
      case 4:
        page = const AdminPaymentsScreen();
      case 5:
        page = const SettingsScreen();
      default:
        page = const AdminHomeScreen();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppPage(
        maxWidth: 560,
        child: page,
      ),
      bottomNavigationBar: AppPage(
        maxWidth: 560,
        expand: false,
        child: AdminBottomNav(
          index: _index,
          onChanged: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}
