import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/orders_controller.dart';
import '../../controllers/couriers_controller.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.id});
  final String id;
  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Pedido #${widget.id}',
    child: ManagedView(
      create: OrdersController.new,
      load: (c) => c.load(),
      poll: true,
      builder: (context, c) {
        final o = c.find(widget.id);
        if (o == null) {
          return ListView(
            children: const [
              Empty(
                'No encontramos el pedido',
                detail: 'Vuelve a tus pedidos y actualiza la lista.',
              ),
            ],
          );
        }
        final app = AppScope.of(context);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                StatusTag(o.label, active: !o.terminal),
                Text(
                  '${o.currency}${amount(o.total)}',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: dark,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          o.customer,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: dark,
                          ),
                        ),
                      ),
                      if (present(o.phone)) ...[
                        const SizedBox(width: 8),
                        IconButton.outlined(
                          tooltip: 'Llamar al cliente',
                          style: IconButton.styleFrom(foregroundColor: primary),
                          onPressed: () => openLink(
                            context,
                            Uri(scheme: 'tel', path: o.phone),
                          ),
                          icon: const Icon(Icons.phone_outlined, size: 20),
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (present(o.address)) ...[
                    const SizedBox(height: 8),
                    _OrderFact(
                      Icons.location_on_outlined,
                      'Dirección',
                      o.address,
                    ),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: border),
                  ),
                  _OrderFact(
                    Icons.local_shipping_outlined,
                    'Entrega',
                    o.delivery,
                  ),
                  const SizedBox(height: 10),
                  _OrderFact(Icons.payments_outlined, 'Pago', o.payment),
                  if (o.gatewayStatus.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _OrderFact(
                      Icons.credit_card,
                      'Estado del pago',
                      o.gatewayStatus,
                    ),
                  ],
                  if (present(o.data['payment_reference'])) ...[
                    const SizedBox(height: 10),
                    _OrderFact(
                      Icons.receipt_outlined,
                      'Referencia de pago',
                      string(o.data['payment_reference']),
                    ),
                  ],
                  const SizedBox(height: 10),
                  _OrderFact(
                    Icons.event_outlined,
                    'Fecha',
                    '${string(o.data['date'])} ${string(o.data['time'])}'
                        .trim(),
                  ),
                  if (present(o.data['order_date'])) ...[
                    const SizedBox(height: 10),
                    _OrderFact(
                      Icons.schedule,
                      'Programado',
                      string(o.data['order_date']),
                    ),
                  ],
                  if (present(o.data['notes'])) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: border),
                    ),
                    _OrderFact(
                      Icons.notes_outlined,
                      'Notas',
                      string(o.data['notes']),
                    ),
                  ],
                ],
              ),
            ),
            Section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Productos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: dark,
                    ),
                  ),
                  if (o.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No hay productos detallados para este pedido.',
                        style: TextStyle(color: muted),
                      ),
                    ),
                  for (final item in o.items) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _OrderAmount(
                            string(item['name'], string(item['item'])),
                            '${o.currency}${amount(item['price'] == null ? item['total'] : number(item['price']) * number(item['qty'] ?? item['quantity'] ?? 1))}',
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Cantidad: ${string(item['qty'], string(item['quantity'], '1'))}${present(item['unit'] ?? item['type']) ? ' · ${string(item['unit'], string(item['type']))}' : ''}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: muted,
                              height: 1.4,
                            ),
                          ),
                          for (final extra in rows(
                            item['addon'] ?? item['addons'],
                          ))
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: _OrderAmount(
                                '+ ${string(extra['name'], string(extra['addon']))} × ${string(extra['qty'], '1')}',
                                '${o.currency}${amount(number(extra['charged_price'] ?? extra['price']) * number(extra['qty'] ?? 1))}',
                                secondary: true,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: border),
                  ],
                  const SizedBox(height: 14),
                  _OrderAmount(
                    'Total del pedido',
                    '${o.currency}${amount(o.total)}',
                    total: true,
                  ),
                  if (present(o.data['payable'])) ...[
                    if (number(o.data['ecash']) > 0)
                      _OrderAmount(
                        'eCash aplicado',
                        '${o.currency}${amount(o.data['ecash'])}',
                      ),
                    const SizedBox(height: 10),
                    _OrderAmount(
                      number(o.data['pay']) == 1 && !o.terminal
                          ? 'Importe por cobrar'
                          : 'Importe del pago',
                      '${o.currency}${amount(o.data['payable'])}',
                    ),
                  ],
                ],
              ),
            ),
            if (o.status == 6)
              Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Heading('Pedido en revisión'),
                    Text(
                      string(
                        o.data['otp_review_reason'],
                        'Contacta a soporte para continuar.',
                      ),
                    ),
                    TextButton(
                      onPressed: () => go(context, '/contact'),
                      child: const Text('Contactar a soporte'),
                    ),
                  ],
                ),
              ),
            if (o.status == 0) ...[
              FilledButton(
                onPressed: c.busy
                    ? null
                    : () async {
                        if (await confirm(
                              context,
                              'Confirmar pedido',
                              '¿Confirmas que tu tienda atenderá este pedido?',
                              action: 'Confirmar pedido',
                            ) &&
                            context.mounted) {
                          await act(
                            context,
                            c,
                            () => c.process(o, 1),
                            success: 'Pedido confirmado.',
                          );
                        }
                      },
                child: const Text('Confirmar pedido'),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: c.busy
                    ? null
                    : () async {
                        if (await confirm(
                              context,
                              'Cancelar pedido',
                              'El cliente verá el pedido como cancelado.',
                              action: 'Cancelar pedido',
                            ) &&
                            context.mounted) {
                          await act(
                            context,
                            c,
                            () => c.process(o, 2),
                            success: 'Pedido cancelado.',
                          );
                        }
                      },
                child: const Text('Cancelar pedido'),
              ),
            ],
            if (o.status == 1 &&
                number(app.user['delivery_by']) == 1 &&
                number(o.data['otp']) == 1)
              FilledButton.icon(
                onPressed: () => go(context, '/dboy/${o.id}'),
                icon: const Icon(Icons.delivery_dining),
                label: const Text('Asignar repartidor'),
              ),
            if (o.canCompletePickup)
              FilledButton.icon(
                onPressed: c.busy
                    ? null
                    : () async {
                        if (await confirm(
                              context,
                              'Entregar en tienda',
                              '¿El cliente ya recogió el pedido #${o.id}?',
                              action: 'Confirmar entrega',
                            ) &&
                            context.mounted) {
                          await act(
                            context,
                            c,
                            () => c.process(o, 5),
                            success: 'Pedido entregado en tienda.',
                          );
                        }
                      },
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Entregar en tienda'),
              ),
            if (o.showPickupCode)
              Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Heading(
                      'Código de recojo',
                      subtitle: 'Muéstralo al repartidor cuando llegue. Él debe ingresarlo en su app antes de retirar el pedido.',
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      o.pickupCode,
                      style: const TextStyle(
                        color: primary,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 8,
                      ),
                    ),
                  ],
                ),
              ),
            if (o.cashDelivery && o.pickupVerified)
              const Section(
                child: Text(
                  'Recojo verificado. La entrega y el cobro final se confirman desde la app del repartidor.',
                  style: TextStyle(color: primary, fontWeight: FontWeight.w600),
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => openLink(
                context,
                app.config
                    .storePortalPage('orderView')
                    .replace(queryParameters: {'id': o.id}),
              ),
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('Ver comprobante en la web'),
            ),
          ],
        );
      },
    ),
  );
}

