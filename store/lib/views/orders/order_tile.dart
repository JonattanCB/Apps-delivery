import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../../models/store_order.dart';
import '../widgets/ui.dart';

class OrderTile extends StatelessWidget {
  const OrderTile(this.order, {super.key});
  final StoreOrder order;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => go(context, '/detail/${order.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text(
                      'Pedido #${order.id}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    StatusTag(
                      order.label,
                      active: [0, 1].contains(order.status),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                order.customer,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                order.address,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${order.delivery} · ${order.payment}',
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${order.currency}${amount(order.total)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: dark,
                    ),
                  ),
                ],
              ),
              if (present(order.data['order_date']))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Programado: ${order.data['order_date']}',
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
