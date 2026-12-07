import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class TipPage extends StatefulWidget {
  const TipPage({
    super.key,
    this.tips = const ['5', '10', '15', '20', '25'],
    this.selected = 0,
  });
  final List<String> tips;
  final double selected;
  @override
  State<TipPage> createState() => _TipPageState();
}

class _TipPageState extends State<TipPage> {
  final custom = TextEditingController();
  @override
  void initState() {
    super.initState();
    if (widget.selected > 0 &&
        !widget.tips.any((t) => number(t) == widget.selected)) {
      custom.text = string(widget.selected);
    }
  }

  @override
  void dispose() {
    custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AppPage(
      title: 'Apoya a tu repartidor',
      nav: false,
      padding: true,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Heading(
              'Agrega una propina',
              subtitle: '¿Deseas agregar una propina extra?',
            ),
            Wrap(
              spacing: 10,
              children: [
                for (final tip in widget.tips)
                  ChoiceChip(
                    selected: number(tip) == widget.selected,
                    label: Text('${app.currency}$tip'),
                    onSelected: (_) => Navigator.pop(context, number(tip)),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            AppField(
              custom,
              'Otro monto',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: custom,
              builder: (context, value, _) => ActionButton(
                'Aplicar propina',
                onPressed: inputAmount(value.text) > 0
                    ? () =>
                          Navigator.pop(context, money(inputAmount(value.text)))
                    : null,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 0.0),
              child: const Text('Sin propina'),
            ),
          ],
        ),
      ),
    );
  }
}
