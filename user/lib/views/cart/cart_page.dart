import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';
import 'package:user_app_flutter/app/navigation.dart';
import 'package:user_app_flutter/views/cart/note_page.dart';
import 'package:user_app_flutter/views/cart/offers_page.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});
  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> with PageActions {
  @override
  void didPopNext() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !busy) load();
    });
  }

  Json? cart;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> refresh() async {
    cart = await app.cart.load();
  }

  Future<void> load() => perform(() async {
    if (!app.storage.authenticated) {
      cart = normalizeCart({});
      return;
    }
    await refresh();
  });
  Future<void> update(Json item, int type, {bool delete = false}) =>
      perform(() async {
        cart = await app.cart.update(cart ?? {}, item, type, delete: delete);
      });
  Future<void> clear() async {
    if (!await confirm(
          context,
          '¿Vaciar carrito?',
          'Se eliminarán todos los productos de tu carrito.',
          action: 'Vaciar',
        ) ||
        !mounted) {
      return;
    }
    await perform(() async {
      cart = await app.cart.clear(cart ?? {});
      if (rows(cart?['data']).isEmpty && mounted) {
        toast(context, 'Carrito vaciado correctamente.');
      }
    });
  }

  Future<void> offers() async {
    final id = await Navigator.push<dynamic>(
      context,
      animatedPageRoute(builder: (_) => const OffersPage()),
    );
    if (id == null || !mounted) return;
    await perform(() async {
      final response = await app.cart.applyCoupen(id);
      if (response['msg'] != 'done') {
        if (mounted) toast(context, response['msg']);
        return;
      }
      cart = normalizeCart(response['data']);
      await app.syncCart(cart);
    });
  }

  Future<void> removeOffer() => perform(() async {
    cart = normalizeCart(
      (await app.cart.removeOffer(object(cart?['hasOffer'])['id']))['data'],
    );
    await app.syncCart(cart);
  });
  Future<void> note() async {
    final text = await Navigator.push<String>(
      context,
      animatedPageRoute(
        builder: (_) => NotePage(initial: app.storage.get('cooking_notes')),
      ),
    );
    if (text != null) {
      await app.storage.set('cooking_notes', text);
      if (mounted) setState(() {});
    }
  }

  Future<void> checkout() => perform(() async {
    await refresh();
    await app.cart.prepareCheckout(cart ?? {});
    if (mounted) go(context, '/checkout');
  });
  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final items = rows(cart?['data']), meta = object(cart?['store_meta']);
    final currency = string(cart?['currency'], app.currency);
    return AppPage(
      title: 'Mi Carrito',
      nav: false,
      actions: [
        if (items.isNotEmpty)
          TextButton(
            onPressed: busy ? null : clear,
            child: const Text('Vaciar'),
          ),
      ],
      footer: cart == null
          ? null
          : ActionButton(
              items.isEmpty
                  ? 'Empezar a comprar'
                  : cart?['open'] == false
                  ? 'Tienda cerrada'
                  : 'Ir a pagar',
              busy: busy,
              icon: Icons.arrow_forward,
              onPressed: items.isEmpty
                  ? () => go(context, '/home', root: true)
                  : cart?['open'] == false
                  ? null
                  : checkout,
            ),
      child: cart == null
          ? busy
                ? const Center(child: CircularProgressIndicator())
                : LoadError(error ?? 'No se pudo cargar el carrito.', load)
          : RefreshIndicator(
              onRefresh: load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (items.isEmpty)
                    Section(
                      child: Column(
                        children: [
                          Image.asset(
                            'assets/brand/altoke-carrito.webp',
                            height: 132,
                            excludeFromSemantics: true,
                          ),
                          const Heading(
                            'Tu carrito está vacío',
                            subtitle:
                                'Encuentra tus favoritos y comienza tu pedido.',
                          ),
                        ],
                      ),
                    )
                  else ...[
                    if (cart?['open'] == false)
                      const Section(
                        child: InfoRow(
                          'Esta tienda está cerrada',
                          'Puedes conservar este carrito para después o elegir otra tienda abierta. Al agregar productos de otra tienda podrás reemplazarlo.',
                          icon: Icons.store_outlined,
                        ),
                      ),
                    if (meta.isNotEmpty)
                      Section(
                        child: Row(
                          children: [
                            AppImage(
                              present(meta['logo'])
                                  ? meta['logo']
                                  : meta['img'],
                              width: 55,
                              height: 55,
                              radius: 14,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                string(meta['name']),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final item in items)
                      Section(
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AppImage(
                                  item['img'],
                                  width: 65,
                                  height: 65,
                                  radius: 15,
                                  fallback: 'upload/product/default.jpeg',
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        string(item['item'] ?? item['name']),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (present(item['qtyName']))
                                        Text(
                                          string(item['qtyName']),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: muted,
                                          ),
                                        ),
                                      Text(
                                        '$currency${item['price']}',
                                        style: const TextStyle(
                                          color: brandPrimary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      for (final addon in rows(item['addon']))
                                        Text(
                                          '${addon['name']} ×${number(addon['qty']).toInt()} · $currency${amount(addon['charged_price'] ?? addon['price'])}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: muted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: muted,
                                    size: 20,
                                  ),
                                  onPressed: busy
                                      ? null
                                      : () => update(item, 0, delete: true),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  onPressed: busy
                                      ? null
                                      : () => update(item, 0),
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: brandPrimary,
                                  ),
                                ),
                                Text(
                                  '${item['qty']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                IconButton(
                                  onPressed: busy
                                      ? null
                                      : () => update(item, 1),
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: brandPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    Section(
                      onTap: note,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '¿Deseas añadir instrucciones?',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (app.storage.has('cooking_notes'))
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '"${app.storage.get('cooking_notes')}"',
                                    style: const TextStyle(color: muted),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    await app.storage.remove('cooking_notes');
                                    if (mounted) setState(() {});
                                  },
                                  child: const Text('Borrar'),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    if (number(cart!['discount']) == 0)
                      Section(
                        onTap: offers,
                        child: const Row(
                          children: [
                            Icon(Icons.sell_outlined, color: brandPrimary),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '¿Tienes un cupón de descuento?',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                            Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    Section(
                      child: Column(
                        children: [
                          TotalRow(
                            'Subtotal',
                            '$currency${amount(cart!['item_total'])}',
                          ),
                          if (number(cart!['discount']) > 0)
                            Row(
                              children: [
                                Expanded(
                                  child: TotalRow(
                                    'Descuento',
                                    '-$currency${amount(cart!['discount'])}',
                                  ),
                                ),
                                IconButton(
                                  onPressed: busy ? null : removeOffer,
                                  icon: const Icon(
                                    Icons.cancel,
                                    color: brandPrimary,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          if (number(cart!['tax_value']) > 0)
                            TotalRow(
                              cart!['tax_name'] == 'Service Tax'
                                  ? 'Tarifa de Servicio'
                                  : string(cart!['tax_name'], 'Impuestos'),
                              '$currency${amount(cart!['tax_value'])}',
                            ),
                          if (number(cart!['tax_value_2']) > 0)
                            TotalRow(
                              string(cart!['tax_name_2'], 'Impuesto adicional'),
                              '$currency${amount(cart!['tax_value_2'])}',
                            ),
                          if (number(cart!['d_charges']) > 0)
                            TotalRow(
                              'Costo de envío',
                              '$currency${amount(cart!['d_charges'])}',
                            ),
                          const Divider(),
                          TotalRow(
                            'Total a Pagar',
                            '$currency${amount(cart!['total'])}',
                            total: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
