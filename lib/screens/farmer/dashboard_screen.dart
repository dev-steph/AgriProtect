import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/dashboard.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';
import 'buy_insurance/buy_insurance_flow.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onOpenPayments});

  final VoidCallback? onOpenPayments;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  FarmerDashboard? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // Defer so Provider/context is ready after auth navigation swap.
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
      final api = context.read<AuthProvider>().agriApi;
      final data = await api.getFarmerDashboard().timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception(
          'Dashboard timed out. Is the backend running on ${'localhost:3000'}?',
        ),
      );
      if (mounted) setState(() => _data = data);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load dashboard.\n$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _firstName(String full) {
    final parts = full.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? full : parts.first;
  }

  @override
  Widget build(BuildContext context) {
    final first = _data != null ? _firstName(_data!.farmer.fullName) : 'Farmer';
    final policy = _data?.activePolicy;
    final weather = _data?.weather;

    return SafeArea(
      child: _loading
          ? const LoadingView()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      SoftCard(
                        color: AppColors.surfaceMint,
                        borderColor: Colors.transparent,
                        padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'AgriProtect',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'WELCOME BACK',
                                    style: TextStyle(
                                      fontSize: 11,
                                      letterSpacing: 0.8,
                                      color: AppColors.muted,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Hello, $first',
                                    style: const TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CircleAvatar(
                              backgroundColor: Colors.white,
                              child: IconButton(
                                icon: const Icon(Icons.notifications_none),
                                color: AppColors.primary,
                                onPressed: () => showDummyFlow(
                                  context,
                                  title: 'Notifications',
                                  body:
                                      'Push notifications will appear here once the notification service is connected.',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Text(
                            'Farm Overview',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 10),
                          TextButton.icon(
                            onPressed: () => showDummyFlow(
                              context,
                              title: 'Reports',
                              body:
                                  'Season reports and PDF export are a demo stub for now.',
                            ),
                            icon: const Icon(Icons.insert_chart_outlined, size: 16),
                            label: const Text('Reports'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: widget.onOpenPayments,
                            child: const Text('View Details ›'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.05,
                        children: [
                          _OverviewTile(
                            icon: Icons.shield_outlined,
                            iconBg: AppColors.surfaceMint,
                            iconColor: AppColors.primary,
                            label: 'Active Policy',
                            value: policy?.productName ?? 'None yet',
                          ),
                          _OverviewTile(
                            icon: Icons.payments_outlined,
                            iconBg: const Color(0xFFFFF0D9),
                            iconColor: AppColors.accent,
                            label: 'Coverage',
                            value: policy != null
                                ? money(policy.coverageAmount)
                                : '—',
                          ),
                          _OverviewTile(
                            icon: Icons.account_balance_wallet_outlined,
                            iconBg: AppColors.surfaceMint,
                            iconColor: AppColors.primary,
                            label: 'Premium Paid',
                            value: policy != null
                                ? money(policy.premiumPaid)
                                : '—',
                            footer: policy != null
                                ? Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceMint,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      '✓ Up to date',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          _OverviewTile(
                            icon: Icons.wb_sunny_outlined,
                            iconBg: AppColors.accentSoft,
                            iconColor: AppColors.warning,
                            label: 'Weather Status',
                            value: weather == null
                                ? 'No data'
                                : '${weather.tempCelsius ?? '—'}°C',
                            sub: weather?.district ?? _data?.farmer.district,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Action Items & Alerts',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 160,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            if (_data!.alerts.isEmpty)
                              _ActionCard(
                                color: AppColors.accent,
                                title: 'No active alerts',
                                body:
                                    'Weather looks stable in ${_data!.farmer.district}. Check forecast anytime.',
                                cta: 'View Forecast →',
                                onTap: () => showDummyFlow(
                                  context,
                                  title: 'Forecast',
                                  body:
                                      'Detailed multi-day forecast will use the live weather provider later.',
                                ),
                              )
                            else
                              ..._data!.alerts.map(
                                (a) => _ActionCard(
                                  color: a.severity == 'CRITICAL' || a.severity == 'HIGH'
                                      ? AppColors.danger
                                      : AppColors.accent,
                                  title: a.title,
                                  body: a.description,
                                  cta: 'View Forecast →',
                                  onTap: () => showDummyFlow(
                                    context,
                                    title: a.title,
                                    body: a.description,
                                  ),
                                ),
                              ),
                            _ActionCard(
                              color: AppColors.primary,
                              title: 'Buy / Renew Cover',
                              body:
                                  'Protect your harvest for the upcoming season with parametric cover.',
                              cta: 'Get Cover →',
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const BuyInsuranceFlow(),
                                  ),
                                );
                              },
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

class _OverviewTile extends StatelessWidget {
  const _OverviewTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    this.sub,
    this.footer,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String? sub;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: iconBg,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          if (sub != null)
            Text(
              sub!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          if (footer != null) footer!,
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.color,
    required this.title,
    required this.body,
    required this.cta,
    required this.onTap,
  });

  final Color color;
  final String title;
  final String body;
  final String cta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Flexible(
            child: Text(
              body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              foregroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
            child: Text(cta),
          ),
        ],
      ),
    );
  }
}
