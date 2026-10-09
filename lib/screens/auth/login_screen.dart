import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';
import '../role_selection_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.entryRole,
    this.onBack,
    this.onRegister,
  });

  final AppEntryRole entryRole;
  final VoidCallback? onBack;
  final VoidCallback? onRegister;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _phone;
  late final TextEditingController _password;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final isFarmer = widget.entryRole == AppEntryRole.farmer;
    _phone = TextEditingController(
      text: isFarmer ? '+260977123456' : '+260970000001',
    );
    _password = TextEditingController(text: 'Password123');
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _roleTitle {
    switch (widget.entryRole) {
      case AppEntryRole.farmer:
        return 'Farmer sign in';
      case AppEntryRole.cooperative:
        return 'Cooperative sign in';
      case AppEntryRole.admin:
        return 'Admin sign in';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final ok = await auth.login(_phone.text.trim(), _password.text);
    if (!mounted) return;
    if (!ok) {
      showSnack(context, auth.error ?? 'Login failed', error: true);
    }
    // On success, AuthProvider notifies and _RootGate shows FarmerShell/AdminShell.
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;

    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _roleTitle,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Use your registered phone number and password.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 28),
                  SoftCard(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscure ? Icons.visibility_off : Icons.visibility,
                              ),
                              onPressed: () => setState(() => _obscure = !_obscure),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.isEmpty) ? 'Required' : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryPillButton(
                    label: 'Sign in',
                    loading: busy,
                    onPressed: busy ? null : _submit,
                  ),
                  if (widget.onRegister != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: busy ? null : widget.onRegister,
                      child: const Text('Create farmer account'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SoftCard(
                    color: AppColors.surfaceMint,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.key_outlined, size: 16, color: AppColors.primary),
                            SizedBox(width: 6),
                            Text(
                              'DEMO CREDENTIALS',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tap below to autofill seeded accounts for instant testing:',
                          style: TextStyle(fontSize: 12, color: AppColors.muted),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.person, size: 16, color: AppColors.primary),
                              label: const Text('Farmer (+260977123456)'),
                              onPressed: () {
                                setState(() {
                                  _phone.text = '+260977123456';
                                  _password.text = 'Password123';
                                });
                              },
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.admin_panel_settings, size: 16, color: AppColors.primary),
                              label: const Text('Insurer Admin (+260970000001)'),
                              onPressed: () {
                                setState(() {
                                  _phone.text = '+260970000001';
                                  _password.text = 'Password123';
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
