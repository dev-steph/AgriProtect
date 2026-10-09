import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  Map<String, dynamic>? _summary;
  Map<String, dynamic>? _risk;
  List<Map<String, dynamic>> _farmers = [];
  bool _loading = true;
  String? _error;
  String _tab = 'Farmers';
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final api = auth.agriApi;
    try {
      Map<String, dynamic>? summary;
      Map<String, dynamic>? risk;
      if (auth.user?.isSuperAdmin == true) {
        try {
          summary = await api.getAdminSummary();
        } catch (_) {}
      }
      if (auth.user?.isInsurerAdmin == true ||
          auth.user?.isPiaAuditor == true ||
          auth.user?.isSuperAdmin == true) {
        try {
          risk = await api.getRiskExposure();
        } catch (_) {}
      }
      Map<String, dynamic>? farmersRes;
      try {
        farmersRes = await api.searchFarmers(
          search: _search.text.trim().isEmpty ? null : _search.text.trim(),
          limit: 10,
        );
      } catch (_) {}
      if (mounted) {
        setState(() {
          _summary = summary;
          _risk = risk;
          _farmers = (farmersRes?['data'] as List<dynamic>? ?? [])
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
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
    final user = context.watch<AuthProvider>().user;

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
                      Text(
                        user?.role ?? 'Admin',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 145,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _MetricTile(
                              icon: Icons.people_outline,
                              label: 'Total Users',
                              value: '${_summary?['totalUsers'] ?? _farmers.length}',
                              growth:
                                  '${_summary?['newUsersGrowthVsLastMonth'] ?? 0}% vs last month',
                            ),
                            _MetricTile(
                              icon: Icons.payments_outlined,
                              label: 'Monthly Revenue',
                              value: money(
                                _summary?['monthlyRevenue'],
                                compact: true,
                              ),
                              growth:
                                  '${_summary?['monthlyRevenueGrowth'] ?? 0}% vs last month',
                              accent: true,
                            ),
                            _MetricTile(
                              icon: Icons.shield_outlined,
                              label: 'Active Policies',
                              value:
                                  '${_summary?['activePolicies'] ?? _risk?['activePoliciesCount'] ?? 0}',
                              growth: 'Live from API',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'User Management',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final t in ['Farmers', 'Agents', 'Cooperatives'])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(t),
                                  selected: _tab == t,
                                  onSelected: (_) {
                                    setState(() => _tab = t);
                                    if (t != 'Farmers') {
                                      showDummyFlow(
                                        context,
                                        title: t,
                                        body:
                                            '$t management is a UI stub until those directories exist on the API.',
                                      );
                                    }
                                  },
                                  selectedColor: AppColors.primary,
                                  labelStyle: TextStyle(
                                    color: _tab == t ? Colors.white : AppColors.text,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _search,
                        decoration: InputDecoration(
                          hintText: 'Search users by name, ID or phone...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.arrow_forward),
                            onPressed: _load,
                          ),
                        ),
                        onSubmitted: (_) => _load(),
                      ),
                      const SizedBox(height: 12),
                      if (_farmers.isEmpty)
                        const SoftCard(
                          child: Text(
                            'No farmers found for this search.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      else
                        ..._farmers.map((f) {
                          final u = f['user'] as Map<String, dynamic>?;
                          final name = f['fullName']?.toString() ?? '—';
                          final initials = name
                              .split(' ')
                              .take(2)
                              .map((e) => e.isNotEmpty ? e[0] : '')
                              .join()
                              .toUpperCase();
                          final active = u?['isActive'] == true;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SoftCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: AppColors.surfaceMint,
                                        child: Text(
                                          initials,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              u?['phoneNumber']?.toString() ?? '',
                                              style: const TextStyle(
                                                color: AppColors.muted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      StatusChip(active ? 'Active' : 'Inactive'),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceSoft,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          f['district']?.toString() ?? 'Farmer',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      const Spacer(),
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            color: AppColors.primary),
                                        onPressed: () => showDummyFlow(
                                          context,
                                          title: 'Edit user',
                                          body:
                                              'Inline admin edit is a demo stub. Use farmer profile endpoints later.',
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          active ? Icons.block : Icons.check_circle_outline,
                                          color: active
                                              ? AppColors.danger
                                              : AppColors.primary,
                                        ),
                                        onPressed: () => showDummyFlow(
                                          context,
                                          title: active ? 'Deactivate' : 'Activate',
                                          body:
                                              'User activation toggle will call an admin endpoint when added.',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: () => showDummyFlow(
                          context,
                          title: 'Load more',
                          body: 'Pagination continues on the Users tab.',
                        ),
                        child: const Text('Load More Users'),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.growth,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String growth;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 180,
      margin: const EdgeInsets.only(right: 10),
      child: SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accent ? AppColors.accent : AppColors.primary),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            Text(
              '↗ $growth',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
