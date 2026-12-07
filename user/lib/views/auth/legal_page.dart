import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:user_app_flutter/app/navigation.dart';

import '../widgets/app_widgets.dart';
import '../../app/app_scope.dart';

Future<void> showLegal(BuildContext context, String title, String name) =>
    Navigator.of(context).push<void>(
      animatedPageRoute(
        builder: (_) => LegalPage(title: title, name: name),
      ),
    );

class LegalPage extends StatefulWidget {
  const LegalPage({super.key, required this.title, required this.name});
  final String title, name;
  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late final Future<String> content = rootBundle.loadString(
    'assets/legal/${widget.name}.txt',
  );
  @override
  Widget build(BuildContext context) => AppPage(
    title: widget.title,
    nav: false,
    brandHeader: true,
    footer: ActionButton('Entendido', onPressed: () => Navigator.pop(context)),
    child: FutureBuilder<String>(
      future: content,
      builder: (context, snapshot) => snapshot.hasError
          ? const EmptyState('No se pudo cargar el documento.')
          : !snapshot.hasData
          ? const Center(child: CircularProgressIndicator())
          : LegalDocument(
              content: AppScope.read(context).config.legalText(snapshot.data!),
            ),
    ),
  );
}

class LegalDocument extends StatelessWidget {
  const LegalDocument({super.key, required this.content});
  final String content;
  @override
  Widget build(BuildContext context) {
    final lines = content
        .replaceFirst('\uFEFF', '')
        .split(RegExp(r'\r?\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) return const SizedBox.shrink();
    bool heading(String line) {
      final words = line
          .replaceAll(RegExp(r'[^\wáéíóúÁÉÍÓÚñÑüÜ\s]'), '')
          .split(RegExp(r'\s+'))
          .where((word) => word.isNotEmpty)
          .length;
      return RegExp(r'^\d+\s*[.\-]|^\([A-Z]\)').hasMatch(line) ||
          (words > 0 && words <= 7 && RegExp(r'[:?]$').hasMatch(line));
    }

    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Section(
          child: Column(
            children: [
              const Icon(
                Icons.description_outlined,
                size: 46,
                color: brandPrimary,
              ),
              Heading(lines.first),
              const Text(
                'D’todo! Delivery Huancayo',
                style: TextStyle(fontSize: 11, color: muted),
              ),
            ],
          ),
        ),
        for (final line in lines.skip(1))
          Padding(
            padding: EdgeInsets.only(top: heading(line) ? 24 : 12),
            child: Text(
              line,
              style: TextStyle(
                fontSize: heading(line) ? 17 : 13,
                color: heading(line) ? brandPrimary : ink,
                fontWeight: heading(line) ? FontWeight.w700 : FontWeight.w400,
                height: 1.8,
              ),
            ),
          ),
      ],
    );
  }
}

class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      for (final link in const [
        ('Aviso de Privacidad', 'privacy'),
        ('Política de Cookies', 'cookies'),
        ('Términos y Condiciones', 'terms'),
      ])
        TextButton(
          onPressed: () => showLegal(context, link.$1, link.$2),
          child: Text(
            link.$1,
            style: const TextStyle(fontSize: 10, color: muted),
          ),
        ),
    ],
  );
}
