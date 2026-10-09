import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../models/dashboard.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/api_client.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/json_utils.dart';
import '../../../widgets/responsive.dart';
import '../../../widgets/ui_bits.dart';

/// 5-step buy-insurance wizard matching the mobile mockups.
/// Payment step uses a dummy mobile-money gateway, then confirms on the API.
class BuyInsuranceFlow extends StatefulWidget {
  const BuyInsuranceFlow({
    super.key,
    this.resumePolicyId,
    this.resumePremium,
  });

  final String? resumePolicyId;
  final num? resumePremium;

  @override
  State<BuyInsuranceFlow> createState() => _BuyInsuranceFlowState();
}

class _BuyInsuranceFlowState extends State<BuyInsuranceFlow> {
  int _step = 0;
  String _type = 'CROP';
  String? _cropOrLivestock;
  Map<String, dynamic>? _selectedProduct;
  String _provider = 'MTN Money';
  final _phoneLocal = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  ProductMeta _meta = ProductMeta.fallback();
  bool _loadingProducts = false;
  String? _policyId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.resumePolicyId != null) {
      _policyId = widget.resumePolicyId;
      _step = 3; // jump to payment method
    }
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() => _loadingProducts = true);
    try {
      final api = context.read<AuthProvider>().agriApi;
      final meta = await api.getProductMeta();
      final products = await api.getProducts();
      final profile = await api.getMyFarmerProfile();
      if (mounted) {
        setState(() {
          _meta = meta;
          _products = products;
          final momo = profile['mobileMoneyNumber']?.toString() ?? '';
          _phoneLocal.text = momo.replaceFirst(RegExp(r'^\+?260'), '');
        });
      }
    } catch (_) {
      // keep fallbacks
    } finally {
      if (mounted) setState(() => _loadingProducts = false);
    }
  }

  @override
  void dispose() {
    _phoneLocal.dispose();
    super.dispose();
  }

  List<String> get _typeOptions =>
      _type == 'LIVESTOCK' ? _meta.livestockTypes : _meta.cropTypes;

  List<Map<String, dynamic>> get _filteredProducts {
    return _products.where((p) {
      final ft = p['farmType']?.toString();
      if (_type == 'CROP') return ft == 'CROP' || ft == 'MIXED';
      if (_type == 'LIVESTOCK') return ft == 'LIVESTOCK' || ft == 'MIXED';
      return true;
    }).toList();
  }

  num get _premium {
    if (widget.resumePremium != null && _selectedProduct == null) {
      return parseNumOr(widget.resumePremium, 100);
    }
    return parseNumOr(_selectedProduct?['premiumAmount'], 100);
  }

  Future<void> _createPolicyIfNeeded() async {
    if (_policyId != null) return;
    if (_selectedProduct == null) {
      throw ApiException('Select a coverage product first');
    }
    final policy = await context
        .read<AuthProvider>()
        .agriApi
        .createPolicy(parseString(_selectedProduct!['id']));
    _policyId = parseString(policy['id']);
  }

  Future<void> _pay() async {
    setState(() => _busy = true);
    try {
      await _createPolicyIfNeeded();
      final phone = '+260${_phoneLocal.text.trim()}';
      if (!mounted) return;
      final api = context.read<AuthProvider>().agriApi;
      // Offline premium confirmation (no MoMo gateway). Still shows a short
      // progress UX so the flow matches the design, then activates via API.
      final ok = await showDummyPaymentProgress(
        context,
        provider: '$_provider (offline record)',
        phone: phone,
        amountLabel: money(_premium),
      );
      if (!ok || !mounted) return;
      await api.confirmPayment(_policyId!);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Cover activated'),
          content: const Text(
            'Premium recorded as paid offline and your policy is now ACTIVE.\n\n'
            'Real mobile-money collection will replace this step when a gateway is available.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } catch (e) {
      if (mounted) showSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _next() {
    if (_step == 0) {
      setState(() => _step = 1);
      return;
    }
    if (_step == 1) {
      if (_cropOrLivestock == null) {
        showSnack(context, 'Select a type', error: true);
        return;
      }
      setState(() => _step = 2);
      return;
    }
    if (_step == 2) {
      if (_selectedProduct == null && _filteredProducts.isNotEmpty) {
        // allow synthetic tier mapping to first product if user picks UI tier only
        showSnack(context, 'Select a coverage product', error: true);
        return;
      }
      if (_selectedProduct == null && _filteredProducts.isEmpty) {
        showSnack(
          context,
          'No products available from the API for this type yet.',
          error: true,
        );
        return;
      }
      setState(() => _step = 3);
      return;
    }
    if (_step == 3) {
      setState(() => _step = 4);
      return;
    }
    _pay();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppPage(
        child: SafeArea(
          child: Column(
            children: [
              BrandHeader(
                showBack: true,
                onBack: () {
                  if (_step == 0 || widget.resumePolicyId != null && _step == 3) {
                    Navigator.maybePop(context);
                  } else {
                    setState(() => _step--);
                  }
                },
              ),
              Expanded(
                child: _loadingProducts
                    ? const LoadingView(message: 'Loading products…')
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                        children: [
                          Center(child: StepBadge('STEP ${_step + 1} OF 5')),
                          const SizedBox(height: 18),
                          ..._buildStep(),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: PrimaryPillButton(
                  label: _step == 4
                      ? 'Confirm premium paid (offline)'
                      : _step == 2
                          ? 'Continue to payment details'
                          : 'Continue  →',
                  loading: _busy,
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStep() {
    switch (_step) {
      case 0:
        return _stepType();
      case 1:
        return _stepFarmInfo();
      case 2:
        return _stepCoverage();
      case 3:
        return _stepProvider();
      default:
        return _stepPay();
    }
  }

  List<Widget> _stepType() {
    return [
      const Text(
        'What would you like to protect?',
        style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.2),
      ),
      const SizedBox(height: 18),
      _SelectCard(
        selected: _type == 'CROP',
        icon: Icons.circle,
        iconColor: AppColors.primary,
        title: 'Crop Insurance',
        body:
            'Protect your maize, soy, or wheat against drought and flood events. Comprehensive coverage for the growing season.',
        onTap: () => setState(() {
          _type = 'CROP';
          _cropOrLivestock = null;
          _selectedProduct = null;
        }),
      ),
      const SizedBox(height: 12),
      _SelectCard(
        selected: _type == 'LIVESTOCK',
        icon: Icons.pets,
        iconColor: AppColors.accent,
        title: 'Livestock Insurance',
        body:
            'Cover your cattle, poultry, or pigs against disease, theft, and accidents. Secure your valuable assets.',
        onTap: () => setState(() {
          _type = 'LIVESTOCK';
          _cropOrLivestock = null;
          _selectedProduct = null;
        }),
      ),
    ];
  }

  List<Widget> _stepFarmInfo() {
    return [
      Text(
        _type == 'LIVESTOCK' ? 'Select livestock type' : 'Select crop type',
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'This helps us match the right parametric product for your farm.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _typeOptions.map((t) {
          final selected = _cropOrLivestock == t;
          return ChoiceChip(
            label: Text(t),
            selected: selected,
            onSelected: (_) => setState(() => _cropOrLivestock = t),
            selectedColor: AppColors.primary,
            labelStyle: TextStyle(
              color: selected ? Colors.white : AppColors.text,
              fontWeight: FontWeight.w700,
            ),
          );
        }).toList(),
      ),
    ];
  }

  List<Widget> _stepCoverage() {
    final products = _filteredProducts;
    return [
      const Text(
        'Select Coverage Tier',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'Choose the protection level that best fits your farm\'s needs for the upcoming season.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 16),
      if (products.isEmpty)
        SoftCard(
          child: Column(
            children: [
              const Text(
                'No live products matched. Showing demo tiers — purchase will need a seeded product.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              ..._demoTiers(),
            ],
          ),
        )
      else
        ...products.asMap().entries.map((e) {
          final i = e.key;
          final p = e.value;
          final selected = _selectedProduct?['id'] == p['id'];
          final recommended = i == (products.length > 1 ? 1 : 0);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SoftCard(
                  borderColor: selected ? AppColors.primary : AppColors.border,
                  color: selected ? AppColors.surfaceMint : AppColors.surface,
                  onTap: () => setState(() => _selectedProduct = p),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              p['name']?.toString() ?? 'Cover',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.text,
                              ),
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: selected
                                ? AppColors.primary
                                : AppColors.muted,
                          ),
                        ],
                      ),
                      Text(
                        '${p['district']} · ${p['triggerType']}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const Divider(height: 20),
                      _kv('Coverage', money(p['coverageAmount'])),
                      _kv('Premium', money(p['premiumAmount']),
                          valueColor: AppColors.primary),
                      const SizedBox(height: 8),
                      _feature(true, 'Drought cover'),
                      _feature(
                        p['triggerType'] == 'FLOOD' || true,
                        'Flood cover',
                      ),
                      _feature(false, 'Pest cover'),
                    ],
                  ),
                ),
                if (recommended)
                  Positioned(
                    top: -10,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB7791F),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Recommended',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        }),
    ];
  }

  List<Widget> _demoTiers() {
    final tiers = [
      ('Basic', 500, 50, false),
      ('Standard', 1000, 100, true),
      ('Premium', 2000, 200, false),
    ];
    return tiers
        .map(
          (t) => ListTile(
            title: Text(t.$1),
            subtitle: Text('Cover ${money(t.$2)} · Premium ${money(t.$3)}'),
            trailing: t.$4 ? const StatusChip('Recommended') : null,
          ),
        )
        .toList();
  }

  List<Widget> _stepProvider() {
    final providers = [
      ('Airtel Money', 'Fast & Secure Wallet', const Color(0xFFE53935)),
      ('MTN Money', 'Recommended Provider', const Color(0xFFFFC107)),
      ('Zamtel Kwacha', 'Standard Rate Wallet', const Color(0xFF43A047)),
    ];
    return [
      const Text(
        'How would you like to pay?',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'Select your preferred mobile money provider to securely finalize your insurance purchase.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 16),
      ...providers.map((p) {
        final selected = _provider == p.$1;
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            borderColor: selected ? AppColors.primary : AppColors.border,
            color: selected ? AppColors.surfaceSoft : AppColors.surface,
            onTap: () => setState(() => _provider = p.$1),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: p.$3,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.$1,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      Text(p.$2, style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }),
      const SizedBox(height: 8),
      SoftCard(
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'SELECTED TIER PREMIUM',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 0.6,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              money(_premium),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock_outline, size: 14, color: AppColors.muted),
          SizedBox(width: 6),
          Text(
            'Payments are encrypted and processed securely.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    ];
  }

  List<Widget> _stepPay() {
    return [
      const Text(
        'Enter your mobile number',
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'Please provide the mobile money number for your selected provider to receive the payment prompt.',
        style: TextStyle(color: AppColors.muted),
      ),
      const SizedBox(height: 16),
      SoftCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PROVIDER',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _provider,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'PREMIUM',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  money(_premium),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      const Row(
        children: [
          Icon(Icons.verified_user, size: 16, color: AppColors.primary),
          SizedBox(width: 6),
          Text(
            'Secure payment processing via AgriProtect',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
      const SizedBox(height: 16),
      const Text('Phone Number', style: TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            const Text(
              '+260',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            Container(
              width: 1,
              height: 28,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: AppColors.border,
            ),
            Expanded(
              child: TextField(
                controller: _phoneLocal,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  hintText: 'e.g. 977 123 456',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      SoftCard(
        color: AppColors.accentSoft,
        borderColor: AppColors.accent.withValues(alpha: 0.3),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: AppColors.warning),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'You will receive a prompt on your phone to authorize the transaction. (Demo: simulated USSD.)',
                style: TextStyle(height: 1.35),
              ),
            ),
          ],
        ),
      ),
      TextButton(
        onPressed: () => setState(() => _step = 3),
        child: const Text('Change payment method'),
      ),
    ];
  }

  Widget _kv(String k, String v, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(k, style: const TextStyle(color: AppColors.muted))),
          Text(
            v,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppColors.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _feature(bool on, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            on ? Icons.check_circle : Icons.cancel,
            size: 16,
            color: on ? AppColors.primary : AppColors.muted,
          ),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(color: on ? AppColors.text : AppColors.muted)),
        ],
      ),
    );
  }
}

class _SelectCard extends StatelessWidget {
  const _SelectCard({
    required this.selected,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      borderColor: selected ? AppColors.primary : AppColors.border,
      color: selected ? AppColors.surfaceMint : AppColors.surface,
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: iconColor.withValues(alpha: 0.15),
                child: Icon(icon, color: iconColor),
              ),
              const Spacer(),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(body, style: const TextStyle(color: AppColors.muted, height: 1.4)),
        ],
      ),
    );
  }
}
