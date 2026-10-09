import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';
import 'buy_insurance/buy_insurance_flow.dart';

class PoliciesScreen extends StatefulWidget {
  const PoliciesScreen({super.key});

  @override
  State<PoliciesScreen> createState() => _PoliciesScreenState();
}

class _PoliciesScreenState extends State<PoliciesScreen> {
  List<Map<String, dynamic>> _policies = [];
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
      final list = await context.read<AuthProvider>().agriApi.getMyPolicies();
      if (mounted) setState(() => _policies = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const BrandHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Policies',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BuyInsuranceFlow()),
                    );
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Buy'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _load)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _policies.isEmpty
                            ? ListView(
                                children: [
                                  const SizedBox(height: 60),
                                  const Icon(Icons.shield_outlined,
                                      size: 56, color: AppColors.muted),
                                  const SizedBox(height: 12),
                                  const Center(
                                    child: Text(
                                      'No policies yet',
                                      style: TextStyle(color: AppColors.muted),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 48),
                                    child: PrimaryPillButton(
                                      label: 'Buy Insurance',
                                      onPressed: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => const BuyInsuranceFlow(),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _policies.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (context, i) {
                                  final p = _policies[i];
                                  final product =
                                      p['product'] as Map<String, dynamic>?;
                                  return SoftCard(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                product?['name']?.toString() ??
                                                    'Policy',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                            StatusChip(
                                              p['status']?.toString() ?? '',
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          p['policyNumber']?.toString() ?? '',
                                          style: const TextStyle(color: AppColors.muted),
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Cover ${money(p['coverageAmount'])}',
                                              ),
                                            ),
                                            Text(
                                              '${formatDate(p['startDate']?.toString())} → ${formatDate(p['endDate']?.toString())}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.muted,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (parseString(p['status']) ==
                                            'PENDING_PAYMENT') ...[
                                          const SizedBox(height: 12),
                                          PrimaryPillButton(
                                            label: 'Complete payment',
                                            onPressed: () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) => BuyInsuranceFlow(
                                                    resumePolicyId:
                                                        parseStringOrNull(p['id']),
                                                    resumePremium: parseNum(
                                                          p['premiumPaid'],
                                                        ) ??
                                                        parseNum(
                                                          product?['premiumAmount'],
                                                        ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}
