typedef Json = Map<String, dynamic>;
Json object(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
List<Json> rows(dynamic value) =>
    value is List ? value.whereType<Map>().map(object).toList() : [];
String string(dynamic value, [String fallback = '']) =>
    value == null || value == 'null' || value == 'undefined'
    ? fallback
    : value.toString();
double number(dynamic value) =>
    double.tryParse(string(value).replaceAll(',', '')) ?? 0;
bool truth(dynamic value) =>
    value == true || value == 1 || value == '1' || value == 'true';
bool present(dynamic value) => string(value).trim().isNotEmpty;
String amount(dynamic value) => number(value).toStringAsFixed(2);

/// Parse amounts entered with either decimal separator on a Spanish keyboard.
double inputAmount(String value) {
  var clean = value.trim().replaceAll(' ', '');
  if (clean.contains(',') && !clean.contains('.')) {
    clean = clean.replaceAll(',', '.');
  } else if (clean.contains(',') &&
      clean.lastIndexOf(',') > clean.lastIndexOf('.')) {
    clean = clean.replaceAll('.', '').replaceAll(',', '.');
  } else {
    clean = clean.replaceAll(',', '');
  }
  final parsed = double.tryParse(clean) ?? 0;
  return parsed.isFinite ? parsed : 0;
}
