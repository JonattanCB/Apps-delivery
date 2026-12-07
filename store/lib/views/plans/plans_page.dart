import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../../app/app_scope.dart';
import '../../controllers/plans_controller.dart';
import '../../models/json.dart';
import '../../models/product.dart';
import '../widgets/ui.dart';

class PlansPage extends StatelessWidget {
  const PlansPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Mi suscripción',
    child: ManagedView(
      create: PlansController.new,
      load: (c) => c.load(),
      builder: (context, c) {
        final app = AppScope.of(context);
        final externalPurchaseAllowed =
            kIsWeb ||
            ![
              TargetPlatform.android,
              TargetPlatform.iOS,
            ].contains(defaultTargetPlatform);
        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (c.current.isNotEmpty)
              Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Plan actual', style: TextStyle(color: muted)),
                    const SizedBox(height: 6),
                    Text(
                      string(c.current['name'], 'Sin plan activo'),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: dark,
                      ),
                    ),
                    Info('Vigente hasta', string(c.current['valid'])),
                    Text(
                      string(c.current['desc']),
                      style: const TextStyle(color: muted),
                    ),
                    for (final feature
                        in c.current['feat'] is List
                            ? c.current['feat'] as List
                            : [])
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.check_circle_outline,
                          color: primary,
                        ),
                        title: Text(string(feature)),
                      ),
                  ],
                ),
              ),
            const Heading(
              'Planes disponibles',
              subtitle:
                  'Consulta el estado y las condiciones de tu suscripción.',
            ),
            if (c.plans.isEmpty)
              const Empty(
                'No hay planes disponibles',
                detail: 'Contacta a soporte para revisar tu suscripción.',
              ),
            for (final plan in c.plans)
              Section(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.name,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: dark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${string(plan.data['currency'], app.currency)}${amount(plan.price)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    Text(
                      string(plan.data['time']),
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 12),
                    Text(plan.description),
                    for (final feature in plan.features)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.check, size: 18, color: primary),
                            const SizedBox(width: 8),
                            Expanded(child: Text(feature)),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    if (externalPurchaseAllowed)
                      OutlinedButton(
                        onPressed: c.busy
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      _RequestPlan(plan: plan, controller: c),
                                ),
                              ),
                        child: const Text('Solicitar este plan'),
                      ),
                  ],
                ),
              ),
            if (externalPurchaseAllowed)
              TextButton.icon(
                onPressed: () => openLink(
                  context,
                  app.config.site('STORE_PORTAL_PATH', 'store/login'),
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Abrir portal de la tienda'),
              ),
          ],
        );
      },
    ),
  );
}

class _RequestPlan extends StatefulWidget {
  const _RequestPlan({required this.plan, required this.controller});
  final StorePlan plan;
  final PlansController controller;
  @override
  State<_RequestPlan> createState() => _RequestPlanState();
}

class _RequestPlanState extends State<_RequestPlan> {
  final reference = TextEditingController();
  int method = 3;
  bool busy = false;
  @override
  void dispose() {
    reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Solicitar plan',
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Heading(widget.plan.name, subtitle: widget.plan.description),
        Text(
          '${string(widget.plan.data['currency'], AppScope.of(context).currency)}${amount(widget.plan.price)}',
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: primary,
          ),
        ),
        const SizedBox(height: 20),
        if (widget.plan.price > 0) ...[
          const Text(
            'La solicitud no realiza cargos ni activa automáticamente la suscripción. El administrador revisará el pago.',
          ),
          const SizedBox(height: 20),
          DropdownButtonFormField<int>(
            initialValue: method,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Método para revisión',
            ),
            items: const [
              DropdownMenuItem(value: 3, child: Text('Transferencia bancaria')),
              DropdownMenuItem(value: 1, child: Text('Efectivo')),
            ],
            onChanged: (v) => setState(() => method = v ?? 3),
          ),
          const SizedBox(height: 16),
          Entry(
            reference,
            'Referencia o notas para el administrador',
            lines: 3,
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  if (!await confirm(
                        context,
                        'Enviar solicitud',
                        '¿Quieres solicitar este plan?',
                        action: 'Solicitar plan',
                      ) ||
                      !context.mounted) {
                    return;
                  }
                  setState(() => busy = true);
                  final ok = await act(
                    context,
                    widget.controller,
                    () => widget.controller.renew(
                      widget.plan,
                      method: widget.plan.price <= 0 ? 0 : method,
                      reference: reference.text.trim(),
                    ),
                    success: 'Solicitud enviada. Consulta el estado actualizado de tu suscripción.',
                  );
                  if (context.mounted) {
                    setState(() => busy = false);
                    if (ok) Navigator.pop(context);
                  }
                },
          child: Text(busy ? 'Enviando…' : 'Enviar solicitud'),
        ),
      ],
    ),
  );
}
