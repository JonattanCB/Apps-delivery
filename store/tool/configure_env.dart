import 'dart:convert';
import 'dart:io';

void main() {
  final file = File('.env');
  if (!file.existsSync()) {
    throw StateError('Copia .env.example a .env antes de compilar.');
  }
  final values = <String, String>{};
  for (final row in file.readAsLinesSync()) {
    final line = row.trim();
    if (line.startsWith('#') || !line.contains('=')) continue;
    final i = line.indexOf('=');
    values[line.substring(0, i).trim()] = line
        .substring(i + 1)
        .trim()
        .replaceAll(RegExp(r'''^["']|["']$'''), '');
  }
  final hosts = <String>{};
  for (final key in ['API_URL', 'SITE_URL']) {
    final u = Uri.tryParse(values[key] ?? '');
    if (u == null || !['http', 'https'].contains(u.scheme) || u.host.isEmpty) {
      throw StateError('Revisa $key en .env.');
    }
    if (u.scheme == 'http') hosts.add(u.host);
  }
  String xml(String v) => v
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
  final key = values['GOOGLE_MAPS_API_KEY'] ?? '';
  if (key.contains('\n') || key.contains('\r')) {
    throw StateError('Clave de mapas inválida.');
  }
  Directory('android/app/src/main/res/xml').createSync(recursive: true);
  Directory('android/app/src/main/res/values').createSync(recursive: true);
  File(
    'android/app/src/main/res/xml/network_security_config.xml',
  ).writeAsStringSync(
    '<network-security-config><base-config cleartextTrafficPermitted="false"/>${hosts.isEmpty ? '' : '<domain-config cleartextTrafficPermitted="true">${hosts.map((h) => '<domain includeSubdomains="false">${xml(h)}</domain>').join()}</domain-config>'}</network-security-config>\n',
  );
  File('android/app/src/main/res/values/maps_config.xml').writeAsStringSync(
    '<resources><string name="google_maps_api_key">${xml(key)}</string></resources>\n',
  );
  File('ios/Flutter/Environment.xcconfig')
      .writeAsStringSync('GOOGLE_MAPS_API_KEY=$key\n');
  final plist = File('ios/Runner/Info.plist');
  final text = plist.readAsStringSync();
  final pattern = RegExp(
    r'<!-- STORE_NETWORK_START -->[\s\S]*?<!-- STORE_NETWORK_END -->',
  );
  final ats =
      '<!-- STORE_NETWORK_START --><key>NSAppTransportSecurity</key><dict><key>NSAllowsArbitraryLoads</key><false/><key>NSExceptionDomains</key><dict>${hosts.map((h) => '<key>${xml(h)}</key><dict><key>NSIncludesSubdomains</key><false/><key>NSExceptionAllowsInsecureHTTPLoads</key><true/></dict>').join()}</dict></dict><!-- STORE_NETWORK_END -->';
  plist.writeAsStringSync(
    pattern.hasMatch(text)
        ? text.replaceFirst(pattern, ats)
        : text.replaceFirst('</dict>\n</plist>', '$ats\n</dict>\n</plist>'),
  );
  stdout.writeln(
    jsonEncode({
      'configured': true,
      'platforms': ['Android', 'iOS'],
      'httpHosts': hosts.toList(),
      'mapsKeyConfigured': key.isNotEmpty && !key.startsWith('TU_'),
    }),
  );
}
