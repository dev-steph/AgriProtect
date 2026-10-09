import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.phoneNumber,
    this.initialDevCode,
    this.pendingProfile,
    this.onBack,
  });

  final String phoneNumber;
  final String? initialDevCode;
  final Map<String, dynamic>? pendingProfile;
  final VoidCallback? onBack;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _controllers = List.generate(4, (_) => TextEditingController());
  final _focus = List.generate(4, (_) => FocusNode());
  String? _devCode;
  int _seconds = 59;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _devCode = widget.initialDevCode;
    if (_devCode != null && _devCode!.length == 4) {
      for (var i = 0; i < 4; i++) {
        _controllers[i].text = _devCode![i];
      }
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds <= 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  Future<void> _verify() async {
    if (_code.length != 4) {
      showSnack(context, 'Enter the 4-digit code', error: true);
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.verifyOtp(widget.phoneNumber, _code);
    if (!mounted) return;
    if (!ok) {
      showSnack(context, auth.error ?? 'Invalid code', error: true);
      return;
    }
    if (widget.pendingProfile != null) {
      try {
        await auth.agriApi.updateMyFarmerProfile(widget.pendingProfile!);
      } catch (_) {}
    }
    // AuthProvider.isLoggedIn → _RootGate shows FarmerShell.
  }

  Future<void> _resend() async {
    if (_seconds > 0) return;
    final auth = context.read<AuthProvider>();
    final result = await auth.resendOtp(widget.phoneNumber);
    if (!mounted) return;
    if (result == null) {
      showSnack(context, auth.error ?? 'Could not resend', error: true);
      return;
    }
    setState(() {
      _devCode = result.devCode;
      _seconds = 59;
      if (_devCode != null && _devCode!.length == 4) {
        for (var i = 0; i < 4; i++) {
          _controllers[i].text = _devCode![i];
        }
      }
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds <= 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
    showSnack(context, 'Code resent${_devCode != null ? ': $_devCode' : ''}');
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;

    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  ),
                ),
                const SizedBox(height: 20),
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: AppColors.primary,
                  child: Icon(Icons.verified_user, color: Colors.white, size: 36),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Verify Your Number',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter the 4-digit code sent to ${widget.phoneNumber}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted),
                ),
                if (_devCode != null) ...[
                  const SizedBox(height: 12),
                  SoftCard(
                    color: AppColors.accentSoft,
                    borderColor: AppColors.accent.withValues(alpha: 0.4),
                    child: Text(
                      'Code (shown when SMS not delivered or OTP_INCLUDE_CODE=true):\n$_devCode\n\n'
                      'For real SMS: Africa\'s Talking sandbox + whitelist your +260 number.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (i) {
                    return Container(
                      width: 56,
                      height: 56,
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      child: TextField(
                        controller: _controllers[i],
                        focusNode: _focus[i],
                        textAlign: TextAlign.center,
                        keyboardType: TextInputType.number,
                        maxLength: 1,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          counterText: '',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 2,
                            ),
                          ),
                        ),
                        onChanged: (v) {
                          if (v.isNotEmpty && i < 3) {
                            _focus[i + 1].requestFocus();
                          }
                          if (v.isEmpty && i > 0) {
                            _focus[i - 1].requestFocus();
                          }
                        },
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 24),
                const Text(
                  "Didn't receive the code?",
                  style: TextStyle(color: AppColors.muted),
                ),
                TextButton(
                  onPressed: _seconds > 0 || busy ? null : _resend,
                  child: Text(
                    _seconds > 0 ? 'Resend Code in ${_seconds}s' : 'Resend Code',
                    style: TextStyle(
                      color: _seconds > 0 ? AppColors.muted : AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                PrimaryPillButton(
                  label: 'Complete Registration  →',
                  loading: busy,
                  onPressed: busy ? null : _verify,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
