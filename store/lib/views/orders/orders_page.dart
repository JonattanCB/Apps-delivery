import 'package:flutter/material.dart';

import '../../controllers/orders_controller.dart';
import '../../models/store_order.dart';
import '../widgets/ui.dart';
import 'order_tile.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  int selected = 0;
  int status = -1;
  String search = '';
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Pedidos',
    tab: 1,
    child: ManagedView(
      create: OrdersController.new,
      load: (c) => c.load(),
      poll: true,
      builder: (context, c) {
        final source = [c.current, c.completed, c.cancelled][selected];
        final orders = source
            .where((o) => selected != 0 || status == -1 || o.status == status)
            .where(
              (o) => '${o.id} ${o.customer} ${o.address}'
                  .toLowerCase()
                  .contains(search.toLowerCase()),
            )
            .toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            TextField(
              onChanged: (v) => setState(() => search = v),
              decoration: const InputDecoration(
                hintText: 'Buscar por pedido o cliente',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: selected == i,
                        onSelected: (_) => setState(() => selected = i),
                        label: Text(
                          ['Activos', 'Completados', 'Cancelados'][i],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (selected == 0) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                initialValue: status,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Estado del pedido',
                ),
                items: [
                  const DropdownMenuItem(
                    value: -1,
                    child: Text('Todos los estados'),
                  ),
                  for (final value in [0, 1, 3, 4, 6])
                    DropdownMenuItem(
                      value: value,
                      child: Text(StoreOrder.statuses[value]!),
                    ),
                ],
                onChanged: (value) => setState(() => status = value ?? -1),
              ),
            ],
            const SizedBox(height: 20),
            if (orders.isEmpty)
              Empty(
                search.isEmpty
                    ? 'Sin pedidos en esta sección'
                    : 'No encontramos coincidencias',
                detail: search.isEmpty
                    ? 'Desliza hacia abajo para actualizar.'
                    : 'Prueba con otro nombre o número.',
              ),
            for (final order in orders) OrderTile(order),
          ],
        );
      },
    ),
  );
}
