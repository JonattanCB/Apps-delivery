import 'package:flutter/material.dart';

import '../widgets/app_widgets.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) => AppPage(
    title: 'Nuestra Historia',
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SOBRE NOSOTROS',
                style: TextStyle(
                  color: brandPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Heading(
                'D’TODO! DELIVERY HUANCAYO',
                subtitle: 'Llevamos más que pedidos, entregamos promesas cumplidas en cada rincón de la ciudad.',
              ),
            ],
          ),
        ),
        const Section(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('✨ NUESTRA ESENCIA', style: TextStyle(color: brandPrimary)),
              Heading(
                'En D’todo!, no solo entregamos comida.',
                subtitle: 'Somos una empresa nacida con la convicción de transformar la manera en que las personas y los negocios se conectan.',
              ),
              Text(
                'Creemos que la logística eficiente es el puente entre la necesidad y la solución.',
                style: TextStyle(color: brandPrimary, height: 1.7),
              ),
            ],
          ),
        ),
        const Heading('Pilares Fundamentales'),
        for (final item in const [
          (
            'Eficiencia Operativa',
            'Optimizamos cada ruta, cada entrega y cada proceso para garantizar puntualidad y seguridad. Nuestra infraestructura tecnológica nos permite ofrecer seguimiento en tiempo real y tiempos de respuesta competitivos.',
            Icons.hub_outlined,
          ),
          (
            'Compromiso con la Comunidad',
            'Trabajamos de la mano con negocios locales, impulsando su crecimiento y fortaleciendo la economía regional. No somos solo un servicio; somos aliados estratégicos.',
            Icons.people_outline,
          ),
          (
            'Cultura de Servicio',
            'Nuestro equipo está capacitado bajo estándares de responsabilidad, respeto y profesionalismo. Cada entrega representa nuestra marca, y cada cliente es una relación a largo plazo.',
            Icons.headset_mic_outlined,
          ),
        ])
          Section(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(item.$3, color: brandPrimary),
                Heading(item.$1, subtitle: item.$2),
              ],
            ),
          ),
        const Section(
          child: Heading(
            'Visión',
            subtitle: 'Ser el aliado logístico líder, reconocido por nuestra innovación y responsabilidad.',
          ),
        ),
        const Section(
          child: Heading(
            'Misión',
            subtitle: 'Conectar a la comunidad mediante soluciones rápidas, seguras y accesibles.',
          ),
        ),
        const Section(
          child: Column(
            children: [
              Text(
                'Porque para nosotros, cada entrega no es solo un destino cumplido...',
                textAlign: TextAlign.center,
              ),
              Heading('Es una promesa honrada.'),
            ],
          ),
        ),
      ],
    ),
  );
}
