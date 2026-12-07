import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/orders_controller.dart';
import '../../models/json.dart';
import '../orders/order_tile.dart';
import '../widgets/ui.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Panel de tienda',
    tab: 0,
    child: ManagedView(
      create: OrdersController.new,
      load: (c) => c.load(),
      poll: true,
      builder: (context, c) {
        final app = AppScope.of(context);
        final pending = c.current.where((o) => o.status == 0).toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          app.open
                              ? 'Tu tienda está abierta'
                              : 'Tu tienda está cerrada',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: dark,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: app.open,
                        onChanged: c.busy
                            ? null
                            : (value) async {
                                if (await confirm(
                                      context,
                                      value ? 'Abrir tienda' : 'Cerrar tienda',
                                      value
                                          ? 'Tu tienda volverá a recibir pedidos.'
                                          : '¿Quieres dejar de recibir pedidos nuevos?',
                                      action: value
                                          ? 'Abrir tienda'
                                          : 'Cerrar tienda',
                                    ) &&
                                    context.mounted) {
                                  await act(
                                    context,
                                    c,
                                    () => app.setOpen(value),
                                  );
                                }
                              },
                      ),
                    ],
                  ),
                  Text(
                    app.open
                        ? 'Revisa tus pedidos y mantén el catálogo al día.'
                        : 'Puedes seguir gestionando el catálogo y los pedidos existentes.',
                    style: const TextStyle(color: muted, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _Metric(
                          'Pedidos totales',
                          string(c.overview['total'], '0'),
                        ),
                      ),
                      Expanded(
                        child: _Metric(
                          'Completados',
                          string(c.overview['complete'], '0'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const _QuickActions(),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Por confirmar (${pending.length})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: dark,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => go(context, '/my'),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (pending.isEmpty)
              const Empty(
                'No hay pedidos nuevos',
                detail: 'Los pedidos aparecerán aquí cuando lleguen.',
                icon: Icons.receipt_long_outlined,
              ),
            for (final order in pending.take(8)) OrderTile(order),
            if (c.current.any((o) => o.status != 0)) ...[
              const Heading('En preparación y reparto'),
              for (final order in c.current.where((o) => o.status != 0).take(4))
                OrderTile(order),
            ],
          ],
        );
      },
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        value,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: dark,
        ),
      ),
      Text(label, style: const TextStyle(fontSize: 12, color: muted)),
    ],
  );
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();
  static const destinations = [
    (Icons.restaurant_menu, 'Productos', '/item'),
    (Icons.category_outlined, 'Categorías', '/category'),
    (Icons.schedule, 'Horarios', '/schedule'),
    (Icons.card_membership, 'Mi plan', '/plan'),
  ];
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns =
          constraints.maxWidth >= 600 &&
              MediaQuery.textScalerOf(context).scale(14) <= 18
          ? 4
          : 2;
      return Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: border),
        ),
        child: Column(
          children: [
            for (var row = 0; row < destinations.length ~/ columns; row++) ...[
              if (row > 0) const Divider(height: 1, color: border),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0)
                        const VerticalDivider(width: 1, color: border),
                      Expanded(
                        child: Builder(
                          builder: (context) {
                            final destination =
                                destinations[row * columns + column];
                            return TextButton(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 52),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                shape: const RoundedRectangleBorder(),
                              ),
                              onPressed: () => go(context, destination.$3),
                              child: Row(
                                children: [
                                  Icon(destination.$1, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      destination.$2,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}
