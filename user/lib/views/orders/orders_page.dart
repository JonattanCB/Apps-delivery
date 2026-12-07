import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key, this.running = false, this.type = 'all'});
  final bool running;
  final String type;
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> with PageActions {
  @override
  void didPopNext() {
    load();
  }

  List<Json>? orders;
  @override
  void initState() {
    super.initState();
    app.orderUpdates.addListener(pushReceived);
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  void pushReceived() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) load();
  }

  Future<void> load() => perform(() async {
    if (!app.storage.authenticated) {
      orders = [];
      return;
    }
    final response = widget.running
        ? await app.orders.runningOrder()
        : await app.orders.my(app.storage.get('user_id'));
    final all = rows(response['data']);
    if (widget.running) await app.cacheOrders(all);
    orders = all
        .where(
          (order) =>
              widget.running ||
              widget.type == 'all' ||
              (widget.type == 'running'
                  ? !['2', '5'].contains(string(order['st']))
                  : ['2', '5'].contains(string(order['st']))),
        )
        .toList();
  });
  Future<void> cancel(Json order) async {
    if (!await confirm(
          context,
          '¿Estás seguro?',
          '¿Quieres cancelar este pedido?',
        ) ||
        !mounted) {
      return;
    }
    await perform(() async {
      final response = await app.orders.cancelOrder(order['id']);
      if (present(response['data']) || present(response['message'])) {
        if (mounted) toast(context, 'Pedido cancelado correctamente.');
        final data = await app.orders.my(app.storage.get('user_id'));
        final all = rows(data['data']);
        orders = all
            .where(
              (o) =>
                  widget.type == 'all' ||
                  (widget.type == 'running'
                      ? !['2', '5'].contains(string(o['st']))
                      : ['2', '5'].contains(string(o['st']))),
            )
            .toList();
      } else if (mounted) {
        toast(context, 'No se pudo cancelar el pedido.');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final running = widget.running || widget.type == 'running';
    return AppPage(
      title: running
          ? 'Pedidos en curso'
          : widget.type == 'history'
          ? 'Historial de pedidos'
          : 'Mis pedidos',
      brandHeader: widget.running,
      child: orders == null
          ? busy
                ? const Center(child: CircularProgressIndicator())
                : LoadError(error ?? 'No se pudieron cargar tus pedidos.', load)
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Heading(
                    running
                        ? 'Pedidos en curso'
                        : widget.type == 'history'
                        ? 'Historial de pedidos'
                        : 'Mis pedidos',
                    subtitle: orders!.isEmpty
                        ? null
                        : running
                        ? 'Sigue el estado de tus órdenes actuales'
                        : 'Consulta el historial de tus compras favoritas',
                  ),
                  if (orders!.isEmpty)
                    EmptyState(
                      running ? 'No hay pedidos activos' : 'Aún no hay pedidos',
                      description: running
                          ? 'No tienes ninguna orden en camino en este momento.'
                          : 'Parece que todavía no has realizado ninguna compra.',
                      icon: running
                          ? Icons.rocket_launch_outlined
                          : Icons.shopping_bag_outlined,
                      action: () => go(context, '/home', root: true),
                    ),
                  for (final order in orders!)
                    widget.running
                        ? Section(
                            onTap: () => go(context, '/detail/${order['id']}'),
                            child: Column(
                              children: [
                                TotalRow(
                                  string(order['store']),
                                  '${order['currency']}${order['total']}',
                                ),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'ID de pedido: #${order['id']}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: muted,
                                    ),
                                  ),
                                ),
                                const Divider(),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        string(order['date']),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: muted,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      orderStatus(order['status']),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: brandPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        : Section(
                            padding: EdgeInsets.zero,
                            child: ExpansionTile(
                              shape: const Border(),
                              title: Text(
                                string(
                                  object(order['store_data'])['name'],
                                  string(order['store']),
                                ),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Pedido #${order['id']} · ${order['date']}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              leading: AppImage(
                                object(order['store_data'])['img'],
                                width: 48,
                                height: 48,
                                radius: 12,
                              ),
                              trailing: Text(
                                '${order['currency']}${order['total']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: brandPrimary,
                                ),
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    children: [
                                      for (final item in rows(order['items']))
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 7,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              TotalRow(
                                                '${item['type'] ?? ''} ${item['item']} ×${item['qty']}',
                                                '${order['currency']}${amount(number(item['price']) * number(item['qty']))}',
                                              ),
                                              for (final addon in rows(
                                                item['addon'],
                                              ))
                                                Text(
                                                  '+ ${addon['addon']} (${order['currency']}${addon['price']})',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: muted,
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      TotalRow(
                                        'Envío',
                                        '${order['currency']}${object(order['user'])['d_charges'] ?? 0}',
                                      ),
                                      if (number(
                                            object(order['user'])['tax_value'],
                                          ) >
                                          0)
                                        TotalRow(
                                          string(
                                            object(order['user'])['tax_name'],
                                          ),
                                          '${order['currency']}${object(order['user'])['tax_value']}',
                                        ),
                                      TotalRow(
                                        'Total',
                                        '${order['currency']}${object(order['user'])['total'] ?? order['total']}',
                                        total: true,
                                      ),
                                      const SizedBox(height: 16),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        spacing: 10,
                                        children: [
                                          if ([
                                            '0',
                                            '1',
                                            '3',
                                          ].contains(string(order['st'])))
                                            OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                minimumSize:
                                                    const Size.fromHeight(52),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 14,
                                                    ),
                                              ),
                                              onPressed: busy
                                                  ? null
                                                  : () => cancel(order),
                                              child: const Text(
                                                'Cancelar',
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                            ),
                                          if ([
                                            '0',
                                            '1',
                                            '3',
                                            '4',
                                          ].contains(string(order['st'])))
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                minimumSize:
                                                    const Size.fromHeight(52),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 14,
                                                    ),
                                              ),
                                              onPressed: () => go(
                                                context,
                                                '/detail/${order['id']}',
                                              ),
                                              child: const Text(
                                                'Seguir pedido',
                                              ),
                                            ),
                                          if (string(order['st']) == '5' &&
                                              string(order['hasRating']) == '0')
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                minimumSize:
                                                    const Size.fromHeight(52),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 16,
                                                      vertical: 14,
                                                    ),
                                              ),
                                              onPressed: () async {
                                                await Navigator.pushNamed(
                                                  context,
                                                  '/rate/${order['id']}',
                                                );
                                                if (mounted) load();
                                              },
                                              child: const Text('Calificar'),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                ],
              ),
            ),
    );
  }

  @override
  void dispose() {
    app.orderUpdates.removeListener(pushReceived);
    super.dispose();
  }
}
