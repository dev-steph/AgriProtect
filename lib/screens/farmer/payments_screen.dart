import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';
import 'buy_insurance/buy_insurance_flow.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  List<Map<String, dynamic>> _payouts = [];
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
      final api = context.read<AuthProvider>().agriApi;
      final payouts = await api.getMyPayouts();
      final policies = await api.getMyPolicies();
      if (mounted) {
        setState(() {
          _payouts = payouts;
          _policies = policies;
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

  @override
  Widget build(BuildContext context) {
    final pendingPremium = _policies
        .where((p) => parseString(p['status']) == 'PENDING_PAYMENT')
        .toList();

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
                        'Payments',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Premiums, mobile money, and claim payouts.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      PrimaryPillButton(
                        label: 'Buy new insurance',
                        icon: Icons.add,
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const BuyInsuranceFlow(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      const SectionLabel('Pending premiums'),
                      const SizedBox(height: 8),
                      if (pendingPremium.isEmpty)
                        const SoftCard(
                          child: Text(
                            'No pending premium payments.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      else
                        ...pendingPremium.map((p) {
                          final product = p['product'] as Map<String, dynamic>?;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SoftCard(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(product?['name']?.toString() ?? 'Policy'),
                                subtitle: Text(p['policyNumber']?.toString() ?? ''),
                                trailing: FilledButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => BuyInsuranceFlow(
                                          resumePolicyId:
                                              parseStringOrNull(p['id']),
                                          resumePremium: parseNum(
                                            product?['premiumAmount'],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                  child: const Text('Pay'),
                                ),
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 18),
                      const SectionLabel('Payout history'),
                      const SizedBox(height: 8),
                      if (_payouts.isEmpty)
                        const SoftCard(
                          child: Text(
                            'No claim payouts yet. When weather triggers fire, payouts appear here.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      else
                        ..._payouts.map(
                          (p) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SoftCard(
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.surfaceMint,
                                  child: const Icon(
                                    Icons.south_west,
                                    color: AppColors.primary,
                                  ),
                                ),
                                title: Text(money(p['amount'])),
                                subtitle: Text(
                                  formatDate(parseStringOrNull(p['createdAt'])),
                                ),
                                trailing: StatusChip(parseString(p['status'])),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      SoftCard(
                        color: AppColors.surfaceMint,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mobile Money Gateway',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Airtel / MTN / Zamtel integration is stubbed. Payments simulate a USSD prompt and then activate the policy on the backend.',
                              style: TextStyle(color: AppColors.muted, fontSize: 13),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton(
                              onPressed: () => showDummyFlow(
                                context,
                                title: 'Gateway status',
                                body:
                                    'Provider: Demo Aggregator Hub\nStatus: Connected (sandbox)\nNo real funds are transferred.',
                              ),
                              child: const Text('View gateway status'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
