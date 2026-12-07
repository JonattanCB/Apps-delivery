import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});
  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> with PageActions {
  List<Json> slides = [
    {
      'img': 'assets/brand/logo.png',
      'title': 'Pide fácil, recibe rápido',
      'text': 'Encuentra tus antojos favoritos cerca de ti y recíbelos en tu puerta.',
    },
  ];
  int index = 0;
  @override
  void initState() {
    super.initState();
    final cached = rows(app.storage.json('jalate_welcome_slides'));
    if (cached.isNotEmpty) slides = cached;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (app.storage.get('jalate_user_onboarding_done') == '1') {
        go(context, '/home', root: true);
        return;
      }
      perform(() async {
        final response = await app.content.welcome();
        final data = rows(response['data']);
        if (data.isNotEmpty) {
          await app.storage.setJson('jalate_welcome_slides', data);
          if (mounted) setState(() => slides = data);
        }
      }, silent: true);
    });
  }

  @override
  Widget build(BuildContext context) => AppPage(
    nav: false,
    child: Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(22),
          child: Align(alignment: Alignment.centerLeft, child: BrandWordmark()),
        ),
        Expanded(
          child: PageView.builder(
            itemCount: slides.length,
            onPageChanged: (value) => setState(() => index = value),
            itemBuilder: (context, i) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 30),
              child: Column(
                children: [
                  const SizedBox(height: 15),
                  Container(
                    height: MediaQuery.sizeOf(context).height * .30,
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF7D5),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: AppImage(slides[i]['img'], fit: BoxFit.contain),
                  ),
                  const SizedBox(height: 30),
                  Text(
                    i == 0 ? '✨ Nueva Experiencia' : '⚡ D’todo! Delivery',
                    style: const TextStyle(
                      color: brandPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  Heading(
                    string(slides[i]['title']),
                    subtitle: string(slides[i]['text']),
                  ),
                ],
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            slides.length,
            (i) => Container(
              width: i == index ? 20 : 7,
              height: 7,
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: i == index ? brandPrimary : Colors.black12,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              ActionButton(
                'Empezar a pedir',
                icon: Icons.arrow_forward,
                onPressed: () async {
                  await app.clearLocation();
                  if (context.mounted) go(context, '/city', root: true);
                },
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => openLink(
                  context,
                  Uri.parse(app.config.siteUrl).resolve('partners/restaurants'),
                ),
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: const Text(
                  'Registrar como comercio o tienda',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
