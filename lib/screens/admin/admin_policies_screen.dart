import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class AdminPoliciesScreen extends StatefulWidget {
  const AdminPoliciesScreen({super.key});

  @override
  State<AdminPoliciesScreen> createState() => _AdminPoliciesScreenState();
}

class _AdminPoliciesScreenState extends State<AdminPoliciesScreen> {
  final _district = TextEditingController(text: 'Copperbelt');
  List<Map<String, dynamic>> _policies = [];
  List<Map<String, dynamic>> _products = [];
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadProducts();
        _loadPolicies();
      }
    });
  }

  @override
  void dispose() {
    _district.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      final list = await context.read<AuthProvider>().agriApi.getProducts();
      if (mounted) setState(() => _products = list);
    } catch (_) {}
  }

  Future<void> _loadPolicies() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await context
          .read<AuthProvider>()
          .agriApi
          .getPoliciesByDistrict(_district.text.trim());
      if (mounted) setState(() => _policies = list);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createProduct() async {
    final name = TextEditingController(text: 'Crop Cover - ${_district.text}');
    final coverage = TextEditingController(text: '500');
    final premium = TextEditingController(text: '50');
    final rainMin = TextEditingController(text: '60');
    final rainMax = TextEditingController(text: '250');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Create product'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
              TextField(
                controller: coverage,
                decoration: const InputDecoration(labelText: 'Coverage amount'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: premium,
                decoration: const InputDecoration(labelText: 'Premium'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: rainMin,
                decoration: const InputDecoration(labelText: 'Drought min rain (mm)'),
                keyboardType: TextInputType.number,
              ),
              TextField(
                controller: rainMax,
                decoration: const InputDecoration(labelText: 'Flood max rain (mm)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await context.read<AuthProvider>().agriApi.createProduct({
        'name': name.text.trim(),
        'farmType': 'CROP',
        'triggerType': 'DROUGHT',
        'district': _district.text.trim(),
        'rainfallMinMm': parseNumOr(rainMin.text, 60),
        'rainfallMaxMm': parseNumOr(rainMax.text, 250),
        'coverageAmount': parseNumOr(coverage.text, 500),
        'premiumAmount': parseNumOr(premium.text, 50),
        'seasonStartMonth': 11,
        'seasonEndMonth': 4,
      });
      if (mounted) {
        showSnack(context, 'Product created');
        _loadProducts();
      }
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          const BrandHeader(),
          const Text(
            'Policies & products',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionLabel('District filter'),
                const SizedBox(height: 8),
                TextField(
                  controller: _district,
                  decoration: InputDecoration(
                    labelText: 'District',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: _loadPolicies,
                    ),
                  ),
                  onSubmitted: (_) => _loadPolicies(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PrimaryPillButton(
            label: 'Create insurance product',
            icon: Icons.add,
            onPressed: _createProduct,
          ),
          const SizedBox(height: 16),
          Text(
            'Products (${_products.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 8),
          if (_products.isEmpty)
            const SoftCard(
              child: Text('No products yet', style: TextStyle(color: AppColors.muted)),
            )
          else
            ..._products.take(8).map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SoftCard(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          parseString(p['name']),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${parseString(p['district'])} · Cover ${money(p['coverageAmount'])} · Premium ${money(p['premiumAmount'])}',
                        ),
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 16),
          Text(
            'Active policies · ${_district.text}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            )
          else if (_error != null)
            SoftCard(
              child: Text(_error!, style: const TextStyle(color: AppColors.danger)),
            )
          else if (_policies.isEmpty)
            const SoftCard(
              child: Text(
                'No active policies in this district',
                style: TextStyle(color: AppColors.muted),
              ),
            )
          else
            ..._policies.map((p) {
              final farmer = parseMap(p['farmer']);
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SoftCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(parseString(p['policyNumber'])),
                    subtitle: Text(
                      '${parseString(farmer?['fullName'], 'Farmer')} · ${money(p['coverageAmount'])}',
                    ),
                    trailing: StatusChip(parseString(p['status'])),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
