import 'dart:convert';
import 'dart:io';

/// Generate the platform copies of public settings from the single .env source.
void main() {
  final file = File('.env');
  if (!file.existsSync()) {
    throw StateError('Copia .env.example a .env antes de compilar.');
  }
  final values = <String, String>{};
  for (final line in file.readAsLinesSync()) {
    if (line.trimLeft().startsWith('#') || !line.contains('=')) continue;
    final index = line.indexOf('=');
    values[line.substring(0, index).trim()] = line
        .substring(index + 1)
        .trim()
        .replaceAll(RegExp(r'''^["']|["']$'''), '');
  }
  final key = values['GOOGLE_MAPS_API_KEY'] ?? '';
  if (key.contains('\n') || key.contains('\r')) {
    throw StateError('Clave de mapas inválida.');
  }
  File('ios/Flutter/Environment.xcconfig')
      .writeAsStringSync('GOOGLE_MAPS_API_KEY=$key\n');
  // Only the API/site hosts explicitly configured by the developer may use HTTP.
  // TLS remains mandatory for every other destination.
  final httpHosts = <String>{};
  for (final key in ['API_URL', 'SITE_URL']) {
    final uri = Uri.parse(values[key] ?? '');
    if (uri.scheme == 'http' && uri.host.isNotEmpty) httpHosts.add(uri.host);
  }
  String xml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
  final networkDirectory = Directory('android/app/src/main/res/xml')
    ..createSync(recursive: true);
  final domains = httpHosts
      .map((host) => '<domain includeSubdomains="false">${xml(host)}</domain>')
      .join('\n');
  final domainRule = httpHosts.isEmpty
      ? ''
      : '<domain-config cleartextTrafficPermitted="true">$domains</domain-config>';
  File(
    '${networkDirectory.path}/network_security_config.xml',
  ).writeAsStringSync(
    '<network-security-config>\n<base-config cleartextTrafficPermitted="false" />\n$domainRule\n</network-security-config>\n',
  );
  final plist = File('ios/Runner/Info.plist');
  final ats =
      '<key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoads</key><false/><key>NSAllowsLocalNetworking</key><false/><key>NSExceptionDomains</key><dict>${httpHosts.map((host) => '<key>${xml(host)}</key><dict><key>NSIncludesSubdomains</key><false/><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict>').join()}</dict></dict>';
  final source = plist.readAsStringSync();
  final start = source.indexOf('<key>NSAppTransportSecurity</key>');
  if (start >= 0) {
    final firstDict = source.indexOf('<dict>', start);
    var cursor = firstDict + 6;
    var depth = 1;
    while (depth > 0) {
      final nextOpen = source.indexOf('<dict>', cursor);
      final nextClose = source.indexOf('</dict>', cursor);
      if (nextClose < 0) throw StateError('Info.plist inválido.');
      if (nextOpen >= 0 && nextOpen < nextClose) {
        depth++;
        cursor = nextOpen + 6;
      } else {
        depth--;
        cursor = nextClose + 7;
      }
    }
    plist.writeAsStringSync(source.replaceRange(start, cursor, ats));
  }
  final script = Uri.parse(
    values['GOOGLE_MAPS_JS_URL'] ?? 'https://maps.googleapis.com/maps/api/js',
  ).replace(queryParameters: {'key': key, 'loading': 'async'});
  File('web/maps-config.js').writeAsStringSync(
    key.isEmpty || key.startsWith('TU_')
        ? '// Maps use external navigation until a key is configured.\n'
        : '''const mapsScript=document.createElement('script');
mapsScript.src=${jsonEncode(script.toString())};
mapsScript.async=false;
document.head.appendChild(mapsScript);
''',
  );
  stdout.writeln(
    'Mapas y política de red configurados. HTTP limitado a los hosts API_URL/SITE_URL; TLS para el resto.',
  );
}
