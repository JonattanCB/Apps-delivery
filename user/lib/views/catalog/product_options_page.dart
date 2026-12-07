import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class ProductOptionsPage extends StatefulWidget {
  const ProductOptionsPage({super.key, required this.item});
  final Json item;
  @override
  State<ProductOptionsPage> createState() => _ProductOptionsPageState();
}

class _ProductOptionsPageState extends State<ProductOptionsPage> {
  int variant = 0;
  dynamic price;
  final addons = <String, dynamic>{};
  @override
  void initState() {
    super.initState();
    price = widget.item['price'];
    for (final pair in [(1, 's_price'), (2, 'm_price'), (3, 'l_price')]) {
      if (number(widget.item[pair.$2]) > 0) {
        variant = pair.$1;
        price = widget.item[pair.$2];
        break;
      }
    }
  }

  bool get valid => rows(widget.item['addon'])
      .where((g) => truth(g['req']))
      .every(
        (g) =>
            rows(g['item'])
                .any((item) => addons.containsKey(string(item['id']))),
      );
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), item = widget.item;
    return AppPage(
      title: 'Personaliza tu pedido',
      nav: false,
      footer: ActionButton(
        'Agregar al carrito · ${app.currency}${amount(price)}',
        onPressed: valid
            ? () => Navigator.pop(context, {
                'id': item['id'],
                'price': price,
                'qtype': variant,
                'addon': addons.values.toList(),
              })
            : null,
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        children: [
          AppImage(
            item['img'],
            height: (MediaQuery.sizeOf(context).width * .55).clamp(170, 230),
            width: double.infinity,
            radius: 20,
            fallback: 'upload/product/default.jpeg',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Heading(
                  string(item['name']),
                  subtitle: string(item['desc']),
                  size: 22,
                ),
                if (variant == 0)
                  Text(
                    '${app.currency}${item['price']}',
                    style: const TextStyle(
                      color: brandPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Heading(
                          'Seleccionar opción',
                          size: 18,
                          subtitle: 'Selecciona 1 opción · Obligatorio',
                        ),
                        for (final pair in [
                          (1, 's_price', 'unit1', 'Opción pequeña'),
                          (2, 'm_price', 'unit2', 'Opción mediana'),
                          (3, 'l_price', 'unit3', 'Opción grande'),
                        ])
                          if (number(item[pair.$2]) > 0)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(string(item[pair.$3], pair.$4)),
                              subtitle: Text('${app.currency}${item[pair.$2]}'),
                              trailing: Icon(
                                variant == pair.$1
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: brandPrimary,
                              ),
                              onTap: () => setState(() {
                                variant = pair.$1;
                                price = item[pair.$2];
                              }),
                            ),
                      ],
                    ),
                  ),
                for (final group in rows(item['addon']))
                  Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Heading(
                          string(group['name']),
                          size: 18,
                          subtitle:
                              '${truth(group['type']) ? 'Selecciona 1 opción' : 'Selecciona los que quieras'} · ${truth(group['req']) ? 'Obligatorio' : 'Opcional'}',
                        ),
                        for (final extra in rows(group['item']))
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: addons.containsKey(string(extra['id'])),
                            title: Text(string(extra['name'], 'Extra')),
                            subtitle: Text(
                              number(extra['price']) > 0
                                  ? '+ ${app.currency}${extra['price']}'
                                  : 'Gratis',
                            ),
                            onChanged: (_) => setState(() {
                              final key = string(extra['id']);
                              if (truth(group['type'])) {
                                for (final sibling in rows(group['item'])) {
                                  addons.remove(string(sibling['id']));
                                }
                              }
                              if (addons.containsKey(key)) {
                                addons.remove(key);
                              } else {
                                addons[key] = extra['id'];
                              }
                            }),
                          ),
                      ],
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
