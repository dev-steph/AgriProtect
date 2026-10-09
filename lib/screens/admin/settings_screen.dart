import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<Map<String, dynamic>> _settings = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context.read<AuthProvider>().agriApi.getSettings();
      if (mounted) setState(() => _settings = list);
    } on ApiException catch (e) {
      if (mounted) {
        // Non-super-admin will get 403 — show friendly demo cards
        setState(() {
          _error = e.statusCode == 403
              ? null
              : e.message;
          if (e.statusCode == 403) {
            _settings = [
              {
                'key': 'WEATHER_API_KEY',
                'provider': 'Aggregator Hub',
                'value': '••••••••••••••••',
                'isActive': true,
                'lastSyncAt': null,
                '_demo': true,
              },
              {
                'key': 'MOBILE_MONEY_API_KEY',
                'provider': 'Aggregator Hub',
                'value': '••••••••••••••••',
                'isActive': true,
                'lastSyncAt': null,
                '_demo': true,
              },
              {
                'key': 'SMS_GATEWAY_API_KEY',
                'provider': "Africa's Talking",
                'value': '••••••••••••••••',
                'isActive': true,
                'lastSyncAt': null,
                '_demo': true,
              },
            ];
          }
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _label(String key) {
    switch (key) {
      case 'WEATHER_API_KEY':
        return 'Weather API';
      case 'MOBILE_MONEY_API_KEY':
        return 'Mobile Money API';
      case 'SMS_GATEWAY_API_KEY':
        return 'SMS Gateway API';
      default:
        return key;
    }
  }

  IconData _icon(String key) {
    switch (key) {
      case 'WEATHER_API_KEY':
        return Icons.wb_sunny_outlined;
      case 'MOBILE_MONEY_API_KEY':
        return Icons.account_balance_wallet_outlined;
      case 'SMS_GATEWAY_API_KEY':
        return Icons.sms_outlined;
      default:
        return Icons.key;
    }
  }

  Future<void> _edit(Map<String, dynamic> setting) async {
    if (setting['_demo'] == true) {
      await showDummyFlow(
        context,
        title: 'Super Admin only',
        body: 'Sign in as SUPER_ADMIN to update real settings via the API.',
      );
      return;
    }
    final key = setting['key']?.toString() ?? '';
    final valueCtrl = TextEditingController();
    final providerCtrl = TextEditingController(
      text: setting['provider']?.toString() ?? '',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Update $key'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: valueCtrl,
              decoration: const InputDecoration(labelText: 'New API key value'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: providerCtrl,
              decoration: const InputDecoration(labelText: 'Provider'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (ok != true || valueCtrl.text.trim().isEmpty || !mounted) return;
    final api = context.read<AuthProvider>().agriApi;
    try {
      await api.upsertSetting(
        key,
        value: valueCtrl.text.trim(),
        provider: providerCtrl.text.trim().isEmpty ? null : providerCtrl.text.trim(),
      );
      if (!mounted) return;
      showSnack(context, 'Setting updated');
      _load();
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  Future<void> _test(String key, {bool demo = false}) async {
    if (demo) {
      await showDummyFlow(
        context,
        title: 'Test connection',
        body: 'Simulated connectivity check succeeded.',
        confirmLabel: 'OK',
      );
      return;
    }
    try {
      final res =
          await context.read<AuthProvider>().agriApi.testSettingConnection(key);
      if (mounted) {
        showSnack(
          context,
          res['connected'] == true
              ? 'Connected · ${formatRelative(res['testedAt']?.toString())}'
              : 'Connection failed',
        );
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    BrandHeader(
                      trailing: PopupMenuButton<String>(
                        icon: const CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.surfaceSoft,
                          child: Icon(Icons.person_outline, color: AppColors.primary),
                        ),
                        onSelected: (v) {
                          if (v == 'logout') {
                            context.read<AuthProvider>().logout();
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'logout', child: Text('Sign out')),
                        ],
                      ),
                    ),
                    const Text(
                      'System Settings',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'API Configuration',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._settings.map((s) {
                      final key = s['key']?.toString() ?? '';
                      final demo = s['_demo'] == true;
                      final active = s['isActive'] == true;
                      final isSms = key == 'SMS_GATEWAY_API_KEY';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SoftCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppColors.surfaceSoft,
                                    child: Icon(_icon(key), color: AppColors.primary),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _label(key),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: active
                                                    ? AppColors.primary
                                                    : AppColors.muted,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              active ? 'Connected' : 'Inactive',
                                              style: TextStyle(
                                                color: active
                                                    ? AppColors.primary
                                                    : AppColors.muted,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (s['provider'] != null &&
                                  key == 'MOBILE_MONEY_API_KEY') ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'PROVIDER',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: AppColors.muted,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        s['provider']?.toString() ?? '',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            'API KEY',
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: AppColors.muted,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            s['value']?.toString() ?? '••••••••••••••••',
                                            style: const TextStyle(letterSpacing: 1.2),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.copy_outlined, size: 18),
                                      onPressed: () => showSnack(
                                        context,
                                        'Keys are masked — nothing to copy',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Last Sync: ${formatRelative(s['lastSyncAt']?.toString())}',
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                              if (isSms) ...[
                                const SizedBox(height: 10),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentSoft,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: AppColors.accent.withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'BALANCE',
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.warning,
                                              ),
                                            ),
                                            Text(
                                              '12,450 SMS remaining',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.warning,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.trending_up, color: AppColors.warning),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              if (isSms)
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _edit(s),
                                        child: const Text('Settings'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () => showDummyFlow(
                                          context,
                                          title: 'SMS Top Up',
                                          body:
                                              'Demo top-up: would open Africa\'s Talking billing. No charge applied.',
                                          confirmLabel: 'Simulate top-up',
                                        ),
                                        child: const Text('Top Up'),
                                      ),
                                    ),
                                  ],
                                )
                              else if (key == 'MOBILE_MONEY_API_KEY')
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton(
                                    onPressed: () => _edit(s),
                                    child: const Text('Manage Credentials'),
                                  ),
                                )
                              else
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _edit(s),
                                        child: const Text('Edit'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => showDummyFlow(
                                          context,
                                          title: 'Regenerate key',
                                          body:
                                              'Would rotate the key on the provider side. Demo only.',
                                          confirmLabel: 'Simulate regenerate',
                                          onConfirm: () =>
                                              _test(key, demo: demo),
                                        ),
                                        child: const Text('Regenerate'),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    PrimaryPillButton(
                      label: 'Save All Changes',
                      onPressed: () => showSnack(
                        context,
                        'Settings are saved per-key when you edit them.',
                      ),
                    ),
                  ],
                ),
    );
  }
}
