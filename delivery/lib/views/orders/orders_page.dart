import 'package:flutter/material.dart';

import '../../controllers/orders_controller.dart';
import '../widgets/ui.dart';
import '../widgets/order_card.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  bool history = false;
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Mis pedidos',
    tab: 1,
    child: ManagedView<OrdersController>(
      create: OrdersController.new,
      load: (c) => c.load(silent: c.orders != null),
      poll: true,
      builder: (context, c) {
        final orders = (c.orders ?? [])
            .where((o) => history ? !o.active : o.active)
            .toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const PageIntro('Mis pedidos', 'Cada entrega, en un solo lugar.'),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('En curso')),
                    selected: !history,
                    labelStyle: filterLabel(!history),
                    onSelected: (_) => setState(() => history = false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Historial')),
                    selected: history,
                    labelStyle: filterLabel(history),
                    onSelected: (_) => setState(() => history = true),
                  ),
                ),
              ],
            ),
            if (orders.isEmpty)
              Empty(
                history
                    ? 'Aún no tienes entregas en el historial'
                    : 'No tienes entregas en curso',
                subtitle: history
                    ? 'Aquí verás tus entregas completadas.'
                    : 'Las entregas que aceptes aparecerán aquí.',
                icon: Icons.delivery_dining_outlined,
              ),
            for (final order in orders) OrderCard(order),
          ],
        );
      },
    ),
  );
}
