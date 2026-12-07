import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/wallet_controller.dart';
import '../../models/json.dart';
import '../../services/openpay.dart';
import '../../services/photo_service.dart';
import '../widgets/ui.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});
  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  final amountInput = TextEditingController(),
      holder = TextEditingController(),
      card = TextEditingController(),
      month = TextEditingController(),
      year = TextEditingController(),
      cvv = TextEditingController();
  String method = 'bank_account';
  bool recharge = false, pendingOnly = false;
  OpenpayController? gateway;
  @override
  void dispose() {
    gateway?.dispose();
    for (final c in [amountInput, holder, card, month, year, cvv]) {
      c.dispose();
    }
    super.dispose();
  }

  void setupGateway(Json data) {
    if (gateway != null) return;
    final app = AppScope.read(context), config = object(data['openpay']);
    gateway = OpenpayController(app.config, {
      'openpay_merchant_id': config['merchant_id'],
      'openpay_public_key': config['public_key'],
      'openpay_sandbox': config['sandbox'],
    });
    unawaited(
      gateway!.initialize().catchError((_) {
        if (mounted) {
          notice(context, 'No se pudo cargar el servicio de tarjetas.');
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Screen(
      title: 'Billetera',
      tab: 2,
      child: ManagedView<WalletController>(
        create: WalletController.new,
        load: (c) => c.load(),
        builder: (context, c) {
          final data = c.data ?? {};
          final movements = rows(
            pendingOnly
                ? data['pending_commission_details']
                : data['recent_movements'],
          );
          return ListView(
            padding: const EdgeInsets.all(20),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const PageIntro(
                'Mi billetera',
                'Controla tus ganancias y el crédito para repartir.',
              ),
              HeroCard(
                'Crédito disponible',
                '${app.currency}${amount(data['current_credit'])}',
                badge: 'MI CRÉDITO',
                badgeIcon: Icons.account_balance_wallet_rounded,
                icon: Icons.savings_outlined,
                subtitle: truth(data['credit_usable'])
                    ? 'Crédito activo para aceptar pedidos'
                    : 'Revisa tu crédito para seguir repartiendo',
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: MetricTile(
                      'Ganancia del mes',
                      '${app.currency}${amount(data['month_earn'])}',
                      Icons.trending_up_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MetricTile(
                      'Ganancia total',
                      '${app.currency}${amount(data['total_earn'])}',
                      Icons.savings_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => setState(() => recharge = !recharge),
                icon: Icon(
                  recharge ? Icons.close_rounded : Icons.add_circle_outline,
                ),
                label: Text(recharge ? 'Cerrar recarga' : 'Recargar crédito'),
              ),
              if (recharge)
                Section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Heading(
                        'Recargar crédito',
                        subtitle:
                            'Máximo disponible: ${app.currency}${amount(data['max_recharge'])}',
                      ),
                      Entry(
                        amountInput,
                        'Monto de recarga',
                        type: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: method,
                        decoration: const InputDecoration(
                          labelText: 'Método de pago',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'bank_account',
                            child: Text('Transferencia SPEI'),
                          ),
                          DropdownMenuItem(
                            value: 'store',
                            child: Text('QR / Paynet'),
                          ),
                          DropdownMenuItem(
                            value: 'card',
                            child: Text('Tarjeta'),
                          ),
                        ],
                        onChanged: (v) {
                          setState(() => method = v ?? 'bank_account');
                          if (method == 'card') {
                            setupGateway(data);
                            setState(() {});
                          }
                        },
                      ),
                      const SizedBox(height: 20),
                      if (method == 'card') ...[
                        Entry(holder, 'Titular de la tarjeta'),
                        Entry(
                          card,
                          'Número de tarjeta',
                          type: TextInputType.number,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: Entry(
                                month,
                                'Mes',
                                type: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Entry(
                                year,
                                'Año',
                                type: TextInputType.number,
                              ),
                            ),
                          ],
                        ),
                        Entry(
                          cvv,
                          'CVV',
                          secret: true,
                          type: TextInputType.number,
                        ),
                        if (gateway != null) gateway!.view,
                      ],
                      FilledButton(
                        onPressed: c.busy
                            ? null
                            : () async {
                                if (!await confirm(
                                  context,
                                  'Generar recarga',
                                  'Se generará un pago por ${app.currency}${amount(inputAmount(amountInput.text))} con el método seleccionado.',
                                )) {
                                  return;
                                }
                                if (!context.mounted) return;
                                await act(context, c, () async {
                                  Json token = {};
                                  if (method == 'card') {
                                    setupGateway(data);
                                    token = await gateway!.tokenize({
                                      'holder_name': holder.text.trim(),
                                      'card_number': card.text.replaceAll(
                                        RegExp(r'\D'),
                                        '',
                                      ),
                                      'expiration_month': month.text.padLeft(
                                        2,
                                        '0',
                                      ),
                                      'expiration_year': year.text.length > 2
                                          ? year.text.substring(
                                              year.text.length - 2,
                                            )
                                          : year.text,
                                      'cvv2': cvv.text,
                                    });
                                  }
                                  await c.create(
                                    inputAmount(amountInput.text),
                                    method,
                                    token: token,
                                  );
                                  cvv.clear();
                                  card.clear();
                                }, success: 'Recarga generada.');
                              },
                        child: const Text('Generar pago seguro'),
                      ),
                    ],
                  ),
                ),
              if (c.payment != null) paymentCard(context, c, c.payment!),
              if (rows(data['credit_payments']).isNotEmpty) ...[
                const Heading('Recargas recientes'),
                for (final payment in rows(data['credit_payments']))
                  paymentCard(context, c, payment),
              ],
              const Heading('Movimientos de crédito'),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Todos'),
                    selected: !pendingOnly,
                    labelStyle: filterLabel(!pendingOnly),
                    onSelected: (_) => setState(() => pendingOnly = false),
                  ),
                  ChoiceChip(
                    label: Text(
                      'Pendientes (${data['pending_commission_orders'] ?? 0})',
                    ),
                    selected: pendingOnly,
                    labelStyle: filterLabel(pendingOnly),
                    onSelected: (_) => setState(() => pendingOnly = true),
                  ),
                ],
              ),
              if (data['deposit_account'] is Map)
                Section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Heading('Datos para depósito'),
                      for (final entry in object(
                        data['deposit_account'],
                      ).entries)
                        if (present(entry.value))
                          Info(depositLabel(entry.key), string(entry.value)),
                    ],
                  ),
                ),
              if (movements.isEmpty)
                const Empty('No hay movimientos para mostrar'),
              for (final movement in movements)
                Section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Info(
                        string(movement['store'], 'Movimiento de crédito'),
                        string(movement['motivo']),
                        icon: Icons.swap_horiz,
                      ),
                      Total(
                        'Monto',
                        '${app.currency}${amount(movement['pending_amount'] ?? movement['total'])}',
                      ),
                      if (present(movement['credit_status_label']))
                        Text(
                          string(movement['credit_status_label']),
                          style: const TextStyle(color: primary),
                        ),
                      if (present(movement['order_id']))
                        TextButton(
                          onPressed: () => go(
                            context,
                            '/order-detail/${movement['order_id']}',
                          ),
                          child: const Text('Ver pedido'),
                        ),
                      if (movement['pending_type'] == 'deposito' &&
                          movement['estado_liquidacion'] != 'registrada')
                        OutlinedButton.icon(
                          onPressed: c.busy
                              ? null
                              : () async {
                                  try {
                                    final file = await PhotoService.choose(
                                      context,
                                    );
                                    if (file == null || !context.mounted) {
                                      return;
                                    }
                                    if (!await confirm(
                                      context,
                                      'Reportar depósito',
                                      'Se enviará el comprobante para que administración lo valide.',
                                    )) {
                                      return;
                                    }
                                    if (!context.mounted) return;
                                    if (await act(
                                      context,
                                      c,
                                      () async {
                                        await c.report(
                                          string(movement['order_id']),
                                          await file.readAsBytes(),
                                          file.name,
                                        );
                                      },
                                      success:
                                          'Depósito reportado para revisión.',
                                    )) {
                                      c.load();
                                    }
                                  } catch (e) {
                                    if (context.mounted) notice(context, e);
                                  }
                                },
                          icon: const Icon(Icons.upload_file_outlined),
                          label: const Text('Subir comprobante'),
                        ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget paymentCard(BuildContext context, WalletController c, Json payment) {
    final app = AppScope.read(context);
    return Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            truth(payment['credited'])
                ? 'Recarga acreditada'
                : 'Recarga pendiente',
            style: const TextStyle(
              color: primary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          if (present(payment['amount']))
            Total('Monto', '${app.currency}${amount(payment['amount'])}'),
          for (final field in [
            ('CLABE', payment['clabe']),
            ('Referencia', payment['reference']),
            ('Banco', payment['bank']),
            ('Estado', payment['status']),
          ])
            if (present(field.$2))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SelectableText('${field.$1}: ${field.$2}'),
              ),
          if (present(payment['qr_image']) && !truth(payment['credited']))
            Image.network(
              app.config.asset(payment['qr_image']),
              height: 180,
              errorBuilder: (_, _, _) =>
                  const Text('Abre la ficha para ver el código de pago.'),
            ),
          if (present(payment['redirect_url'] ?? payment['barcode_url']))
            OutlinedButton(
              onPressed: () => openLink(
                context,
                Uri.parse(
                  string(payment['redirect_url'] ?? payment['barcode_url']),
                ),
              ),
              child: const Text('Abrir ficha de pago'),
            ),
          const SizedBox(height: 10),
          if (!truth(payment['credited']))
            FilledButton(
              onPressed: c.busy
                  ? null
                  : () => act(
                      context,
                      c,
                      () => c.verify(payment),
                      success: 'Estado de pago actualizado.',
                    ),
              child: const Text('Verificar pago'),
            ),
        ],
      ),
    );
  }

  String depositLabel(String key) =>
      const {
        'bank': 'Banco',
        'banco': 'Banco',
        'account': 'Cuenta',
        'cuenta': 'Cuenta',
        'clabe': 'CLABE',
        'holder': 'Titular',
        'titular': 'Titular',
        'instructions': 'Indicaciones',
        'reference': 'Referencia',
      }[key] ??
      'Información de depósito';
}
