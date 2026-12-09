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
    final uri = Uri.tryParse(apiUrl);
    if (uri == null ||
        !uri.hasAuthority ||
        !['http', 'https'].contains(uri.scheme)) {
      throw const FormatException(
        'API_URL debe ser una URL HTTP o HTTPS válida.',
      );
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
  static Future<AppConfig> load() async =>
      AppConfig(parse(await rootBundle.loadString('.env')));
  static Map<String, String> parse(String source) {
    final result = <String, String>{};
    for (var line in source.split('\n')) {
      line = line.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final index = line.indexOf('=');
      if (index < 1) continue;
      var value = line.substring(index + 1).trim();
      if (value.length > 1 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1);
      }
      result[line.substring(0, index).trim()] = value;
    }
    return result;
  }

  String get apiUrl {
    final raw = values['API_URL'] ?? '';
    return raw.endsWith('/') ? raw : '$raw/';
  }

  String get siteUrl {
    final configured = values['SITE_URL']?.trim();
    if (configured != null && configured.isNotEmpty) {
      return configured.endsWith('/') ? configured : '$configured/';
    }
    return apiUrl.replaceFirst(RegExp(r'/api/$', caseSensitive: false), '/');
  }

  String get mapsKey => values['GOOGLE_MAPS_API_KEY'] ?? '';
  String get(String key) {
    final value = values[key];
    if (value == null || value.isEmpty) {
      throw FormatException('Falta $key en .env');
    }
    return value;
  }

  String assetUrl(dynamic path, [String fallback = '']) {
    final value = (path ?? '').toString().trim();
    if (value.isEmpty) return fallback;
    if (value.startsWith('assets/') || value.startsWith('data:')) return value;
    final site = Uri.parse(siteUrl);
    final remote = Uri.tryParse(value);
    if (remote != null &&
        remote.hasAuthority &&
        remote.authority == site.authority &&
        (remote.scheme.isEmpty || ['http', 'https'].contains(remote.scheme))) {
      return remote.replace(scheme: site.scheme).toString();
    }
    if (RegExp(r'^https?://', caseSensitive: false).hasMatch(value)) {
      return value.replaceFirst(
        RegExp(r'^http://', caseSensitive: false),
        'https://',
      );
    }
    if (value.startsWith('//')) return 'https:$value';
    return Uri.parse(siteUrl)
        .resolve(value.replaceFirst(RegExp(r'^\.?/'), ''))
        .toString();
  }

  Uri whatsapp(dynamic phone, String message) =>
      Uri.parse(get('WHATSAPP_URL'))
          .resolve(phone.toString().replaceAll(RegExp(r'\D'), ''))
          .replace(queryParameters: {'text': message});
}
