import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class StoreInfoPage extends StatelessWidget {
  const StoreInfoPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final data = object(app.storage.json('store_data'));
    final phone = string(data['phone']).trim();
    final address = string(data['address']).trim();
    final opening = string(data['open_time']).trim();
    final closing = string(data['close_time']).trim();
    final hasCoordinates =
        double.tryParse(string(data['lat'])) != null &&
        double.tryParse(string(data['lng'])) != null;
    final canLocate = hasCoordinates || address.isNotEmpty;
    final mapUrl = Uri.parse(app.config.get('GOOGLE_MAPS_URL')).replace(
      queryParameters: {
        'q': hasCoordinates ? '${data['lat']},${data['lng']}' : address,
      },
    );
    final ratings = rows(data['ratings']);
    final gallery = values(data['gallery']);
    return AppPage(
      title: 'Información de la tienda',
      nav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          AppImage(
            data['img'],
            height: (MediaQuery.sizeOf(context).width * .5).clamp(160, 230),
            width: double.infinity,
            radius: 24,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (data['open'] != null)
                _Badge(
                  truth(data['open']) ? 'Abierta ahora' : 'Cerrada ahora',
                  truth(data['open'])
                      ? Icons.check_circle_outline
                      : Icons.schedule_outlined,
                ),
              if (number(data['rating']) > 0)
                _Badge(
                  '${data['rating']} · Valoración',
                  Icons.star_outline_rounded,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            string(data['name'], 'Información de la tienda'),
            style: const TextStyle(
              fontSize: 27,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          if (present(data['cates']))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                string(data['cates']),
                style: const TextStyle(fontSize: 14, color: muted, height: 1.5),
              ),
            ),
          if (phone.isNotEmpty || canLocate) ...[
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                if (phone.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () =>
                        openLink(context, Uri(scheme: 'tel', path: phone)),
                    icon: const Icon(Icons.call_outlined, size: 20),
                    label: const Text('Llamar'),
                  ),
                if (canLocate)
                  FilledButton.icon(
                    onPressed: () => openLink(context, mapUrl),
                    icon: const Icon(Icons.near_me_outlined, size: 20),
                    label: const Text('Cómo llegar'),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          const Heading('Datos del local', size: 20),
          Section(
            child: Column(
              children: [
                InfoRow(
                  'Dirección',
                  address.isEmpty ? 'Dirección no disponible' : address,
                  icon: Icons.location_on_outlined,
                  onTap: canLocate ? () => openLink(context, mapUrl) : null,
                ),
                const Divider(height: 28),
                InfoRow(
                  'Horario de atención',
                  opening.isNotEmpty && closing.isNotEmpty
                      ? '$opening – $closing'
                      : opening.isNotEmpty
                      ? 'Desde $opening'
                      : closing.isNotEmpty
                      ? 'Hasta $closing'
                      : 'Horario no disponible',
                  icon: Icons.schedule_outlined,
                ),
                if (phone.isNotEmpty) ...[
                  const Divider(height: 28),
                  InfoRow(
                    'Teléfono',
                    phone,
                    icon: Icons.phone_outlined,
                    onTap: () =>
                        openLink(context, Uri(scheme: 'tel', path: phone)),
                  ),
                ],
              ],
            ),
          ),
          if (gallery.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Heading('Conoce la tienda', size: 20),
            SizedBox(
              height: 170,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: gallery.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, index) {
                  final entry = gallery[index];
                  final source = entry is Map
                      ? entry['img'] ?? entry['image'] ?? entry['url']
                      : entry;
                  return AppImage(
                    source,
                    width: (MediaQuery.sizeOf(context).width - 64).clamp(
                      200,
                      280,
                    ),
                    height: 170,
                    radius: 20,
                  );
                },
              ),
            ),
          ],
          if (ratings.isNotEmpty) ...[
            const SizedBox(height: 16),
            Heading('Opiniones (${ratings.length})', size: 20),
            for (final rate in ratings)
              Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InfoRow(
                      string(rate['user'], 'Cliente'),
                      string(rate['date']),
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (var i = 1; i <= 5; i++)
                          Icon(
                            Icons.star_rounded,
                            size: 20,
                            color: i <= number(rate['star'])
                                ? brandPrimary
                                : brandBorder,
                          ),
                      ],
                    ),
                    if (present(rate['comment']))
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          string(rate['comment']),
                          style: const TextStyle(
                            fontSize: 14,
                            color: muted,
                            height: 1.6,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.icon);
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: brandSoft,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: brandPrimary),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: brandDark,
            ),
          ),
        ),
      ],
    ),
  );
}
