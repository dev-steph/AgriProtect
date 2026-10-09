import '../utils/json_utils.dart';

class FarmerDashboard {
  final FarmerSummary farmer;
  final ActivePolicySummary? activePolicy;
  final WeatherSummary? weather;
  final List<WeatherAlertItem> alerts;
  final List<Map<String, dynamic>> recentPayouts;

  FarmerDashboard({
    required this.farmer,
    this.activePolicy,
    this.weather,
    required this.alerts,
    required this.recentPayouts,
  });

  factory FarmerDashboard.fromJson(Map<String, dynamic> json) {
    final policyMap = parseMap(json['activePolicy']);
    final weatherMap = parseMap(json['weather']);
    return FarmerDashboard(
      farmer: FarmerSummary.fromJson(parseMapOr(json['farmer'])),
      activePolicy:
          policyMap == null ? null : ActivePolicySummary.fromJson(policyMap),
      weather: weatherMap == null ? null : WeatherSummary.fromJson(weatherMap),
      alerts: parseList(json['alerts'])
          .map((e) => WeatherAlertItem.fromJson(parseMapOr(e)))
          .toList(),
      recentPayouts: parseMapList(json['recentPayouts']),
    );
  }
}

class FarmerSummary {
  final String id;
  final String fullName;
  final String district;

  FarmerSummary({
    required this.id,
    required this.fullName,
    required this.district,
  });

  factory FarmerSummary.fromJson(Map<String, dynamic> json) {
    return FarmerSummary(
      id: parseString(json['id']),
      fullName: parseString(json['fullName'], 'Farmer'),
      district: parseString(json['district']),
    );
  }
}

class ActivePolicySummary {
  final String id;
  final String policyNumber;
  final String productName;
  final num coverageAmount;
  final num premiumPaid;
  final String status;
  final String? startDate;
  final String? endDate;

  ActivePolicySummary({
    required this.id,
    required this.policyNumber,
    required this.productName,
    required this.coverageAmount,
    required this.premiumPaid,
    required this.status,
    this.startDate,
    this.endDate,
  });

  factory ActivePolicySummary.fromJson(Map<String, dynamic> json) {
    return ActivePolicySummary(
      id: parseString(json['id']),
      policyNumber: parseString(json['policyNumber']),
      productName: parseString(json['productName'], 'Policy'),
      coverageAmount: parseNumOr(json['coverageAmount']),
      premiumPaid: parseNumOr(json['premiumPaid']),
      status: parseString(json['status']),
      startDate: parseStringOrNull(json['startDate']),
      endDate: parseStringOrNull(json['endDate']),
    );
  }
}

class WeatherSummary {
  final String district;
  final num? rainfallMm;
  final num? tempCelsius;
  final num? soilMoisturePct;
  final String? recordedAt;

  WeatherSummary({
    required this.district,
    this.rainfallMm,
    this.tempCelsius,
    this.soilMoisturePct,
    this.recordedAt,
  });

  factory WeatherSummary.fromJson(Map<String, dynamic> json) {
    return WeatherSummary(
      district: parseString(json['district']),
      rainfallMm: parseNum(json['rainfallMm']),
      tempCelsius: parseNum(json['tempCelsius']),
      soilMoisturePct: parseNum(json['soilMoisturePct']),
      recordedAt: parseStringOrNull(json['recordedAt']),
    );
  }
}

class WeatherAlertItem {
  final String id;
  final String district;
  final String alertType;
  final String severity;
  final String title;
  final String description;
  final bool isActive;

  WeatherAlertItem({
    required this.id,
    required this.district,
    required this.alertType,
    required this.severity,
    required this.title,
    required this.description,
    required this.isActive,
  });

  factory WeatherAlertItem.fromJson(Map<String, dynamic> json) {
    return WeatherAlertItem(
      id: parseString(json['id']),
      district: parseString(json['district']),
      alertType: parseString(json['alertType']),
      severity: parseString(json['severity']),
      title: parseString(json['title'], 'Alert'),
      description: parseString(json['description']),
      isActive: parseBool(json['isActive'], true),
    );
  }
}

class ProductMeta {
  final List<String> cropTypes;
  final List<String> livestockTypes;
  final List<String> districts;

  ProductMeta({
    required this.cropTypes,
    required this.livestockTypes,
    required this.districts,
  });

  factory ProductMeta.fromJson(Map<String, dynamic> json) {
    return ProductMeta(
      cropTypes: parseList(json['cropTypes']).map((e) => e.toString()).toList(),
      livestockTypes:
          parseList(json['livestockTypes']).map((e) => e.toString()).toList(),
      districts: parseList(json['districts']).map((e) => e.toString()).toList(),
    );
  }

  static ProductMeta fallback() => ProductMeta(
        cropTypes: const [
          'Maize',
          'Wheat',
          'Soybeans',
          'Cassava',
          'Sorghum',
          'Sunflower',
        ],
        livestockTypes: const ['Cattle', 'Poultry', 'Pigs', 'Goats', 'Sheep'],
        districts: const [
          'Copperbelt',
          'Lusaka',
          'Central',
          'Eastern',
          'Northern',
          'Southern',
          'Western',
          'Luapula',
          'Muchinga',
          'North-Western',
        ],
      );
}