class _OrderFact extends StatelessWidget {
  const _OrderFact(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(icon, size: 18, color: muted),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$label: ',
                style: const TextStyle(color: muted),
              ),
              TextSpan(
                text: value.trim().isEmpty ? '—' : value,
                style: const TextStyle(
                  color: dark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
      ),
    ],
  );
}

class _OrderAmount extends StatelessWidget {
  const _OrderAmount(
    this.label,
    this.value, {
    this.total = false,
    this.secondary = false,
  });
  final String label, value;
  final bool total, secondary;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: total ? 1 : 3,
        child: Text(
          label,
          style: TextStyle(
            fontSize: total
                ? 16
                : secondary
                ? 13
                : 15,
            color: secondary ? muted : dark,
            fontWeight: secondary ? FontWeight.w400 : FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        flex: total ? 1 : 2,
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(
            fontSize: total
                ? 19
                : secondary
                ? 13
                : 15,
            fontWeight: total ? FontWeight.w800 : FontWeight.w600,
            color: total
                ? primary
                : secondary
                ? muted
                : dark,
          ),
        ),
      ),
    ],
  );
}

class CourierPage extends StatefulWidget {
  const CourierPage({super.key, required this.id});
  final String id;
  @override
  State<CourierPage> createState() => _CourierPageState();
}

class _CourierPageState extends State<CourierPage> {
  String? selected;
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Asignar repartidor',
    child: ManagedView(
      create: (app) => CouriersController(app, widget.id),
      load: (c) => c.load(),
      builder: (context, c) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Heading(
            '¿Quién hará la entrega?',
            subtitle: 'Selecciona un repartidor asignado a tu tienda.',
          ),
          if (c.couriers.isEmpty)
            const Empty(
              'No hay repartidores disponibles',
              detail: 'Revisa las asignaciones con el administrador.',
            ),
          for (final d in c.couriers)
            ListTile(
              leading: Icon(
                selected == string(d['id'])
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: primary,
              ),
              title: Text(string(d['name'])),
              subtitle: Text(string(d['phone'])),
              onTap: c.busy
                  ? null
                  : () => setState(() => selected = string(d['id'])),
            ),
          if (selected != null)
            FilledButton(
              onPressed: c.busy
                  ? null
                  : () async {
                      if (!await confirm(
                            context,
                            'Asignar pedido',
                            '¿Quieres asignar este repartidor al pedido?',
                            action: 'Asignar',
                          ) ||
                          !context.mounted) {
                        return;
                      }
                      final ok = await act(
                        context,
                        c,
                        () => c.assign(selected!),
                        success: 'Repartidor asignado.',
                      );
                      if (ok && context.mounted) Navigator.pop(context);
                    },
              child: const Text('Asignar pedido'),
            ),
        ],
      ),
    ),
  );
}
