import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/dashboard.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;
  ProductMeta? _meta;
  bool _loading = true;
  String? _error;
  String? _farmType;
  String? _cropType;
  String? _livestockType;
  final _farmSize = TextEditingController();
  final _momo = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _farmSize.dispose();
    _momo.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<AuthProvider>().agriApi;
      final profile = await api.getMyFarmerProfile();
      final meta = await api.getProductMeta();
      if (mounted) {
        setState(() {
          _profile = profile;
          _meta = meta;
          _farmType = profile['farmType']?.toString();
          _cropType = profile['cropType']?.toString();
          _livestockType = profile['livestockType']?.toString();
          _farmSize.text = profile['farmSizeHectares']?.toString() ?? '';
          _momo.text = profile['mobileMoneyNumber']?.toString() ?? '';
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    try {
      final body = <String, dynamic>{
        if (_farmType != null) 'farmType': _farmType,
        if (_cropType != null) 'cropType': _cropType,
        if (_livestockType != null) 'livestockType': _livestockType,
        if (_farmSize.text.isNotEmpty)
          'farmSizeHectares': double.tryParse(_farmSize.text),
        if (_momo.text.isNotEmpty) 'mobileMoneyNumber': _momo.text.trim(),
      };
      await context.read<AuthProvider>().agriApi.updateMyFarmerProfile(body);
      if (mounted) showSnack(context, 'Profile updated');
      _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final meta = _meta ?? ProductMeta.fallback();

    return SafeArea(
      child: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    BrandHeader(
                      trailing: IconButton(
                        icon: const Icon(Icons.logout, color: AppColors.primary),
                        onPressed: () => context.read<AuthProvider>().logout(),
                      ),
                    ),
                    SoftCard(
                      color: AppColors.surfaceMint,
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: AppColors.primary,
                            child: Text(
                              (_profile?['fullName']?.toString() ?? 'F')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 22,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _profile?['fullName']?.toString() ?? 'Farmer',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                                Text(
                                  user?.phoneNumber ?? '',
                                  style: const TextStyle(color: AppColors.muted),
                                ),
                                Text(
                                  '${_profile?['district'] ?? ''} · NRC ${_profile?['nrcNumber'] ?? ''}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SectionLabel('Farm details'),
                          const Divider(height: 20),
                          DropdownButtonFormField<String>(
                            // ignore: deprecated_member_use
                            value: _farmType,
                            decoration: const InputDecoration(labelText: 'Farm type'),
                            items: const [
                              DropdownMenuItem(value: 'CROP', child: Text('Crop')),
                              DropdownMenuItem(
                                value: 'LIVESTOCK',
                                child: Text('Livestock'),
                              ),
                              DropdownMenuItem(value: 'MIXED', child: Text('Mixed')),
                            ],
                            onChanged: (v) => setState(() => _farmType = v),
                          ),
                          const SizedBox(height: 12),
                          const Text('Crop type', style: TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: meta.cropTypes.map((c) {
                              final selected = _cropType == c;
                              return FilterChip(
                                label: Text(c),
                                selected: selected,
                                onSelected: (_) => setState(() => _cropType = c),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : AppColors.text,
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Livestock type',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            children: meta.livestockTypes.map((c) {
                              final selected = _livestockType == c;
                              return FilterChip(
                                label: Text(c),
                                selected: selected,
                                onSelected: (_) => setState(() => _livestockType = c),
                                selectedColor: AppColors.primary,
                                labelStyle: TextStyle(
                                  color: selected ? Colors.white : AppColors.text,
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _farmSize,
                            keyboardType:
                                const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Farm size (hectares)',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _momo,
                            decoration: const InputDecoration(
                              labelText: 'Mobile money number',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryPillButton(label: 'Save profile', onPressed: _save),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => context.read<AuthProvider>().logout(),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
    );
  }
}
