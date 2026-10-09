import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/ui_bits.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;
  String? _error;
  String? _districtFilter;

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
      final list = await api.getProducts(district: _districtFilter);
      if (mounted) setState(() => _products = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _buy(Map<String, dynamic> product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(product['name']?.toString() ?? 'Buy cover'),
        content: Text(
          'Premium: ${money(product['premiumAmount'])}\n'
          'Coverage: ${money(product['coverageAmount'])}\n\n'
          'Create a policy (pending payment)?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Continue')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      final api = context.read<AuthProvider>().agriApi;
      final policy = await api.createPolicy(parseString(product['id']));
      if (!mounted) return;

      final pay = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm payment'),
          content: Text(
            'Policy ${policy['policyNumber']} created.\n\n'
            'Mobile money is not integrated yet — use the payment stub to activate.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Later')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simulate payment'),
            ),
          ],
        ),
      );

      if (pay == true) {
        await api.confirmPayment(parseString(policy['id']));
        if (mounted) {
          showSnack(context, 'Policy activated!');
        }
      } else if (mounted) {
        showSnack(context, 'Policy saved as pending payment');
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Insurance cover')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Filter by district (optional)',
                prefixIcon: Icon(Icons.filter_list),
                hintText: 'e.g. Copperbelt',
              ),
              onSubmitted: (v) {
                _districtFilter = v.trim().isEmpty ? null : v.trim();
                _load();
              },
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: _load)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _products.isEmpty
                            ? ListView(
                                children: const [
                                  SizedBox(height: 80),
                                  Center(
                                    child: Text(
                                      'No products available',
                                      style: TextStyle(color: AppColors.muted),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _products.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (context, i) {
                                  final p = _products[i];
                                  return Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p['name']?.toString() ?? 'Product',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${p['district']} · ${p['farmType']} · ${p['triggerType']}',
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
                                              Expanded(
                                                child: Text(
                                                  'Premium ${money(p['premiumAmount'])}',
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Drought < ${p['rainfallMinMm']} mm · Flood > ${p['rainfallMaxMm']} mm',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: FilledButton(
                                              onPressed: () => _buy(p),
                                              child: const Text('Get cover'),
                                            ),
                                          ),
                                        ],
                                      ),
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
