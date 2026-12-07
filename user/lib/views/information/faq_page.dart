import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class FaqPage extends StatefulWidget {
  const FaqPage({super.key});
  @override
  State<FaqPage> createState() => _FaqPageState();
}

class _FaqPageState extends State<FaqPage> with PageActions {
  Json? data;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() => perform(() async {
    data = object((await app.content.page())['data']);
  });
  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Preguntas Frecuentes',
    brandHeader: true,
    child: data == null
        ? busy
              ? const Center(child: CircularProgressIndicator())
              : LoadError(error ?? 'No se pudo cargar.', load)
        : ListView(
            padding: const EdgeInsets.all(22),
            children: [
              const AppImage(
                'assets/faq.svg',
                height: 200,
                fit: BoxFit.contain,
              ),
              Html(
                data: string(data!['faq']),
                onLinkTap: (url, _, _) {
                  if (url != null) openLink(context, Uri.parse(url));
                },
              ),
            ],
          ),
  );
}
