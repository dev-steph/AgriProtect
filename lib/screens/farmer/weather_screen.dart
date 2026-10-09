import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:provider/provider.dart';

import '../../models/dashboard.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../utils/json_utils.dart';
import '../../widgets/responsive.dart';
import '../../widgets/ui_bits.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  String? _district;
  String? _locationLabel;
  Map<String, dynamic>? _latest;
  Map<String, dynamic>? _summary;
  List<Map<String, dynamic>> _series = [];
  List<WeatherAlertItem> _alerts = [];
  double? _lat;
  double? _lon;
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
      final api = context.read<AuthProvider>().agriApi;
      final profile = await api.getMyFarmerProfile();
      final district = parseString(profile['district'], 'Copperbelt');
      final latest = await api.getLatestWeather(district);
      final live = await api.getLiveWeatherHistory(district, days: 180);
      final alerts = await api.getWeatherAlerts(district);
      Map<String, dynamic>? geo;
      try {
        geo = await api.getDistrictPoint(district);
      } catch (_) {}

      final series = parseMapList(live['series']);
      if (mounted) {
        setState(() {
          _district = district;
          _locationLabel = parseString(
            live['locationLabel'],
            '$district, Zambia',
          );
          _latest = latest;
          _summary = parseMap(live['summary']);
          _series = series;
          _alerts = alerts;
          _lat = parseDouble(geo?['lat']);
          _lon = parseDouble(geo?['lon']);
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
    final temp = parseNum(_latest?['tempCelsius']);
    final rain = parseNum(_latest?['rainfallMm']);
    final soil = parseNum(_latest?['soilMoisturePct']);
    final recorded = parseStringOrNull(_latest?['recordedAt']);
    final source = parseString(_latest?['source'], 'open-meteo');
    final droughtPct = parseIntOr(_summary?['droughtRiskPct']);
    final rain7 = parseNum(_summary?['rainLast7DaysMm']);
    final rain30 = parseNum(_summary?['rainLast30DaysMm']);

    // Last 6 monthly buckets from live series for chart
    final chartPoints = _monthlyRain(_series);

    return SafeArea(
      child: _loading
          ? const LoadingView(message: 'Fetching live weather…')
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      BrandHeader(
                        trailing: IconButton(
                          icon: const Icon(Icons.refresh, color: AppColors.primary),
                          onPressed: _load,
                          tooltip: 'Refresh live weather',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Expanded(
                            child: Text(
                              'Current\nConditions',
                              style: TextStyle(
                                fontSize: 28,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              '${_locationLabel ?? _district ?? '—'} · ${formatRelative(recorded)}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Source: $source · Open-Meteo live data',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_lat != null && _lon != null) ...[
                        const SizedBox(height: 14),
                        SoftCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.fromLTRB(14, 12, 14, 0),
                                child: Text(
                                  'District map',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                                child: Text(
                                  '$_locationLabel · OpenStreetMap',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(16),
                                ),
                                child: SizedBox(
                                  height: 200,
                                  child: FlutterMap(
                                    options: MapOptions(
                                      initialCenter: LatLng(_lat!, _lon!),
                                      initialZoom: 8.5,
                                      interactionOptions: const InteractionOptions(
                                        flags: InteractiveFlag.pinchZoom |
                                            InteractiveFlag.drag |
                                            InteractiveFlag.doubleTapZoom,
                                      ),
                                    ),
                                    children: [
                                      TileLayer(
                                        urlTemplate:
                                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                        userAgentPackageName:
                                            'zm.agriprotect.agriprotect_app',
                                      ),
                                      MarkerLayer(
                                        markers: [
                                          Marker(
                                            point: LatLng(_lat!, _lon!),
                                            width: 48,
                                            height: 48,
                                            child: const Icon(
                                              Icons.location_on,
                                              color: AppColors.primary,
                                              size: 42,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      _MetricCard(
                        icon: Icons.thermostat,
                        iconBg: AppColors.accentSoft,
                        iconColor: AppColors.accent,
                        label: 'TEMPERATURE',
                        value: temp == null ? '—' : '${temp.toStringAsFixed(1)}°C',
                        footer: 'Current air temperature',
                      ),
                      const SizedBox(height: 10),
                      _MetricCard(
                        icon: Icons.water_drop_outlined,
                        iconBg: AppColors.surfaceMint,
                        iconColor: AppColors.primary,
                        label: 'RAINFALL (TODAY)',
                        value: rain == null ? '—' : '${rain.toStringAsFixed(1)}mm',
                        footer: rain7 == null
                            ? 'Daily precipitation'
                            : 'Last 7 days: ${rain7.toStringAsFixed(1)} mm',
                      ),
                      const SizedBox(height: 10),
                      _MetricCard(
                        icon: Icons.grass_outlined,
                        iconBg: const Color(0xFFFCE8EF),
                        iconColor: const Color(0xFFC2185B),
                        label: 'SOIL MOISTURE',
                        value: soil == null ? '—' : '${soil.toStringAsFixed(0)}%',
                        footer: soil == null
                            ? 'Not available for this location'
                            : (soil >= 25 && soil <= 60
                                ? 'Optimal range'
                                : soil < 25
                                    ? 'Dry soil'
                                    : 'Wet soil'),
                        footerColor: AppColors.warning,
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'Weather Alerts',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_alerts.isEmpty)
                        const SoftCard(
                          child: Text(
                            'No active flood or drought alerts for your district based on live rainfall.',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        )
                      else
                        ..._alerts.map((a) {
                          final flood =
                              a.alertType.toUpperCase().contains('FLOOD') ||
                                  a.alertType.toUpperCase().contains('RAIN');
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Container(
                              decoration: BoxDecoration(
                                color: flood
                                    ? AppColors.dangerSoft
                                    : AppColors.warningSoft,
                                borderRadius: BorderRadius.circular(16),
                                border: Border(
                                  left: BorderSide(
                                    color: flood
                                        ? AppColors.danger
                                        : AppColors.warning,
                                    width: 4,
                                  ),
                                ),
                              ),
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        flood
                                            ? Icons.warning_amber
                                            : Icons.wb_sunny,
                                        color: flood
                                            ? AppColors.danger
                                            : AppColors.warning,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          a.title,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: flood
                                                ? AppColors.danger
                                                : AppColors.warning,
                                          ),
                                        ),
                                      ),
                                      StatusChip(a.severity),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(a.description),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 18),
                      const Text(
                        'Trends & Analytics',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Rainfall Trend',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                Icon(Icons.show_chart, color: AppColors.primary),
                              ],
                            ),
                            Text(
                              rain30 == null
                                  ? 'Live monthly totals from Open-Meteo'
                                  : 'Last 30 days: ${rain30.toStringAsFixed(1)} mm · live data',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 100,
                              child: chartPoints.isEmpty
                                  ? const Center(
                                      child: Text(
                                        'Not enough history yet',
                                        style: TextStyle(color: AppColors.muted),
                                      ),
                                    )
                                  : CustomPaint(
                                      painter: _SparklinePainter(
                                        values: chartPoints
                                            .map((e) => e.value)
                                            .toList(),
                                      ),
                                      child: const SizedBox.expand(),
                                    ),
                            ),
                            const SizedBox(height: 8),
                            if (chartPoints.isNotEmpty)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: chartPoints
                                    .map(
                                      (e) => Text(
                                        e.label,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Drought Risk Index',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.analytics_outlined,
                                  color: AppColors.warning,
                                ),
                              ],
                            ),
                            Text(
                              'Share of last 30 days with <1 mm rain (live)',
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (droughtPct / 100).clamp(0.0, 1.0),
                                minHeight: 10,
                                backgroundColor: AppColors.surfaceSoft,
                                color: droughtPct > 60
                                    ? AppColors.danger
                                    : AppColors.accent,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                droughtPct >= 60
                                    ? 'High ($droughtPct%)'
                                    : droughtPct >= 35
                                        ? 'Moderate ($droughtPct%)'
                                        : 'Low ($droughtPct%)',
                                style: TextStyle(
                                  color: droughtPct >= 60
                                      ? AppColors.danger
                                      : AppColors.warning,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: SoftCard(
                                    color: AppColors.surfaceSoft,
                                    borderColor: Colors.transparent,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          '7-DAY RAIN',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        Text(
                                          rain7 == null
                                              ? '—'
                                              : '${rain7.toStringAsFixed(1)} mm',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SoftCard(
                                    color: AppColors.surfaceSoft,
                                    borderColor: Colors.transparent,
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'DRY DAYS (30)',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                        Text(
                                          '${parseIntOr(_summary?['dryDaysLast30'])}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  /// Aggregate daily series into up to 6 recent calendar months.
  List<({String label, double value})> _monthlyRain(
    List<Map<String, dynamic>> series,
  ) {
    if (series.isEmpty) return [];
    final map = <String, double>{};
    final order = <String>[];
    for (final row in series) {
      final dateStr = parseString(row['date']);
      if (dateStr.length < 7) continue;
      final key = dateStr.substring(0, 7); // YYYY-MM
      final mm = parseNumOr(row['rainfallMm']).toDouble();
      if (!map.containsKey(key)) order.add(key);
      map[key] = (map[key] ?? 0) + mm;
    }
    final recent = order.length > 6 ? order.sublist(order.length - 6) : order;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return recent.map((k) {
      final m = int.tryParse(k.split('-').last) ?? 1;
      return (label: months[(m - 1).clamp(0, 11)], value: map[k] ?? 0);
    }).toList();
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.footer,
    this.footerColor,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;
  final String footer;
  final Color? footerColor;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      child: Column(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: iconBg,
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 1,
              color: AppColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          Text(
            footer,
            style: TextStyle(
              color: footerColor ?? AppColors.muted,
              fontSize: 12,
              fontWeight:
                  footerColor != null ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({required this.values});

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxV = values.reduce((a, b) => a > b ? a : b);
    final minV = values.reduce((a, b) => a < b ? a : b);
    final span = (maxV - minV).abs() < 0.001 ? 1.0 : (maxV - minV);

    final path = ui.Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * (i / (values.length - 1).clamp(1, 999));
      final norm = (values[i] - minV) / span;
      final y = size.height * (1 - norm.clamp(0.05, 0.95));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.values != values;
}
