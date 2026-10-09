import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class RiskExposureScreen extends StatefulWidget {
  const RiskExposureScreen({super.key});

  @override
  State<RiskExposureScreen> createState() => _RiskExposureScreenState();
}

class _RiskExposureScreenState extends State<RiskExposureScreen> {
  Map<String, dynamic>? _data;
  List<Map<String, dynamic>> _events = [];
  final _district = TextEditingController(text: 'Copperbelt');
  bool _loading = true;
  bool _running = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _district.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = context.read<AuthProvider>().agriApi;
      final data = await api.getRiskExposure();
      List<Map<String, dynamic>> events = [];
      try {
        events = await api.getActiveTriggers(_district.text.trim());
      } catch (_) {}
      if (mounted) {
        setState(() {
          _data = data;
          _events = events;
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

  Future<void> _runTriggers() async {
    setState(() => _running = true);
    try {
      final res = await context
          .read<AuthProvider>()
          .agriApi
          .runTriggersForDistrict(_district.text.trim());
      if (mounted) {
        showSnack(
          context,
          'Evaluated ${res['evaluated'] ?? 0}, triggered ${res['triggered'] ?? 0}',
        );
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  double _riskValue(String? level) {
    switch (level?.toUpperCase()) {
      case 'CRITICAL':
        return 1;
      case 'ELEVATED':
        return 0.75;
      case 'MODERATE':
        return 0.45;
      default:
        return 0.15;
    }
  }

  @override
  Widget build(BuildContext context) {
    final byDistrict = parseMapList(_data?['byDistrict']);
    final level = parseString(_data?['systemRiskLevel'], 'LOW');

    return SafeArea(
      child: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      const BrandHeader(),
                      const Text(
                        'Risk Exposure',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 12),
                      SoftCard(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Total Insured Value',
                                        style: TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        money(
                                          _data?['totalInsuredValue'],
                                          compact: true,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      const Text(
                                        'Projected Payouts',
                                        style: TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      Text(
                                        money(
                                          _data?['projectedPayouts'],
                                          compact: true,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                const Text(
                                  'System Risk Level',
                                  style: TextStyle(color: AppColors.muted),
                                ),
                                const Spacer(),
                                Text(
                                  level,
                                  style: const TextStyle(
                                    color: AppColors.warning,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _riskValue(level),
                                minHeight: 10,
                                backgroundColor: AppColors.surfaceSoft,
                                color: AppColors.accent,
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
                            const Text(
                              'Run weather evaluation',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Pulls live Open-Meteo data and evaluates active policies.',
                              style: TextStyle(color: AppColors.muted, fontSize: 13),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _district,
                              decoration: const InputDecoration(
                                labelText: 'District',
                              ),
                            ),
                            const SizedBox(height: 10),
                            PrimaryPillButton(
                              label: _running ? 'Running…' : 'Run triggers now',
                              loading: _running,
                              onPressed: _running ? null : _runTriggers,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Trigger events',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 8),
                      if (_events.isEmpty && byDistrict.isEmpty)
                        const SoftCard(
                          child: Text(
                            'No triggered events yet. Run evaluation after farmers have ACTIVE policies.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      else if (_events.isNotEmpty)
                        ..._events.map((e) {
                          final policy = parseMap(e['policy']);
                          final farmer = parseMap(policy?['farmer']);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SoftCard(
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppColors.dangerSoft,
                                    child: const Icon(
                                      Icons.warning_amber,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          parseString(e['triggerType'], 'TRIGGER'),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${parseString(farmer?['fullName'], 'Farmer')} · ${parseString(farmer?['district'])}',
                                          style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusChip(parseString(e['status'], 'TRIGGERED')),
                                ],
                              ),
                            ),
                          );
                        })
                      else
                        ...byDistrict.map((d) {
                          final triggered = parseIntOr(d['triggeredCount']);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SoftCard(
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: triggered > 0
                                        ? AppColors.dangerSoft
                                        : AppColors.accentSoft,
                                    child: Icon(
                                      triggered > 0
                                          ? Icons.water_drop
                                          : Icons.local_fire_department,
                                      color: triggered > 0
                                          ? AppColors.danger
                                          : AppColors.warning,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          parseString(d['district'], '—'),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Text(
                                          '${parseIntOr(d['activePoliciesCount'])} policies · TIV ${money(d['totalInsuredValue'], compact: true)}',
                                          style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusChip(
                                    triggered > 0 ? 'Triggered' : 'Monitoring',
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}
