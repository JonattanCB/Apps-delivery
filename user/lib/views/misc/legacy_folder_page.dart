import 'package:flutter/material.dart';

import '../widgets/app_widgets.dart';

class LegacyFolderPage extends StatelessWidget {
  const LegacyFolderPage({super.key, required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => AppPage(
    title: title,
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const AppImage('assets/w.svg', height: 200, fit: BoxFit.contain),
        const Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Heading('Welcome in PIMMS', subtitle: 'About Us'),
              Text(
                "Header is a parent component that holds the toolbar component. It's important to note that ion-header needs",
              ),
              SizedBox(height: 20),
              Text('Know More', style: TextStyle(color: brandPrimary)),
            ],
          ),
        ),
        const Section(
          child: Column(
            children: [
              AppImage('assets/m.svg', height: 150, fit: BoxFit.contain),
              Text(
                'Header is a parent component that holds the toolbar component.',
              ),
              Text(
                'Book Your Apoitment',
                style: TextStyle(color: brandPrimary),
              ),
            ],
          ),
        ),
        const Heading('Consejos'),
        SizedBox(
          height: 260,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: List.generate(
              5,
              (_) => const SizedBox(
                width: 260,
                child: Section(
                  child: Column(
                    children: [
                      AppImage(
                        'assets/m.svg',
                        height: 130,
                        fit: BoxFit.contain,
                      ),
                      Text(
                        'Header is a parent component that holds the toolbar component.',
                      ),
                      Text('Read More', style: TextStyle(color: brandPrimary)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
