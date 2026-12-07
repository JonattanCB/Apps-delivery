typedef Json = Map<String, dynamic>;
Json object(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
List<Json> rows(dynamic value) =>
    value is List ? value.whereType<Map>().map(object).toList() : [];
List<dynamic> values(dynamic value) => value is List ? value : [];
String string(dynamic value, [String fallback = '']) =>
    value == null || value == 'null' || value == 'undefined'
    ? fallback
    : value.toString();
double number(dynamic value) =>
    double.tryParse(string(value).replaceAll(',', '')) ?? 0;
bool truth(dynamic value) =>
    value == true || value == 1 || value == '1' || value == 'true';
bool stockAvailable(dynamic value) => truth(value) || number(value) > 0;
bool present(dynamic value) => string(value).isNotEmpty;
double money(dynamic value) => (number(value) * 100).roundToDouble() / 100;
String amount(dynamic value) => money(value).toStringAsFixed(2);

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
