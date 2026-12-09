import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/orders_controller.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';
import '../widgets/order_card.dart';
import '../widgets/coverage_map.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.type = 0});
  final int type;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Screen(
      title: app.config.name,
      tab: 0,
      child: ManagedView<OrdersController>(
        create: (app) => OrdersController(app)..type = type,
        load: (c) => c.load(home: true, silent: c.orders != null),
        poll: true,
        builder: (context, c) => ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _HeroHeader(
              name: string(app.user['name'], 'repartidor'),
              online: app.online,
            ),
            if (app.locationError != null && app.online) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF352819),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF725534)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_off_rounded,
                      color: Color(0xFFFFBE68),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ubicación no actualizada',
                            style: TextStyle(
                              color: Color(0xFFFFCA82),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            app.locationError!,
                            style: const TextStyle(
                              color: ink,
                              fontSize: 11.5,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!app.online) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: border),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.power_settings_new_rounded,
                      color: primary,
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pulsa Desconectado en la cabecera para conectarte y recibir pedidos en tu zona.',
                        style: TextStyle(
                          color: ink,
                          fontSize: 12,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            _BalanceSummary(
              earnings: '${app.currency}${amount(app.summary['month_earn'])}',
              credit: '${app.currency}${amount(app.summary['current_credit'])}',
              completed: '${app.summary['month'] ?? 0}',
              usable: app.creditUsable,
            ),
            const SizedBox(height: 12),
            Section(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _OrderMetric(
                      'Pedidos disponibles',
                      '${c.orders?.where((order) => order.status == 1).length ?? 0}',
                      Icons.receipt_long_outlined,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _OrderMetric(
                      'Entregas activas',
                      '${c.orders?.where((order) => order.active).length ?? 0}',
                      Icons.two_wheeler_outlined,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final filter in const [
                  (0, 'Inmediatos'),
                  (1, 'Programados'),
                ])
                  ChoiceChip(
                    label: Text(filter.$2),
                    selected: c.type == filter.$1,
                    labelStyle: filterLabel(c.type == filter.$1),
                    onSelected: c.busy
                        ? null
                        : (_) {
                            c.type = filter.$1;
                            c.load(home: true);
                          },
                  ),
              ],
            ),
            const Heading('Pedidos en tu zona'),
            if (c.orders?.isEmpty ?? true) CoverageMap(c.locations),
            if (c.orders?.isEmpty ?? true)
              Empty(
                app.online && !app.creditUsable
                    ? 'Crédito insuficiente para nuevos pedidos'
                    : 'Sin pedidos disponibles',
                subtitle: app.online && !app.creditUsable
                    ? 'Revisa tu saldo y tus depósitos en la billetera.'
                    : 'Los nuevos pedidos aparecerán aquí. Puedes actualizar deslizando hacia abajo.',
                icon: Icons.delivery_dining_outlined,
              ),
            for (final order in c.orders ?? [])
              OrderCard(
                order,
                busy: c.busy,
                onAccept: () async {
                  if (!await confirm(
                    context,
                    'Aceptar pedido',
                    order.cashCredit > 0
                        ? 'Al aceptar se descontarán ${app.currency}${amount(order.cashCredit)} de tu crédito. ¿Confirmas el recojo y la entrega?'
                        : '¿Confirmas que vas a recoger y entregar este pedido?',
                  )) {
                    return;
                  }
                  if (!context.mounted) return;
                  await act(context, c, () async {
                    final assigned = await c.accept(order);
                    if (context.mounted) go(context, '/detail/${assigned.id}');
                  });
                },
                onDecline: () async {
                  if (!await confirm(
                    context,
                    order.status == 1 ? 'Omitir pedido' : 'Liberar pedido',
                    order.status == 1
                        ? 'Se ocultará de esta vista hasta la próxima actualización. No se asignará a tu cuenta.'
                        : 'El pedido quedará disponible para otros repartidores.',
                  )) {
                    return;
                  }
                  if (!context.mounted) return;
                  if (await act(
                    context,
                    c,
                    () => c.decline(order),
                    success: order.status == 1
                        ? 'Pedido omitido.'
                        : 'Pedido liberado.',
                  )) {
                    if (order.status != 1) {
                      c.load(home: true);
                    }
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.name, required this.online});
  final String name;
  final bool online;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: soft,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Image.asset(
              'assets/brand/altoke-repartidor.png',
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¡Hola, $name!',
                  style: const TextStyle(
                    color: ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  online
                      ? 'Listo para recibir pedidos en tu zona'
                      : 'Tu jornada empieza cuando tú decidas',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceSummary extends StatelessWidget {
  const _BalanceSummary({
    required this.earnings,
    required this.credit,
    required this.completed,
    required this.usable,
  });
  final String earnings, credit, completed;
  final bool usable;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF252C19),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: Color(0xFF45502D)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Ganancias de este mes',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Ver billetera',
                onPressed: () => go(context, '/earn'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
          Text(
            earnings,
            style: const TextStyle(
              color: lime,
              fontSize: 32,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$completed entregas completadas este mes',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: Color(0xFF475031)),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Text(
                'Crédito disponible: $credit',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: lime,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                onPressed: () => go(context, '/earn'),
                child: Text(
                  usable ? 'Activo' : 'Recargar',
                  style: const TextStyle(
                    decoration: TextDecoration.underline,
                    decorationColor: lime,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _OrderMetric extends StatelessWidget {
  const _OrderMetric(this.label, this.value, this.icon);
  final String label, value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 20, color: primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      Text(
        label,
        style: const TextStyle(fontSize: 12, color: muted, height: 1.4),
      ),
    ],
  );
}
