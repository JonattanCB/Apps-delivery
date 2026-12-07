import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class OffersPage extends StatefulWidget {
  const OffersPage({super.key});
  @override
  State<OffersPage> createState() => _OffersPageState();
}

class _OffersPageState extends State<OffersPage> with PageActions {
  List<Json>? offers;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() => perform(() async {
    offers = rows((await app.cart.getOffer())['data']);
  });
  @override
  Widget build(BuildContext context) => AppPage(
    nav: false,
    footer: ActionButton('Cerrar', onPressed: () => Navigator.pop(context)),
    child: offers == null
        ? busy
              ? const Center(child: CircularProgressIndicator())
              : LoadError(error ?? 'No se pudo cargar.', load)
        : ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Heading('Selecciona ofertas de descuento disponibles'),
              for (final offer in offers!)
                Section(
                  child: Row(
                    children: [
                      const Icon(Icons.sell_outlined, color: brandPrimary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              string(offer['code']),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              string(offer['desc']),
                              style: const TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, offer['id']),
                        child: const Text('Aplicar'),
                      ),
                    ],
                  ),
                ),
              if (offers!.isEmpty)
                const EmptyState(
                  '¡Ups! No hay ofertas de descuento disponibles en este momento para esta tienda.',
                  icon: Icons.local_offer_outlined,
                ),
            ],
          ),
  );
}
