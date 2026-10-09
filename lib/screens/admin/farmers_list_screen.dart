import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class FarmersListScreen extends StatefulWidget {
  const FarmersListScreen({super.key});

  @override
  State<FarmersListScreen> createState() => _FarmersListScreenState();
}

class _FarmersListScreenState extends State<FarmersListScreen> {
  final _search = TextEditingController();
  List<Map<String, dynamic>> _farmers = [];
  bool _loading = true;
  String? _error;
  int _page = 1;
  int _totalPages = 1;
  String _tab = 'Farmers';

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

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
      _page = page;
    });
    try {
      final res = await context.read<AuthProvider>().agriApi.searchFarmers(
            search: _search.text.trim().isEmpty ? null : _search.text.trim(),
            page: page,
            limit: 20,
          );
      final data = (res['data'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final meta = res['meta'] as Map<String, dynamic>?;
      if (mounted) {
        setState(() {
          _farmers = data;
          _totalPages = parseIntOr(meta?['totalPages'], 1);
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
    return SafeArea(
      child: Column(
        children: [
          const BrandHeader(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    decoration: const InputDecoration(
                      hintText: 'Search farmers by name, ID, or phone...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) => _load(page: 1),
                  ),
                ),
                const SizedBox(width: 8),
                SoftCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => showDummyFlow(
                    context,
                    title: 'Filters',
                    body: 'Advanced filters (status, hectares, lead farmer) are a UI stub.',
                  ),
                  child: const Icon(Icons.tune, color: AppColors.primary),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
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
                            body: '$t list is not on the API yet — demo only.',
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
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const LoadingView()
                : _error != null
                    ? ErrorView(message: _error!, onRetry: () => _load())
                    : RefreshIndicator(
                        onRefresh: () => _load(page: _page),
                        child: _farmers.isEmpty
                            ? ListView(
                                children: const [
                                  SizedBox(height: 80),
                                  Center(
                                    child: Text(
                                      'No farmers found',
                                      style: TextStyle(color: AppColors.muted),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _farmers.length + 1,
                                separatorBuilder: (_, _) => const SizedBox(height: 10),
                                itemBuilder: (context, i) {
                                  if (i == _farmers.length) {
                                    return Column(
                                      children: [
                                        OutlinedButton(
                                          onPressed: _page < _totalPages
                                              ? () => _load(page: _page + 1)
                                              : null,
                                          child: Text(
                                            _page < _totalPages
                                                ? 'Load More'
                                                : 'Page $_page / $_totalPages',
                                          ),
                                        ),
                                      ],
                                    );
                                  }
                                  final f = _farmers[i];
                                  final user = f['user'] as Map<String, dynamic>?;
                                  final name = f['fullName']?.toString() ?? '—';
                                  final initials = name
                                      .split(' ')
                                      .take(2)
                                      .map((e) => e.isNotEmpty ? e[0] : '')
                                      .join()
                                      .toUpperCase();
                                  final active = user?['isActive'] == true;
                                  final ha = f['farmSizeHectares'];
                                  return SoftCard(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              backgroundColor: AppColors.accentSoft,
                                              child: Text(
                                                initials,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.warning,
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
                                                    user?['phoneNumber']?.toString() ??
                                                        '',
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
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                'Location\n${f['district'] ?? '—'}',
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                            ),
                                            Expanded(
                                              child: Text(
                                                'Hectares\n${ha ?? '—'} ha',
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                color: AppColors.primary,
                                              ),
                                              onPressed: () => showDummyFlow(
                                                context,
                                                title: 'Edit farmer',
                                                body: 'Admin edit is stubbed for now.',
                                              ),
                                            ),
                                            IconButton(
                                              icon: Icon(
                                                active
                                                    ? Icons.block
                                                    : Icons.check_circle_outline,
                                                color: active
                                                    ? AppColors.danger
                                                    : AppColors.primary,
                                              ),
                                              onPressed: () => showDummyFlow(
                                                context,
                                                title: 'Toggle status',
                                                body:
                                                    'Activate/deactivate endpoint not implemented yet.',
                                              ),
                                            ),
                                          ],
                                        ),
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
