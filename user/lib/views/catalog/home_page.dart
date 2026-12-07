import 'dart:async';

import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';
import 'package:user_app_flutter/views/catalog/store_card.dart';

import '../../models/json.dart';
import '../../controllers/app_controller.dart';
import '../widgets/app_widgets.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with PageActions {
  @override
  void didPopNext() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !busy) load();
    });
  }

  Json? data;
  List<Json> stores = [];
  bool allCategories = false;
  String? selectedCategory;
  int filter = 0;
  final scroll = ScrollController();
  final catalogStart = GlobalKey();
  final banner = PageController();
  Timer? bannerTimer;
  int bannerIndex = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load(initial: true));
  }

  @override
  void dispose() {
    scroll.dispose();
    bannerTimer?.cancel();
    banner.dispose();
    super.dispose();
  }

  Future<void> load({dynamic category = 0, bool initial = false}) =>
      perform(() async {
        if (!app.storage.hasLocation) {
          if (mounted) go(context, '/city', root: true);
          return;
        }
        // Keep the confirmed delivery address; GPS refresh belongs to location selection.
        await app.storage.remove('jalate_skip_auto_location_once');
        app.syncCity(
          number(app.storage.get('current_lat')),
          number(app.storage.get('current_lng')),
        );
        final response = await app.catalog.homepage(category);
        final result = object(response['data']);
        final catalog = rows(result['store']);
        await app.storage.set('running_order_count', result['running'] ?? 0);
        if (app.storage.authenticated) unawaited(refreshRunningOrders());
        if (!mounted) return;
        setState(() {
          data = result;
          stores = catalog;
          selectedCategory = null;
        });
        bannerTimer?.cancel();
        bannerIndex = 0;
        if (rows(result['slider']).length > 1) {
          bannerTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) {
            if (!mounted ||
                !banner.hasClients ||
                !(ModalRoute.of(context)?.isCurrent ?? false)) {
              return;
            }
            bannerIndex = (bannerIndex + 1) % rows(data?['slider']).length;
            banner.animateToPage(
              bannerIndex,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
          });
        }
      });
  Future<void> refreshRunningOrders() async {
    try {
      final response = await app.orders.runningOrder();
      if (mounted && app.storage.authenticated) {
        await app.cacheOrders(rows(response['data']));
      }
    } catch (_) {
      // A failed orders refresh must not delay or hide the catalog.
    }
  }

  List<Json> children(dynamic id) =>
      rows(object(data?['category_children'])[string(id)]);
  void sort(int value) {
    setState(() {
      filter = filter == value ? 0 : value;
      final key = {1: 'rating', 2: 'km', 3: 'id', 4: 'dtime'}[value]!;
      double numeric(dynamic value) =>
          double.tryParse(
            RegExp(r'[\d.]+').firstMatch(string(value))?.group(0) ?? '',
          ) ??
          0;
      stores.sort(
        (a, b) => value == 1 || value == 3
            ? numeric(b[key]).compareTo(numeric(a[key]))
            : numeric(a[key]).compareTo(numeric(b[key])),
      );
    });
  }

  Future<void> clickBanner(Json item) async {
    switch (string(item['link_to'])) {
      case '1':
        await openStore(context, {'id': item['link_id']});
      case '2':
        await load(category: item['link_id']);
      case '3':
        await openLink(context, Uri.parse(string(item['link_id'])));
    }
  }

  PreferredSizeWidget homeAppBar(BuildContext context, AppController app) {
    final scaler = MediaQuery.textScalerOf(context);
    final delivery = app.storage.get('current_add', 'Seleccionar ubicación');
    final addressMetrics =
        TextPainter(
          text: TextSpan(
            text: delivery,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          textScaler: scaler,
          maxLines: 2,
          ellipsis: '…',
          textDirection: Directionality.of(context),
        )..layout(
          maxWidth: (MediaQuery.sizeOf(context).width - 120).clamp(
            1,
            double.infinity,
          ),
        );
    final addressHeight = (addressMetrics.height + scaler.scale(10) * 1.4 + 35)
        .ceilToDouble();
    addressMetrics.dispose();
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 0,
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(addressHeight + 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Material(
            color: const Color(0xFFF6F9F2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: brandBorder),
            ),
            child: InkWell(
              key: const Key('home-delivery-selector'),
              borderRadius: BorderRadius.circular(18),
              onTap: () => go(context, '/city'),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      color: brandPrimary,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ENTREGA EN',
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.4,
                              fontWeight: FontWeight.w700,
                              color: muted,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            delivery,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.expand_more,
                      size: 22,
                      color: brandPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final categories = rows(data?['category']);
    return AppPage(
      appBar: homeAppBar(context, app),
      child: Column(
        children: [
          Expanded(
            child: data == null
                ? busy
                      ? const Center(child: CircularProgressIndicator())
                      : LoadError(error ?? 'No se pudo cargar el inicio.', load)
                : RefreshIndicator(
                    onRefresh: load,
                    child: ListView(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                      children: [
                        Section(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DELIVERY HUANCAYO',
                                style: TextStyle(
                                  color: brandPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.6,
                                ),
                              ),
                              const SizedBox(height: 12),
                              LayoutBuilder(
                                builder: (context, constraints) => Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'De todo, directo\na tu puerta.',
                                        style: TextStyle(
                                          color: brandDark,
                                          fontSize: 27,
                                          height: 1.1,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -.8,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    BrandWordmark(
                                      width: constraints.maxWidth < 280
                                          ? 88
                                          : 110,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Tus restaurantes y comercios favoritos de Huancayo, a un clic con D’todo!',
                                style: TextStyle(color: muted, height: 1.6),
                              ),
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: brandLime,
                                  foregroundColor: brandDark,
                                ),
                                onPressed: () {
                                  final target = catalogStart.currentContext;
                                  if (target == null) return;
                                  Scrollable.ensureVisible(
                                    target,
                                    duration:
                                        MediaQuery.disableAnimationsOf(context)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 350),
                                  );
                                },
                                label: const Text('Explorar comercios'),
                                icon: const Icon(Icons.north_east, size: 18),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(key: catalogStart),
                        if (rows(data!['slider']).isNotEmpty)
                          SizedBox(
                            height: 160,
                            child: PageView(
                              controller: banner,
                              children: [
                                for (final slide in rows(data!['slider']))
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: GestureDetector(
                                      onTap: () => clickBanner(slide),
                                      child: AppImage(
                                        slide['img'],
                                        radius: 24,
                                        width: double.infinity,
                                        height: 160,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        const Heading(
                          '¿Qué se te antoja hoy?',
                          key: Key('home-category-title'),
                          size: 19,
                        ),
                        if (categories.isNotEmpty) ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 12,
                            children: [
                              for (final c
                                  in allCategories
                                      ? categories
                                      : categories.take(3))
                                category(c),
                              if (categories.length > 3)
                                SizedBox(
                                  width:
                                      (MediaQuery.sizeOf(context).width - 60) /
                                      4,
                                  child: InkWell(
                                    onTap: () => setState(
                                      () => allCategories = !allCategories,
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          height: 68,
                                          width: 68,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEFF7D5),
                                            borderRadius: BorderRadius.circular(
                                              22,
                                            ),
                                          ),
                                          child: Icon(
                                            allCategories
                                                ? Icons.keyboard_arrow_up
                                                : Icons.keyboard_arrow_down,
                                            color: brandPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          allCategories
                                              ? 'Ver menos'
                                              : 'Ver más',
                                          style: const TextStyle(
                                            color: brandPrimary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (selectedCategory != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 15),
                              child: Wrap(
                                spacing: 8,
                                children: children(selectedCategory)
                                    .map(
                                      (c) => ActionChip(
                                        avatar: AppImage(
                                          c['img'],
                                          width: 22,
                                          height: 22,
                                          radius: 6,
                                        ),
                                        label: Text(string(c['name'])),
                                        onPressed: () =>
                                            go(context, '/view/${c['id']}'),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                        ],
                        if (rows(data!['trend']).isNotEmpty) ...[
                          const Heading(
                            'Tendencias Populares',
                            size: 19,
                            subtitle: 'Lo más pedido cerca de ti',
                          ),
                          SizedBox(
                            // Image, card spacing and both scalable text rows.
                            height:
                                231 +
                                (MediaQuery.textScalerOf(context).scale(15) +
                                        MediaQuery.textScalerOf(context)
                                            .scale(12)) *
                                    1.5,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: rows(data!['trend']).length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (_, i) => SizedBox(
                                width: MediaQuery.sizeOf(context).width * .68,
                                child: StoreCard(rows(data!['trend'])[i]),
                              ),
                            ),
                          ),
                        ],
                        Heading(
                          '${stores.length} Tiendas disponibles',
                          size: 19,
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final entry in const [
                                (1, 'Calificación', Icons.star),
                                (2, 'Más cercano', Icons.location_on),
                                (3, 'Novedades', Icons.auto_awesome),
                                (4, 'Más rápido', Icons.rocket_launch),
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: FilterChip(
                                    selected: filter == entry.$1,
                                    label: Text(
                                      entry.$2,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    avatar: Icon(entry.$3, size: 15),
                                    onSelected: (_) => sort(entry.$1),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        for (final store in stores) StoreCard(store),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String categoryName(Json c) {
    for (final value in [c['name'], c['title'], c['label']]) {
      final label = string(value).trim();
      if (label.isNotEmpty) return label;
    }
    return 'Categoría';
  }

  Widget category(Json c) => SizedBox(
    width: (MediaQuery.sizeOf(context).width - 60) / 4,
    child: InkWell(
      onTap: () {
        if (children(c['id']).isEmpty) {
          go(context, '/view/${c['id']}');
        } else {
          setState(
            () => selectedCategory = selectedCategory == string(c['id'])
                ? null
                : string(c['id']),
          );
        }
      },
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: selectedCategory == string(c['id'])
                  ? const Color(0xFFD0E6B5)
                  : Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: AppImage(c['img'], fit: BoxFit.contain),
          ),
          const SizedBox(height: 6),
          Text(
            categoryName(c),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}
