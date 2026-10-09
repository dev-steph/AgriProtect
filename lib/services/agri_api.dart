import '../models/dashboard.dart';
import '../utils/json_utils.dart';
import 'api_client.dart';

/// Domain API helpers on top of [ApiClient].
class AgriApi {
  AgriApi(this._api);

  final ApiClient _api;

  // --- Farmer ---

  Future<FarmerDashboard> getFarmerDashboard() async {
    final data = parseMapOr(await _api.get('/farmers/me/dashboard'));
    return FarmerDashboard.fromJson(data);
  }

  Future<Map<String, dynamic>> getMyFarmerProfile() async {
    return parseMapOr(await _api.get('/farmers/me'));
  }

  Future<Map<String, dynamic>> updateMyFarmerProfile(
    Map<String, dynamic> body,
  ) async {
    return parseMapOr(await _api.patch('/farmers/me', body: body));
  }

  Future<Map<String, dynamic>> searchFarmers({
    String? search,
    String? district,
    int page = 1,
    int limit = 20,
  }) async {
    final query = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };
    if (search != null && search.isNotEmpty) query['search'] = search;
    if (district != null && district.isNotEmpty) query['district'] = district;

    return parseMapOr(await _api.get('/farmers', query: query));
  }

  // --- Products ---

  Future<ProductMeta> getProductMeta() async {
    try {
      final data = parseMapOr(await _api.get('/products/meta'));
      return ProductMeta.fromJson(data);
    } catch (_) {
      return ProductMeta.fallback();
    }
  }

  Future<List<Map<String, dynamic>>> getProducts({String? district}) async {
    final query = <String, String>{};
    if (district != null && district.isNotEmpty) query['district'] = district;
    final data = await _api.get('/products', query: query.isEmpty ? null : query);
    return parseMapList(data);
  }

  // --- Policies ---

  Future<List<Map<String, dynamic>>> getMyPolicies() async {
    final data = await _api.get('/policies/me');
    return parseMapList(data);
  }

  Future<Map<String, dynamic>> createPolicy(String productId) async {
    return parseMapOr(await _api.post('/policies', body: {'productId': productId}));
  }

  Future<Map<String, dynamic>> confirmPayment(String policyId) async {
    return parseMapOr(
      await _api.patch('/policies/$policyId/confirm-payment'),
    );
  }

  // --- Weather & alerts ---

  Future<List<WeatherAlertItem>> getWeatherAlerts(String district) async {
    final data = await _api.get('/weather-alerts/$district');
    return parseList(data)
        .map((e) => WeatherAlertItem.fromJson(parseMapOr(e)))
        .toList();
  }

  Future<Map<String, dynamic>?> getLatestWeather(String district) async {
    final data = await _api.get(
      '/weather/$district/latest',
      query: {'refresh': 'true'},
    );
    return parseMap(data);
  }

  /// Live multi-day Open-Meteo series for rainfall charts.
  Future<Map<String, dynamic>> getLiveWeatherHistory(
    String district, {
    int days = 180,
  }) async {
    return parseMapOr(
      await _api.get(
        '/weather/$district/live-history',
        query: {'days': '$days'},
      ),
    );
  }

  // --- Payouts ---

  Future<List<Map<String, dynamic>>> getMyPayouts() async {
    final data = await _api.get('/payouts/me');
    return parseMapList(data);
  }

  // --- Reports (admin) ---

  Future<Map<String, dynamic>> getRiskExposure() async {
    return parseMapOr(await _api.get('/reports/risk-exposure'));
  }

  Future<Map<String, dynamic>> getAdminSummary() async {
    return parseMapOr(await _api.get('/reports/admin-summary'));
  }

  // --- Settings (super admin) ---

  Future<List<Map<String, dynamic>>> getSettings() async {
    final data = await _api.get('/settings');
    return parseMapList(data);
  }

  Future<Map<String, dynamic>> upsertSetting(
    String key, {
    required String value,
    String? provider,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{'value': value};
    if (provider != null) body['provider'] = provider;
    if (isActive != null) body['isActive'] = isActive;
    return parseMapOr(await _api.put('/settings/$key', body: body));
  }

  Future<Map<String, dynamic>> testSettingConnection(String key) async {
    return parseMapOr(await _api.post('/settings/$key/test-connection'));
  }

  // --- Geo / map ---

  Future<List<Map<String, dynamic>>> getDistrictGeo() async {
    return parseMapList(await _api.get('/weather/geo/districts'));
  }

  Future<Map<String, dynamic>> getDistrictPoint(String district) async {
    return parseMapOr(await _api.get('/weather/$district/geo'));
  }

  // --- Admin payouts (offline status only) ---

  Future<List<Map<String, dynamic>>> getPendingPayouts() async {
    return parseMapList(await _api.get('/payouts/pending'));
  }

  Future<Map<String, dynamic>> markPayoutProcessing(String id) async {
    return parseMapOr(await _api.patch('/payouts/$id/processing'));
  }

  Future<Map<String, dynamic>> markPayoutPaid(
    String id, {
    String? providerRef,
  }) async {
    return parseMapOr(
      await _api.patch(
        '/payouts/$id/paid',
        body: {
          if (providerRef != null && providerRef.isNotEmpty)
            'providerRef': providerRef,
        },
      ),
    );
  }

  Future<Map<String, dynamic>> markPayoutFailed(
    String id, {
    required String reason,
  }) async {
    return parseMapOr(
      await _api.patch('/payouts/$id/failed', body: {'reason': reason}),
    );
  }

  // --- Triggers ---

  Future<Map<String, dynamic>> runTriggersForDistrict(String district) async {
    return parseMapOr(await _api.post('/triggers/$district/run'));
  }

  Future<List<Map<String, dynamic>>> getActiveTriggers(String district) async {
    return parseMapList(await _api.get('/triggers/district/$district/active'));
  }

  // --- Policies (admin) ---

  Future<List<Map<String, dynamic>>> getPoliciesByDistrict(
    String district,
  ) async {
    return parseMapList(await _api.get('/policies/district/$district'));
  }

  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> body) async {
    return parseMapOr(await _api.post('/products', body: body));
  }
}
