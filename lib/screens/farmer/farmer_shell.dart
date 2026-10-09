import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import 'dashboard_screen.dart';
import 'payments_screen.dart';
import 'policies_screen.dart';
import 'profile_screen.dart';
import 'weather_screen.dart';

class FarmerShell extends StatefulWidget {
  const FarmerShell({super.key});

  @override
  State<FarmerShell> createState() => _FarmerShellState();
}

class _FarmerShellState extends State<FarmerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final Widget page;
    switch (_index) {
      case 1:
        page = const PoliciesScreen();
      case 2:
        page = const WeatherScreen();
      case 3:
        page = const PaymentsScreen();
      case 4:
        page = const ProfileScreen();
      default:
        page = DashboardScreen(onOpenPayments: () => setState(() => _index = 3));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: AppPage(child: page),
      // expand: false so the nav does not steal the full screen height
      bottomNavigationBar: AppPage(
        expand: false,
        child: FarmerBottomNav(
          index: _index,
          onChanged: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}
