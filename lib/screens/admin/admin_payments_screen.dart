import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class AdminPaymentsScreen extends StatefulWidget {
  const AdminPaymentsScreen({super.key});

  @override
  State<AdminPaymentsScreen> createState() => _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends State<AdminPaymentsScreen> {
  List<Map<String, dynamic>> _pending = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context.read<AuthProvider>().agriApi.getPendingPayouts();
      if (mounted) setState(() => _pending = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markPaid(String id) async {
    try {
      await context.read<AuthProvider>().agriApi.markPayoutPaid(
            id,
            providerRef: 'OFFLINE-${DateTime.now().millisecondsSinceEpoch}',
          );
      if (mounted) {
        showSnack(context, 'Payout recorded as paid (offline)');
        _load();
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  Future<void> _markProcessing(String id) async {
    try {
      await context.read<AuthProvider>().agriApi.markPayoutProcessing(id);
      if (mounted) {
        showSnack(context, 'Marked processing');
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
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      const BrandHeader(),
                      const Text(
                        'Payouts',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Manual / offline disbursement queue. No payment gateway — '
                        'record status after you pay the farmer outside the app.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 16),
                      SoftCard(
                        color: AppColors.surfaceMint,
                        child: const Text(
                          'Statuses: PENDING → PROCESSING → PAID (or FAILED). '
                          'These updates hit the API and audit log only.',
                          style: TextStyle(height: 1.4),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const SectionLabel('Pending queue'),
                      const SizedBox(height: 8),
                      if (_pending.isEmpty)
                        const SoftCard(
                          child: Text(
                            'No pending payouts.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      else
                        ..._pending.map((p) {
                          final farmer = parseMap(
                            parseMap(p['policy'])?['farmer'],
                          );
                          final name = parseString(
                            farmer?['fullName'],
                            'Farmer',
                          );
                          final id = parseString(p['id']);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SoftCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      StatusChip(parseString(p['status'], 'PENDING')),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    money(p['amount']),
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  Text(
                                    formatDate(parseStringOrNull(p['createdAt'])),
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => _markProcessing(id),
                                          child: const Text('Processing'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: FilledButton(
                                          onPressed: () => _markPaid(id),
                                          child: const Text('Mark paid'),
                                        ),
                                      ),
                                    ],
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
