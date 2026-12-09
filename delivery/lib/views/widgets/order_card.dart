import 'package:flutter/material.dart';

import '../../models/delivery_order.dart';
import '../../models/json.dart';
import 'ui.dart';
import 'order_summary_widgets.dart';

class OrderCard extends StatelessWidget {
  const OrderCard(
    this.order, {
    super.key,
    this.onAccept,
    this.onDecline,
    this.busy = false,
  });
  final DeliveryOrder order;
  final VoidCallback? onAccept, onDecline;
  final bool busy;
  @override
  Widget build(BuildContext context) => Section(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          order.storeName,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Pedido #${order.id} · ${order.statusLabel}',
          style: const TextStyle(color: primary, fontWeight: FontWeight.w600),
        ),
        if (present(order.json['date']))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              string(order.json['date']),
              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ),
        if (order.scheduledFor.isNotEmpty)
          OrderAddress(
            'Programado para',
            order.scheduledFor,
            icon: Icons.schedule_outlined,
          ),
        const Divider(height: 20),
        OrderAddress(
          'Recojo',
          string(order.store['address'], 'Dirección de la tienda'),
          icon: Icons.store_outlined,
        ),
        OrderAddress(
          'Entrega',
          string(order.customer['address'], 'Dirección del cliente'),
          icon: Icons.location_on_outlined,
        ),
        OrderAmount(
          'Total del pedido',
          '${string(order.json['currency'], 'S/ ')}${amount(order.json['total'])}',
        ),
        if (order.status == 1) ...[
          OrderAddress(
            'Pago',
            order.paymentLabel,
            icon: Icons.payments_outlined,
          ),
          if (order.cashCredit > 0)
            OrderAmount(
              'Crédito que se descontará',
              '${string(order.json['currency'], 'S/ ')}${amount(order.cashCredit)}',
            ),
        ],
        if (order.status == 1 && onAccept != null) ...[
          const SizedBox(height: 8),
          FilledButton(
            onPressed: busy ? null : onAccept,
            child: const Text('Aceptar pedido'),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: busy ? null : onDecline,
                  child: const Text(
                    'Omitir por ahora',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => go(context, '/order-detail/${order.id}'),
                  child: const Text('Ver detalle', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ] else ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => go(
              context,
              order.active
                  ? '/detail/${order.id}'
                  : '/order-detail/${order.id}',
            ),
            child: Text(order.active ? 'Gestionar entrega' : 'Ver detalle'),
          ),
        ],
      ],
    ),
  );
}
