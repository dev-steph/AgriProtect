import 'package:flutter/material.dart';

import 'auth/login_screen.dart';
import 'auth/otp_screen.dart';
import 'auth/register_screen.dart';
import 'role_selection_screen.dart';
import 'splash_screen.dart';

enum _AuthStep { splash, role, login, register, otp }

/// In-flow auth (no Navigator.push). When [AuthProvider.isLoggedIn] becomes
/// true, [_RootGate] swaps this whole tree for FarmerShell / AdminShell.
class AuthFlow extends StatefulWidget {
  const AuthFlow({super.key});

  @override
  State<AuthFlow> createState() => _AuthFlowState();
}

class _AuthFlowState extends State<AuthFlow> {
  _AuthStep _step = _AuthStep.splash;
  AppEntryRole _role = AppEntryRole.farmer;
  String? _otpPhone;
  String? _otpDevCode;
  Map<String, dynamic>? _pendingProfile;

  void _goSplash() => setState(() => _step = _AuthStep.splash);
  void _goRole() => setState(() => _step = _AuthStep.role);

  void _goLogin(AppEntryRole role) {
    setState(() {
      _role = role;
      _step = _AuthStep.login;
    });
  }

  void _goRegister() => setState(() => _step = _AuthStep.register);

  void _goOtp({
    required String phone,
    String? devCode,
    Map<String, dynamic>? pendingProfile,
  }) {
    setState(() {
      _otpPhone = phone;
      _otpDevCode = devCode;
      _pendingProfile = pendingProfile;
      _step = _AuthStep.otp;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case _AuthStep.splash:
        return SplashScreen(onGetStarted: _goRole);
      case _AuthStep.role:
        return RoleSelectionScreen(
          onBack: _goSplash,
          onSelect: _goLogin,
        );
      case _AuthStep.login:
        return LoginScreen(
          entryRole: _role,
          onBack: _goRole,
          onRegister: _role == AppEntryRole.farmer ? _goRegister : null,
        );
      case _AuthStep.register:
        return RegisterScreen(
          onBack: () => _goLogin(AppEntryRole.farmer),
          onRegistered: ({
            required String phone,
            String? devCode,
            Map<String, dynamic>? pendingProfile,
          }) {
            _goOtp(
              phone: phone,
              devCode: devCode,
              pendingProfile: pendingProfile,
            );
          },
        );
      case _AuthStep.otp:
        return OtpScreen(
          phoneNumber: _otpPhone ?? '',
          initialDevCode: _otpDevCode,
          pendingProfile: _pendingProfile,
          onBack: _goRegister,
        );
    }
  }
}
