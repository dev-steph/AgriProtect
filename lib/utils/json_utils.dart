/// Safe JSON coercions — Prisma `Decimal` fields arrive as strings over HTTP.
num? parseNum(dynamic value) {
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) {
    final cleaned = value.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    return num.tryParse(cleaned);
  }
  return num.tryParse(value.toString());
}

num parseNumOr(dynamic value, [num fallback = 0]) => parseNum(value) ?? fallback;

int? parseInt(dynamic value) {
  final n = parseNum(value);
  return n?.toInt();
}

int parseIntOr(dynamic value, [int fallback = 0]) => parseInt(value) ?? fallback;

double? parseDouble(dynamic value) {
  final n = parseNum(value);
  return n?.toDouble();
}

double parseDoubleOr(dynamic value, [double fallback = 0]) =>
    parseDouble(value) ?? fallback;

String parseString(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

String? parseStringOrNull(dynamic value) {
  if (value == null) return null;
  final s = value.toString();
  return s.isEmpty ? null : s;
}

bool parseBool(dynamic value, [bool fallback = false]) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.toLowerCase().trim();
    if (v == 'true' || v == '1' || v == 'yes') return true;
    if (v == 'false' || v == '0' || v == 'no') return false;
  }
  return fallback;
}

Map<String, dynamic>? parseMap(dynamic value) {
  if (value == null) return null;
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}

Map<String, dynamic> parseMapOr(dynamic value) =>
    parseMap(value) ?? <String, dynamic>{};

List<dynamic> parseList(dynamic value) {
  if (value is List) return value;
  return const [];
}

List<Map<String, dynamic>> parseMapList(dynamic value) {
  return parseList(value)
      .map(parseMap)
      .whereType<Map<String, dynamic>>()
      .toList();
}
