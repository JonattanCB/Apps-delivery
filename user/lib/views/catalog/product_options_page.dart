import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

List<Json> productVariants(Json item) {
  if (item['variants'] is List) return rows(item['variants']);
  return [
    for (final (id, key, label, fallback) in [
      (1, 's_price', 'unit1', 'Opción pequeña'),
      (2, 'm_price', 'unit2', 'Opción mediana'),
      (3, 'l_price', 'unit3', 'Opción grande'),
    ])
      if (number(item[key]) > 0)
        {'id': id, 'price': item[key], 'unit': string(item[label], fallback)},
  ];
}

class ProductOptionsPage extends StatefulWidget {
  const ProductOptionsPage({super.key, required this.item});
  final Json item;
  @override
  State<ProductOptionsPage> createState() => _ProductOptionsPageState();
}

class _ProductOptionsPageState extends State<ProductOptionsPage> {
  late final variants = productVariants(widget.item);
  late Json choice = variants.isNotEmpty
      ? variants.first
      : {'id': widget.item['qtype'] ?? 0, 'price': widget.item['price']};
  final selected = <String>{};
  int quantity = 1;

  List<Json> chosen(Json group) =>
      rows(group['item'])
          .where((extra) => selected.contains(string(extra['id'])))
          .toList();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context), item = widget.item;
    final groups = rows(item['addon']);
    final valid = groups.every((g) => !truth(g['req']) || chosen(g).isNotEmpty);
    final extras = [
      for (final group in groups)
        ...chosen(group).skip(
          number(group['free_limit'])
              .toInt()
              .clamp(0, rows(group['item']).length),
        ),
    ];
    final total =
        quantity *
        extras.fold<double>(
          number(choice['price']),
          (sum, extra) => sum + number(extra['price']),
        );
    return AppPage(
      title: 'Personaliza tu pedido',
      nav: false,
      footer: ActionButton(
        'Agregar al carrito · ${app.currency}${amount(total)}',
        onPressed: valid
            ? () => Navigator.pop(context, {
                'id': item['id'],
                'price': choice['price'],
                'qtype': choice['id'],
                'quantity': quantity,
                // The API applies each group's free allowance in payload order.
                'addon': [
                  for (final group in groups)
                    for (final extra in chosen(group)) extra['id'],
                ],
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
          Heading(
            string(item['name']),
            subtitle: string(item['desc']),
            size: 22,
          ),
          if (variants.isNotEmpty)
            Section(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Heading(
                    'Seleccionar opción',
                    size: 18,
                    subtitle: 'Selecciona 1 opción · Obligatorio',
                  ),
                  for (final option in variants)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(string(option['unit'])),
                      trailing: Text(
                        '${app.currency}${amount(option['price'])}',
                      ),
                      leading: Icon(
                        option['id'] == choice['id']
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: brandPrimary,
                      ),
                      onTap: () => setState(() => choice = option),
                    ),
                ],
              ),
            ),
          for (final group in groups) addonGroup(group, app.currency),
          Section(
            child: Row(
              children: [
                const Expanded(child: Text('Cantidad')),
                IconButton(
                  tooltip: 'Quitar una unidad',
                  icon: const Icon(Icons.remove),
                  onPressed: quantity > 1
                      ? () => setState(() => quantity--)
                      : null,
                ),
                Text('$quantity'),
                IconButton(
                  tooltip: 'Agregar una unidad',
                  icon: const Icon(Icons.add),
                  onPressed: quantity < 99
                      ? () => setState(() => quantity++)
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget addonGroup(Json group, String currency) {
    final options = rows(group['item']), active = chosen(group);
    final single = truth(group['type']);
    final limit = single ? 1 : number(group['selection_limit']).toInt();
    final free = number(group['free_limit']).toInt();
    final included = active
        .take(free.clamp(0, options.length))
        .map((e) => string(e['id']))
        .toSet();
    final instructions = [
      if (limit > 0) 'Hasta $limit ${limit == 1 ? 'opción' : 'opciones'}',
      truth(group['req']) ? 'Obligatorio' : 'Opcional',
      if (free > 0)
        (free == 1 ? '1 opción incluida' : '$free opciones incluidas'),
    ];
    return Section(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Heading(
            string(group['display_name'], string(group['name'])),
            size: 18,
            subtitle: instructions.join(' · '),
          ),
          for (final extra in options)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: selected.contains(string(extra['id'])),
              title: Text(string(extra['name'], 'Extra')),
              subtitle: Text(
                included.contains(string(extra['id'])) ||
                        number(extra['price']) == 0
                    ? 'Sin costo'
                    : '+ $currency${amount(extra['price'])}',
              ),
              onChanged:
                  !single &&
                      limit > 0 &&
                      active.length >= limit &&
                      !selected.contains(string(extra['id']))
                  ? null
                  : (checked) => setState(() {
                      if (single) {
                        selected.removeAll(options.map((e) => string(e['id'])));
                      }
                      if (checked == true) {
                        selected.add(string(extra['id']));
                      } else {
                        selected.remove(string(extra['id']));
                      }
                    }),
            ),
        ],
      ),
    );
  }
}
