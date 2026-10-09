import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/auth_flow.dart';
import 'screens/farmer/farmer_shell.dart';
import 'theme/app_theme.dart';

class AgriProtectApp extends StatelessWidget {
  const AgriProtectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider()..bootstrap(),
      child: MaterialApp(
        title: 'AgriProtect',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _RootGate(),
      ),
    );
  }
}

/// Single root: no stacked Login routes on top of home (that caused “nothing
/// happens” / endless loading after sign-in).
class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.bootstrapping) {
      return const Scaffold(
        backgroundColor: AppColors.primary,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.agriculture, size: 56, color: Colors.white),
              SizedBox(height: 16),
              Text(
                'AgriProtect',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 20),
              CircularProgressIndicator(color: AppColors.accent),
            ],
          ),
        ),
      );
    }

    if (auth.isLoggedIn) {
      if (auth.user!.isFarmer) {
        return const FarmerShell();
      }
      return const AdminShell();
    }

    return const AuthFlow();
  }
}
