import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class PaymentPage extends StatefulWidget {
  const PaymentPage({
    super.key,
    required this.total,
    required this.wallet,
    this.initial = const {},
  });
  final double total, wallet;
  final Json initial;
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final form = GlobalKey<FormState>();
  final fields = <String, TextEditingController>{};
  String? payment;
  bool ecash = false;
  @override
  void initState() {
    super.initState();
    payment = present(widget.initial['payment'])
        ? string(widget.initial['payment'])
        : null;
    ecash = truth(widget.initial['hasEcash']);
    for (final key in [
      'card_holder',
      'card_no',
      'exp_month',
      'exp_year',
      'cvv',
    ]) {
      fields[key] = TextEditingController(text: string(widget.initial[key]));
    }
  }

  @override
  void dispose() {
    for (final field in fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  bool get valid =>
      (payment != null &&
          (payment != '2' || fields.values.every((c) => c.text.isNotEmpty))) ||
      (payment == null && ecash && widget.wallet >= widget.total);
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final openpay =
        truth(app.settings['openpay_enabled']) ||
        (present(app.settings['openpay_merchant_id']) &&
            present(app.settings['openpay_public_key']));
    final years = values(app.storage.json('years'))
        .map((y) => string(y))
        .toList();
    return AppPage(
      title: 'Seleccionar Método de Pago',
      nav: false,
      footer: AnimatedBuilder(
        animation: Listenable.merge(fields.values),
        builder: (context, _) => ActionButton(
          'Continuar',
          onPressed: valid
              ? () {
                  if (form.currentState!.validate()) {
                    Navigator.pop(context, {
                      'payment': payment,
                      'hasEcash': ecash,
                      for (final entry in fields.entries)
                        entry.key: entry.value.text,
                    });
                  }
                }
              : null,
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Checkout seguro',
                style: TextStyle(color: brandPrimary, fontSize: 12),
              ),
              TotalRow(
                'Total a pagar',
                '${app.currency}${amount(widget.total)}',
                total: true,
              ),
              for (final option in [
                (
                  '1',
                  Icons.payments_outlined,
                  'Pagas al recibir o recoger. No requiere pasarela.',
                ),
                if (openpay) ...[
                  (
                    '3',
                    Icons.account_balance_outlined,
                    'Genera una referencia SPEI segura a través de Openpay y recibe una ficha PDF al terminar tu pedido.',
                  ),
                  (
                    '4',
                    Icons.receipt_long_outlined,
                    'Recibe una referencia Openpay para pagar en un punto autorizado y descargar tu ficha PDF.',
                  ),
                  (
                    '2',
                    Icons.credit_card,
                    'Tokenización segura con Openpay y validación bancaria.',
                  ),
                ],
              ])
                Section(
                  onTap: () => setState(() => payment = option.$1),
                  child: Row(
                    children: [
                      Icon(option.$2, color: brandPrimary, size: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              paymentLabels[option.$1]!,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              option.$3,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                            if (option.$1 != '1')
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: AppImage(
                                  'assets/payments/openpay-kit/openpay.jpg',
                                  width: 65,
                                  height: 25,
                                  fit: BoxFit.contain,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (payment == option.$1)
                        const Icon(Icons.check_circle, color: brandPrimary),
                    ],
                  ),
                ),
              if (payment == '2')
                Section(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Heading(
                        'Tarjeta con Openpay',
                        subtitle: 'Tus datos se tokenizan directamente con la pasarela. No pasan por nuestros servidores.',
                      ),
                      if (truth(app.settings['openpay_sandbox']))
                        const Text(
                          'Sandbox',
                          style: TextStyle(color: brandPrimary),
                        ),
                      Row(
                        children: [
                          for (final brand in [
                            'visa',
                            'mastercard',
                            'amex',
                            'carnet',
                          ])
                            Padding(
                              padding: const EdgeInsets.only(
                                right: 12,
                                bottom: 20,
                              ),
                              child: AppImage(
                                'assets/payments/openpay-kit/$brand.png',
                                width: 40,
                                height: 26,
                                fit: BoxFit.contain,
                              ),
                            ),
                        ],
                      ),
                      AppField(
                        fields['card_holder']!,
                        'Titular',
                        required: true,
                      ),
                      AppField(
                        fields['card_no']!,
                        'Número de tarjeta',
                        required: true,
                        keyboard: TextInputType.number,
                        maxLength: 19,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: AppField(
                              fields['exp_month']!,
                              'Mes',
                              required: true,
                              keyboard: TextInputType.number,
                              maxLength: 2,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: years.isEmpty
                                ? AppField(
                                    fields['exp_year']!,
                                    'Año',
                                    required: true,
                                    keyboard: TextInputType.number,
                                    maxLength: 4,
                                  )
                                : Padding(
                                    padding: const EdgeInsets.only(bottom: 15),
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      initialValue:
                                          fields['exp_year']!.text.isEmpty
                                          ? null
                                          : fields['exp_year']!.text,
                                      decoration: const InputDecoration(
                                        labelText: 'Año',
                                      ),
                                      items: years
                                          .map(
                                            (y) => DropdownMenuItem(
                                              value: y.substring(y.length - 2),
                                              child: Text(y),
                                            ),
                                          )
                                          .toList(),
                                      onChanged: (v) =>
                                          fields['exp_year']!.text = v ?? '',
                                    ),
                                  ),
                          ),
                        ],
                      ),
                      AppField(
                        fields['cvv']!,
                        'CVV',
                        required: true,
                        password: true,
                        keyboard: TextInputType.number,
                        maxLength: 4,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
