import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/dashboard.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.onBack,
    required this.onRegistered,
  });

  final VoidCallback? onBack;
  final void Function({
    required String phone,
    String? devCode,
    Map<String, dynamic>? pendingProfile,
  }) onRegistered;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _nrc = TextEditingController();
  final _phone = TextEditingController(text: '+26097');
  final _password = TextEditingController();
  final _farmSize = TextEditingController(text: '0.0');
  final _momo = TextEditingController();
  String? _district;
  String _gender = 'MALE';
  String _farmType = 'CROP';
  final _districts = ProductMeta.fallback().districts;

  @override
  void dispose() {
    _fullName.dispose();
    _nrc.dispose();
    _phone.dispose();
    _password.dispose();
    _farmSize.dispose();
    _momo.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_district == null) {
      showSnack(context, 'Select a district', error: true);
      return;
    }
    final auth = context.read<AuthProvider>();
    final result = await auth.registerFarmer(
      phone: _phone.text,
      password: _password.text,
      fullName: _fullName.text,
      nrc: _nrc.text,
      district: _district!,
    );
    if (!mounted) return;
    if (result == null) {
      showSnack(context, auth.error ?? 'Registration failed', error: true);
      return;
    }

    widget.onRegistered(
      phone: result.phone,
      devCode: result.devCode,
      pendingProfile: {
        'farmType': _farmType,
        'farmSizeHectares': double.tryParse(_farmSize.text) ?? 0,
        if (_momo.text.trim().isNotEmpty) 'mobileMoneyNumber': _momo.text.trim(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthProvider>().busy;

    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                  child: Row(
                    children: [
                      const Icon(Icons.agriculture, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'AgriProtect Zambia',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: widget.onBack,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      const Text(
                        'Farmer Registration',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Please provide your details to join the AgriProtect network and access support services.',
                        style: TextStyle(color: AppColors.muted, height: 1.4),
                      ),
                      const SizedBox(height: 18),
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('Personal Information'),
                            const Divider(height: 20),
                            TextFormField(
                              controller: _fullName,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                prefixIcon: Icon(Icons.person_outline),
                                hintText: 'John Doe',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'Required' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _nrc,
                              decoration: const InputDecoration(
                                labelText: 'NRC Number',
                                prefixIcon: Icon(Icons.badge_outlined),
                                hintText: '123456/12/1',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'Required' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number',
                                prefixIcon: Icon(Icons.phone_outlined),
                                hintText: '+260…',
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'Required' : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _password,
                              obscureText: true,
                              decoration: const InputDecoration(
                                labelText: 'Password',
                                prefixIcon: Icon(Icons.lock_outline),
                              ),
                              validator: (v) =>
                                  (v == null || v.length < 6) ? 'Min 6 characters' : null,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('Location & Demographics'),
                            const Divider(height: 20),
                            DropdownButtonFormField<String>(
                              // ignore: deprecated_member_use
                              value: _district,
                              decoration: const InputDecoration(
                                labelText: 'District',
                                prefixIcon: Icon(Icons.location_on_outlined),
                              ),
                              items: _districts
                                  .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                                  .toList(),
                              onChanged: (v) => setState(() => _district = v),
                              validator: (v) => v == null ? 'Required' : null,
                            ),
                            const SizedBox(height: 14),
                            const Text('Gender', style: TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final g in [
                                  ('MALE', 'Male'),
                                  ('FEMALE', 'Female'),
                                  ('OTHER', 'Other'),
                                ])
                                  ChoiceChip(
                                    label: Text(g.$2),
                                    selected: _gender == g.$1,
                                    onSelected: (_) => setState(() => _gender = g.$1),
                                    selectedColor: AppColors.primary,
                                    labelStyle: TextStyle(
                                      color: _gender == g.$1 ? Colors.white : AppColors.text,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('Farm Details'),
                            const Divider(height: 20),
                            const Text('Farm Type', style: TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSoft,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  for (final t in [
                                    ('CROP', 'Crop'),
                                    ('LIVESTOCK', 'Livestock'),
                                    ('MIXED', 'Mixed'),
                                  ])
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(() => _farmType = t.$1),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 150),
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          decoration: BoxDecoration(
                                            color: _farmType == t.$1
                                                ? AppColors.surface
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            t.$2,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: _farmType == t.$1
                                                  ? AppColors.primary
                                                  : AppColors.muted,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _farmSize,
                              keyboardType:
                                  const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Farm Size',
                                prefixIcon: Icon(Icons.square_foot),
                                suffixText: 'Hectares',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionLabel('Financial Setup'),
                            const Divider(height: 20),
                            TextFormField(
                              controller: _momo,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Mobile Money Number',
                                prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                                hintText: '09XX XXX XXX',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      PrimaryPillButton(
                        label: 'Verify & Continue  →',
                        loading: busy,
                        onPressed: busy ? null : _submit,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
