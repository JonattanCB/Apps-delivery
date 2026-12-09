import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppConfig {
  AppConfig(this.values) {
    if (kReleaseMode) {
      for (final key in ['API_URL', 'SITE_URL']) {
        final value = values[key];
        if (value != null && Uri.tryParse(value)?.scheme != 'https') {
          throw FormatException(
            '$key debe usar HTTPS en la versión de publicación.',
          );
        }
      }
    }
    for (final key in ['API_URL', 'SITE_URL']) {
      final uri = Uri.tryParse(get(key));
      if (uri == null ||
          !['http', 'https'].contains(uri.scheme) ||
          uri.host.isEmpty) {
        throw FormatException('Revisa $key en .env.');
      }
    }
  }
  String legalText(String text) => text
      .replaceAll(
        '{{PRIVACY_CONTROLLER_NAME}}',
        values['PRIVACY_CONTROLLER_NAME'] ?? 'Jonattan Contreras Baltazar',
      )
      .replaceAll(
        '{{PRIVACY_CONTACT_EMAIL}}',
        values['PRIVACY_CONTACT_EMAIL']?.trim().isNotEmpty == true
            ? values['PRIVACY_CONTACT_EMAIL']!
            : 'Ayuda y soporte en el sitio oficial',
      );

  final Map<String, String> values;
  String get(String key, [String fallback = '']) => values[key] ?? fallback;
  int integer(String key, int fallback) => int.tryParse(get(key)) ?? fallback;
  String get name => get('APP_NAME', 'Altoke Tienda');
  String get siteUrl => _slash(get('SITE_URL'));
  Uri get registrationUrl =>
      site('STORE_REGISTER_PATH', 'partners/restaurants');
  Uri get businessRegistrationUrl =>
      site('BUSINESS_REGISTER_PATH', 'partners/business');
  Uri get storePortalUrl => site('STORE_PORTAL_PATH', 'store_login/login');
  Uri storePortalPage(String path) => storePortalUrl.resolve(path);
  String get apiUrl =>
      Uri.parse(_slash(get('API_URL')))
          .resolve(get('STORE_API_PATH', 'store/'))
          .toString();
  static String _slash(String value) => value.endsWith('/') ? value : '$value/';
  static Map<String, String> parse(String text) {
    final result = <String, String>{};
    for (final line in text.split('\n')) {
      final clean = line.trim();
      if (clean.isEmpty || clean.startsWith('#') || !clean.contains('=')) {
        continue;
      }
      final at = clean.indexOf('=');
      var value = clean.substring(at + 1).trim();
      if (value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1);
      }
      result[clean.substring(0, at).trim()] = value;
    }
    return result;
  }

  static Future<AppConfig> load() async =>
      AppConfig(parse(await rootBundle.loadString('.env')));
  Uri site(String key, String fallback) =>
      Uri.parse(siteUrl).resolve(get(key, fallback));
  String asset(
    dynamic path, {
    String fallback = 'upload/default/storedefault.png',
  }) {
    final value = (path ?? '').toString().trim();
    if (value.startsWith('assets/') || value.startsWith('data:')) return value;
    return Uri.parse(siteUrl)
        .resolve(value.isEmpty ? fallback : value)
        .toString();
  }

  Uri whatsapp(dynamic phone, String message) =>
      Uri.parse(get('WHATSAPP_URL', 'https://wa.me/'))
          .resolve(phone.toString().replaceAll(RegExp(r'\D'), ''))
          .replace(queryParameters: {'text': message});
  Uri directions(dynamic lat, dynamic lng) =>
      Uri.parse(
        get('GOOGLE_MAPS_DIRECTIONS_URL', 'https://www.google.com/maps/dir/'),
      ).replace(
        queryParameters: {
          'api': '1',
          'destination': '$lat,$lng',
          'travelmode': 'driving',
        },
      );
}
