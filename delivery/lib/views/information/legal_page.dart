import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../widgets/ui.dart';

class LegalPage extends StatefulWidget {
  const LegalPage(this.document, {super.key});
  final String document;
  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  String get document =>
      const ['privacy', 'terms', 'cookies'].contains(widget.document)
      ? widget.document
      : 'terms';
  late final Future<String> content = rootBundle.loadString(
    'assets/legal/$document.txt',
  );
  String get title => const {
    'privacy': 'Aviso de privacidad',
    'terms': 'Términos y condiciones',
    'cookies': 'Política de cookies',
  }[document]!;
  IconData get icon => switch (document) {
    'privacy' => Icons.verified_user_outlined,
    'cookies' => Icons.cookie_outlined,
    _ => Icons.description_outlined,
  };
  void close() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      go(
        context,
        AppScope.read(context).session.authenticated ? '/account' : '/login',
        root: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: title,
    footer: FilledButton(onPressed: close, child: const Text('Entendido')),
    child: FutureBuilder<String>(
      future: content,
      builder: (context, snapshot) => snapshot.hasError
          ? const Empty('No se pudo cargar el documento.')
          : !snapshot.hasData
          ? const Center(child: CircularProgressIndicator())
          : LegalDocument(
              content: AppScope.read(context).config.legalText(snapshot.data!),
              title: title,
              icon: icon,
            ),
    ),
  );
}

/// Preserves the source text and only assigns presentation to its paragraphs.
class LegalDocument extends StatelessWidget {
  const LegalDocument({
    super.key,
    required this.content,
    required this.title,
    required this.icon,
  });
  final String content, title;
  final IconData icon;

  static List<String> paragraphs(String content) => content
      .replaceFirst('\uFEFF', '')
      .replaceAll(r'\r\n', '\n')
      .replaceAll(r'\n', '\n')
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  static bool isHeading(String line) {
    final words = line.split(RegExp(r'\s+')).length;
    if (line.length > 160 || words > 18) return false;
    return RegExp(r'^\d+(?:\.\d+)*[.)\-]+(?:\s|$)|^\([A-Z]\)').hasMatch(line) ||
        (line == line.toUpperCase() && RegExp(r'[A-ZÁÉÍÓÚÑ]').hasMatch(line)) ||
        (words <= 12 && RegExp(r'[:?]$').hasMatch(line)) ||
        (words <= 6 && !RegExp(r'[.,;]$').hasMatch(line));
  }

  @override
  Widget build(BuildContext context) {
    final lines = paragraphs(content);
    if (lines.isEmpty) return const Empty('El documento no tiene contenido.');
    return SelectionArea(
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
        itemCount: lines.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F9F2),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: soft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, size: 30, color: primary),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: dark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    lines.first,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.6,
                      color: muted,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Divider(height: 1),
                  ),
                  const Text(
                    'D’todo! · Repartidores',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ],
              ),
            );
          }
          if (index == lines.length) {
            return const Padding(
              padding: EdgeInsets.only(top: 28),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'Fin del documento',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            );
          }
          final line = lines[index];
          final heading = isHeading(line);
          return Padding(
            padding: EdgeInsets.only(top: heading ? 26 : 14),
            child: Text(
              line,
              style: TextStyle(
                fontSize: heading ? 17 : 14,
                fontWeight: heading ? FontWeight.w700 : FontWeight.w400,
                color: heading ? primary : ink,
                height: heading ? 1.55 : 1.8,
              ),
            ),
          );
        },
      ),
    );
  }
}
