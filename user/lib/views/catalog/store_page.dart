import 'dart:async';

import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';
import 'package:user_app_flutter/app/navigation.dart';
import 'package:user_app_flutter/views/catalog/product_options_page.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class StorePage extends StatefulWidget {
  const StorePage({super.key, required this.id, this.type = '0'});
  final String id, type;
  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> with PageActions {
  @override
  void didPopNext() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !busy) load();
    });
  }

  Json? data;
  List<Json> cart = [];
  final query = TextEditingController();
  String category = '0';
  final expanded = <String>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> load() => perform(() async {
    final response = await app.catalog.item(widget.id);
    data = object(response['data']);
    await app.cacheLocale(response);
    if (app.storage.authenticated) {
      final count = await app.cart.cartCount(app.storage.cartNo);
      cart = rows(count['cart'])
          .where((row) => string(row['store_id']) == widget.id)
          .toList();
    } else {
      cart = [];
    }
  });
  int qty(Json item) => number(
    cart
        .where((r) => string(r['item_id']) == string(item['id']))
        .firstOrNull?['qty'],
  ).toInt();
  Future<bool> requireLogin() async {
    if (app.storage.authenticated) return true;
    if (await confirm(
          context,
          'Inicia sesión para continuar',
          'Inicia sesión para agregar productos al carrito.',
          action: 'Iniciar sesión',
        ) &&
        mounted) {
      go(context, '/login');
    }
    return false;
  }

  Future<void> add(Json item, {bool options = false}) async {
    if (!await requireLogin() || !mounted) return;
    Json selection = {
      'id': item['id'],
      'price': item['price'],
      'qtype': item['qtype'] ?? 0,
      'addon': <dynamic>[],
    };
    if (options) {
      final value = await Navigator.of(context).push<Json>(
        animatedPageRoute(builder: (_) => ProductOptionsPage(item: item)),
      );
      if (value == null) return;
      selection = value;
    }
    await perform(() async {
      if (!truth(object(data?['store'])['open'])) {
        if (mounted) {
          toast(
            context,
            'Esta tienda está cerrada. Puedes comprar en otra tienda abierta.',
          );
        }
        return;
      }
      final current = await app.cart.load();
      if (app.storeConflict(widget.id)) {
        if (!mounted) return;
        final previousName = string(
          object(current['store_meta'])['name'],
          'la otra tienda',
        );
        final change = await confirm(
          context,
          '¿Cambiar de tienda?',
          'Tu carrito contiene productos de $previousName. Para comprar aquí se quitarán esos productos. ¿Quieres empezar un nuevo carrito?',
          action: 'Cambiar de tienda',
          cancel: 'Conservar carrito',
        );
        if (!change || !mounted) return;
        final cleared = await app.cart.clear(current);
        if (rows(cleared['data']).isNotEmpty) {
          throw Exception(
            'No se pudo vaciar el carrito anterior. Intenta nuevamente.',
          );
        }
      }
      if (!mounted) return;
      final response = await app.cart.addToCart({
        'cart_no': app.storage.cartNo,
        ...selection,
        'type': 0,
      });
      final payload = object(response['data']);
      if (truth(payload['error'])) {
        if (payload['code'] == 'store_conflict') {
          await app.syncCart(
            payload['cart'],
            fallbackStore: object(payload['active_store']),
          );
        }
        if (mounted) toast(context, payload['msg'] ?? 'Agotado actualmente');
        return;
      }
      final value = payload['cart'];
      cart = value is List ? rows(value) : rows(object(value)['data']);
      await app.syncCart(value, fallbackStore: object(data?['store']));
      if (mounted) toast(context, 'Agregado correctamente');
    });
  }

  Future<void> decrement(Json item) => perform(() async {
    final current = await app.cart.load();
    final matching = rows(current['data'])
        .where((row) => string(row['item_id']) == string(item['id']))
        .toList();
    if (matching.length > 1) {
      if (mounted) go(context, '/cart');
      return;
    }
    if (matching.isEmpty) {
      if (mounted) setState(() => cart = rows(current['data']));
      return;
    }
    final response = await app.cart.updateCart(
      item['id'],
      0,
      cartId: matching.single['id'],
    );
    cart = rows(response['data']);
    await app.syncCart(cart, fallbackStore: object(data?['store']));
    if (mounted) toast(context, 'Actualizado correctamente');
  });
  void info() {
    app.storage.setJson('store_data', data?['store']);
    go(context, '/info');
  }

  @override
  Widget build(BuildContext context) {
    AppScope.of(context);
    final store = object(data?['store']);
    final items = rows(data?['item'])
        .where(
          (item) =>
              (category == '0' || string(item['cate_id']) == category) &&
              (query.text.isEmpty ||
                  [item['name'], item['desc']].any(
                    (value) =>
                        string(value)
                            .toLowerCase()
                            .contains(query.text.toLowerCase()),
                  )),
        )
        .toList();
    final visible = category == '0' || expanded.contains(category)
        ? items
        : items.take(6).toList();
    return AppPage(
      title: 'Tienda',
      nav: false,
      actions: [
        IconButton(
          tooltip: 'Información de la tienda',
          onPressed: data == null ? null : info,
          icon: const Icon(Icons.info_outline, color: brandPrimary),
        ),
        const SizedBox(width: 6),
      ],
      footer:
          app.storage.authenticated &&
              app.cartCount > 0 &&
              !app.storeConflict(widget.id)
          ? ActionButton(
              'Ver carrito · ${app.cartCount}',
              icon: Icons.shopping_bag_outlined,
              onPressed: () => go(context, '/cart'),
            )
          : null,
      child: data == null
          ? busy
                ? const Center(child: CircularProgressIndicator())
                : LoadError(error ?? 'No se pudo cargar la tienda.', load)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                AppImage(
                  store['img'],
                  height: (MediaQuery.sizeOf(context).width * .48).clamp(
                    150,
                    210,
                  ),
                  width: double.infinity,
                  radius: 22,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 18, 2, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        string(store['name']),
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: ink,
                          height: 1.2,
                        ),
                      ),
                      if (present(store['cates'])) ...[
                        const SizedBox(height: 6),
                        Text(
                          string(store['cates']),
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          storeBadge(
                            truth(store['open']) ? 'Abierto' : 'Cerrado',
                            Icons.circle,
                            active: truth(store['open']),
                          ),
                          if (number(store['rating']) > 0)
                            storeBadge(
                              string(store['rating']),
                              Icons.star_rounded,
                            ),
                          if (present(store['dtime']))
                            storeBadge(
                              string(store['dtime']),
                              Icons.schedule_outlined,
                            ),
                          if (number(store['per_person']) > 0)
                            storeBadge(
                              'Promedio ${app.currency}${store['per_person']}',
                              Icons.payments_outlined,
                            ),
                        ],
                      ),
                      if (present(store['address'])) ...[
                        const SizedBox(height: 12),
                        InkWell(
                          onTap: info,
                          borderRadius: BorderRadius.circular(10),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 18,
                                  color: muted,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    string(store['address']),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      color: muted,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right,
                                  size: 18,
                                  color: muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.type == '1')
                  Section(
                    child: Column(
                      children: [
                        InfoRow(
                          'Ubicación',
                          string(store['address']),
                          icon: Icons.location_on_outlined,
                          onTap: () => openLink(
                            context,
                            Uri.parse(app.config.get('GOOGLE_MAPS_URL'))
                                .replace(
                                  queryParameters: {
                                    'q': '${store['lat']},${store['lng']}',
                                  },
                                ),
                          ),
                        ),
                        InfoRow(
                          'Contacto',
                          string(store['phone']),
                          icon: Icons.phone_outlined,
                          onTap: () => openLink(
                            context,
                            Uri(scheme: 'tel', path: string(store['phone'])),
                          ),
                        ),
                        InfoRow(
                          'Horario',
                          '${store['today_open']} - ${store['today_close']}',
                          icon: Icons.schedule,
                        ),
                        InfoRow(
                          'Costo promedio por persona',
                          '${app.currency}${store['per_person']}',
                        ),
                      ],
                    ),
                  )
                else ...[
                  AppField(
                    query,
                    'Buscar productos',
                    icon: Icons.search,
                    onChanged: (_) => setState(() {}),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final c in <Json>[
                          {'id': 0, 'name': 'Todo'},
                          ...rows(data!['cate']),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              showCheckmark: false,
                              selected: category == string(c['id']),
                              selectedColor: brandPrimary,
                              labelStyle: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: category == string(c['id'])
                                    ? const Color(0xFF0D1112)
                                    : ink,
                              ),
                              side: BorderSide(
                                color: category == string(c['id'])
                                    ? brandPrimary
                                    : brandBorder,
                              ),
                              label: Text(string(c['name'])),
                              onSelected: (_) =>
                                  setState(() => category = string(c['id'])),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Menú',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                      Text(
                        '${items.length} ${items.length == 1 ? 'producto' : 'productos'}',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (busy) const LinearProgressIndicator(minHeight: 2),
                  if (visible.isEmpty)
                    const EmptyState(
                      'No encontramos productos',
                      description: 'Prueba con otra búsqueda o categoría.',
                      icon: Icons.search_off,
                    ),
                  for (final item in visible) product(item),
                  if (category != '0' && items.length > 6)
                    TextButton(
                      onPressed: () => setState(() {
                        if (!expanded.add(category)) expanded.remove(category);
                      }),
                      child: Text(
                        expanded.contains(category)
                            ? 'Ver menos'
                            : 'Ver todos los productos',
                      ),
                    ),
                ],
              ],
            ),
    );
  }

  Widget storeBadge(String label, IconData icon, {bool active = false}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active ? brandSoft : brandSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: icon == Icons.circle ? 8 : 15,
              color: active ? brandPrimary : muted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? brandPrimary : ink,
              ),
            ),
          ],
        ),
      );

  Widget product(Json item) {
    final count = qty(item);
    final options =
        productVariants(item).length > 1 ||
        number(item['count']) > 1 ||
        rows(item['addon']).isNotEmpty;
    final available = item['can_add'] == null
        ? stockAvailable(item['stock'])
        : truth(item['can_add']);
    return Container(
      key: ValueKey('store-product-${item['id']}'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: brandSurface,
        border: Border.all(color: brandBorder),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppImage(
            item['img'],
            width: 82,
            height: 88,
            radius: 14,
            fallback: 'upload/product/default.jpeg',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  string(item['name']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                    color: ink,
                  ),
                ),
                if (present(item['desc'])) ...[
                  const SizedBox(height: 5),
                  Text(
                    string(item['desc']),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: muted,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (number(item['mrp']) > 0)
                          Text(
                            '${app.currency}${item['mrp']}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: muted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        Text(
                          '${app.currency}${item['price']}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: brandPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (!available)
                      const Text(
                        'Agotado',
                        style: TextStyle(fontSize: 12, color: muted),
                      )
                    else if (count == 0)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: busy
                            ? null
                            : () => add(item, options: options),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text(
                          'Agregar',
                          style: TextStyle(fontSize: 12),
                        ),
                      )
                    else
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: brandSurface,
                          border: Border.all(color: brandBorder),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Quitar una unidad',
                              onPressed: busy ? null : () => decrement(item),
                              constraints: const BoxConstraints(
                                minWidth: 38,
                                minHeight: 40,
                              ),
                              padding: const EdgeInsets.all(8),
                              icon: const Icon(Icons.remove, size: 18),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: Text(
                                '$count',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Agregar una unidad',
                              onPressed: busy
                                  ? null
                                  : () => add(item, options: options),
                              constraints: const BoxConstraints(
                                minWidth: 38,
                                minHeight: 40,
                              ),
                              padding: const EdgeInsets.all(8),
                              icon: const Icon(Icons.add, size: 18),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
