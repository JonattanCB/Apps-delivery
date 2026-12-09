import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/orders_controller.dart';
import '../../models/json.dart';
import '../../models/delivery_order.dart';
import '../widgets/ui.dart';
import '../widgets/order_summary_widgets.dart';
import '../widgets/delivery_map_layout.dart';
import '../../controllers/navigation_controller.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.id, this.readOnly = false});
  final String id;
  final bool readOnly;
  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final pickup = TextEditingController(),
      delivery = TextEditingController(),
      paid = TextEditingController(),
      note = TextEditingController();
  String method = 'cash', decision = 'repartidor';
  String? collectionOrder;

  @override
  void dispose() {
    for (final c in [pickup, delivery, paid, note]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Screen(
      title: widget.readOnly ? 'Detalle del pedido' : 'Gestionar entrega',
      child: ManagedView<OrderController>(
        create: (app) => OrderController(app, widget.id),
        load: (c) => c.load(silent: c.order != null),
        poll: true,
        refreshable: false,
        builder: (context, c) {
          final o = c.order;
          if (o == null) {
            return const ListViewEmpty('No se encontró el pedido.');
          }
          final u = o.customer, s = o.store;
          if (o.needsCollection && collectionOrder != o.id) {
            collectionOrder = o.id;
            paid.text = amount(o.payable);
          }
          return DeliveryMapLayout(
            order: o,
            autoNavigate: !widget.readOnly && o.active,
            informationBuilder: (context) => [
              Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DeliveryContact(
                      title: 'Recojo',
                      name: o.storeName,
                      address: string(s['address']),
                      phone: string(s['phone']),
                      onNavigate: present(o.json['slat'] ?? s['lat'])
                          ? () =>
                                DeliveryNavigationScope.of(context)
                                    .select(NavigationTarget.pickup)
                          : null,
                    ),
                    const Divider(height: 28),
                    DeliveryContact(
                      title: 'Entrega',
                      name: string(u['name']),
                      address: string(u['address']),
                      phone: string(u['phone']),
                      onNavigate: present(u['lat'])
                          ? () =>
                                DeliveryNavigationScope.of(context)
                                    .select(NavigationTarget.delivery)
                          : null,
                    ),
                    if (present(u['notes'] ?? u['cooking_notes'])) ...[
                      const SizedBox(height: 8),
                      OrderAddress(
                        'Indicaciones',
                        string(u['notes'] ?? u['cooking_notes']),
                        icon: Icons.notes_outlined,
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
                      'Resumen del pedido',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in rows(o.json['items'])) ...[
                      OrderAmount(
                        string(item['item'] ?? item['name']),
                        '${app.currency}${amount(DeliveryOrder.lineTotal(item))}',
                      ),
                      Text(
                        'Cantidad: ${string(item['qty'], string(item['quantity'], '1'))}',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      const SizedBox(height: 4),
                      for (final addon in rows(item['addon']))
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '+ ${string(addon['addon'] ?? addon['name'])}',
                            style: const TextStyle(color: muted),
                          ),
                        ),
                    ],
                    const Divider(),
                    OrderAmount(
                      'Productos',
                      '${app.currency}${amount(o.subtotal)}',
                    ),
                    if (number(u['discount']) > 0)
                      OrderAmount(
                        'Descuento',
                        '−${app.currency}${amount(u['discount'])}',
                      ),
                    OrderAmount(
                      'Envío',
                      '${app.currency}${amount(u['d_charges'])}',
                    ),
                    if (number(u['tax_value']) > 0)
                      OrderAmount(
                        string(u['tax_name'], 'Impuestos'),
                        '${app.currency}${amount(u['tax_value'])}',
                      ),
                    if (number(u['tax_value_2']) > 0)
                      OrderAmount(
                        string(u['tax_name_2'], 'Impuestos adicionales'),
                        '${app.currency}${amount(u['tax_value_2'])}',
                      ),
                    OrderAmount(
                      'Propina',
                      '${app.currency}${amount(u['tip'])}',
                    ),
                    OrderAmount(
                      'Total',
                      '${app.currency}${amount(o.json['total'])}',
                      emphasis: true,
                    ),
                    const Divider(height: 20),
                    OrderAddress(
                      'Método de pago',
                      o.paymentLabel,
                      icon: Icons.payments_outlined,
                    ),
                    OrderAmount(
                      'Debes cobrar',
                      '${app.currency}${amount(o.payable)}',
                      emphasis: true,
                    ),
                  ],
                ),
              ),
              if (!widget.readOnly && o.active) ...[
                if (o.needsPickupOtp)
                  Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Heading(
                          'Validar recojo',
                          subtitle: 'Solicita el código al restaurante al recibir el pedido. Al validarlo, se inicia la entrega.',
                        ),
                        if (o.failedOtpAttempts > 0)
                          _AttemptsLeft(o.failedOtpAttempts),
                        Entry(
                          pickup,
                          'Código de recojo',
                          hint: 'Código de 6 dígitos',
                          type: TextInputType.number,
                        ),
                        FilledButton(
                          onPressed: c.busy
                              ? null
                              : () async {
                                  if (await act(
                                    context,
                                    c,
                                    () => c.pickup(pickup.text),
                                    success:
                                        'Recojo confirmado. Entrega iniciada.',
                                  )) {
                                    pickup.clear();
                                  }
                                },
                          child: const Text(
                            'Confirmar recojo e iniciar entrega',
                          ),
                        ),
                      ],
                    ),
                  ),
                if (o.status == 3 && !truth(o.json['pickup_otp_verified']))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: OutlinedButton(
                      onPressed: c.busy
                          ? null
                          : () async {
                              if (!await confirm(
                                context,
                                'Liberar pedido',
                                'El pedido volverá a estar disponible para otros repartidores.',
                              )) {
                                return;
                              }
                              if (!context.mounted) return;
                              if (await act(context, c, () async {
                                    await app.cache(
                                      await app.api.decline(o.id),
                                    );
                                    app.forgetOrder(o.id);
                                  }, success: 'Pedido liberado.') &&
                                  context.mounted) {
                                go(context, '/home/0', root: true);
                              }
                            },
                      child: const Text('Liberar pedido'),
                    ),
                  ),
                if (o.status == 3)
                  FilledButton(
                    onPressed: c.busy || o.needsPickupOtp
                        ? null
                        : () async {
                            if (await confirm(
                                  context,
                                  'Iniciar entrega',
                                  '¿Ya recogiste el pedido y vas a iniciar el viaje?',
                                ) &&
                                context.mounted) {
                              await act(
                                context,
                                c,
                                c.start,
                                success: 'Entrega iniciada.',
                              );
                            }
                          },
                    child: const Text('Iniciar entrega'),
                  ),
                if (o.status == 4)
                  Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Heading('Completar entrega'),
                        if (o.needsCollection) ...[
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            initialValue: method,
                            decoration: const InputDecoration(
                              labelText: 'Método de cobro recibido',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'cash',
                                child: Text('Efectivo'),
                              ),
                              DropdownMenuItem(
                                value: 'transfer',
                                child: Text('Transferencia'),
                              ),
                              DropdownMenuItem(
                                value: 'card',
                                child: Text('Tarjeta'),
                              ),
                            ],
                            onChanged: (v) =>
                                setState(() => method = v ?? 'cash'),
                          ),
                          const SizedBox(height: 16),
                          Entry(
                            paid,
                            'Monto recibido',
                            type: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            hint: amount(o.payable),
                          ),
                          ValueListenableBuilder<TextEditingValue>(
                            valueListenable: paid,
                            builder: (_, value, _) {
                              final effective = value.text.trim().isEmpty
                                  ? o.payable
                                  : inputAmount(value.text);
                              return Total(
                                'Cambio a devolver',
                                '${app.currency}${amount(o.change(effective))}',
                              );
                            },
                          ),
                          if (o.needsDeliveryOtp && o.failedOtpAttempts > 0)
                            _AttemptsLeft(o.failedOtpAttempts),
                          if (o.needsDeliveryOtp)
                            Entry(
                              delivery,
                              'Código de entrega del cliente',
                              type: TextInputType.number,
                              hint: 'Código de 6 dígitos',
                            ),
                          Entry(note, 'Nota del cobro (opcional)'),
                          if (o.needsCommission)
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue: decision,
                              decoration: const InputDecoration(
                                labelText: 'Responsable de la comisión',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'repartidor',
                                  child: Text('Repartidor'),
                                ),
                                DropdownMenuItem(
                                  value: 'restaurant',
                                  child: Text('Restaurante'),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => decision = v ?? 'repartidor'),
                            ),
                          const SizedBox(height: 16),
                        ],
                        FilledButton(
                          onPressed: c.busy
                              ? null
                              : () async {
                                  final paidValue = paid.text.trim().isEmpty
                                      ? o.payable
                                      : inputAmount(paid.text);
                                  if (o.needsCollection &&
                                      paidValue < o.payable) {
                                    notice(
                                      context,
                                      'El monto recibido debe cubrir el total a cobrar.',
                                    );
                                    return;
                                  }
                                  if (o.needsDeliveryOtp &&
                                      !DeliveryOrder.validOtp(delivery.text)) {
                                    notice(
                                      context,
                                      'Ingresa los seis dígitos del código de entrega.',
                                    );
                                    return;
                                  }
                                  if (!await confirm(
                                    context,
                                    'Completar entrega',
                                    'Confirma que entregaste el pedido y registraste el cobro correspondiente.',
                                  )) {
                                    return;
                                  }
                                  if (!context.mounted) return;
                                  if (await act(
                                        context,
                                        c,
                                        () => c.complete(
                                          method: method,
                                          paid: paidValue,
                                          otp: delivery.text,
                                          note: note.text,
                                          decision: decision,
                                        ),
                                        success: 'Entrega completada.',
                                      ) &&
                                      context.mounted) {
                                    go(context, '/my', root: true);
                                  }
                                },
                          child: const Text('Confirmar entrega'),
                        ),
                      ],
                    ),
                  ),
              ],
              if (o.status == 6)
                Section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Info(
                        'Pedido en revisión',
                        string(
                          o.json['otp_review_reason'],
                          'Solicita ayuda para continuar con este pedido.',
                        ),
                        icon: Icons.info_outline,
                      ),
                      OutlinedButton.icon(
                        onPressed: () => go(context, '/contact'),
                        icon: const Icon(Icons.support_agent),
                        label: const Text('Contactar a soporte'),
                      ),
                    ],
                  ),
                ),
              if (truth(s['chat']) && present(s['whatsapp']))
                OutlinedButton.icon(
                  onPressed: () => openLink(
                    context,
                    app.config.whatsapp(
                      s['whatsapp'],
                      'Hola, soy el repartidor del pedido #${o.id}.',
                    ),
                  ),
                  icon: const Icon(Icons.chat_outlined),
                  label: const Text('Chat con la tienda'),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AttemptsLeft extends StatelessWidget {
  const _AttemptsLeft(this.used);
  final int used;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      used == 1
          ? 'Quedan 2 intentos. Confirma el código antes de continuar.'
          : 'Queda 1 intento antes de que el pedido pase a revisión.',
      style: const TextStyle(color: Color(0xFFFFC478)),
    ),
  );
}

class ListViewEmpty extends StatelessWidget {
  const ListViewEmpty(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => ListView(children: [Empty(message)]);
}
