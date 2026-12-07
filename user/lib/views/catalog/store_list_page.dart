import 'dart:async';

import 'package:flutter/material.dart';
import 'package:user_app_flutter/views/catalog/store_card.dart';

import '../../models/json.dart';
import '../widgets/app_widgets.dart';

class StoreListPage extends StatefulWidget {
  const StoreListPage({super.key, this.categoryId});
  final String? categoryId;
  @override
  State<StoreListPage> createState() => _StoreListPageState();
}

class _StoreListPageState extends State<StoreListPage> with PageActions {
  List<Json>? stores;
  String title = '';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  Future<void> load() => perform(() async {
    if (widget.categoryId != null) {
      final response = await app.catalog.getStore(widget.categoryId);
      stores = rows(response['data']);
      title = string(response['cate']);
    } else {
      final data = object((await app.catalog.homepage())['data']);
      stores = rows(data['trend'] ?? data['store']);
    }
  });
  @override
  Widget build(BuildContext context) => AppPage(
    title: widget.categoryId != null ? title : 'Promociones',
    brandHeader: widget.categoryId != null,
    child: stores == null
        ? busy
              ? const Center(child: CircularProgressIndicator())
              : LoadError(error ?? 'No se pudo cargar.', load)
        : RefreshIndicator(
            onRefresh: load,
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                if (widget.categoryId == null)
                  const Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OFERTAS DEL DÍA',
                          style: TextStyle(
                            fontSize: 11,
                            color: brandPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Heading(
                          'Descuentos Reales',
                          subtitle: 'Aprovecha las mejores ofertas disponibles en tu zona ahora mismo.',
                        ),
                      ],
                    ),
                  ),
                if (stores!.isEmpty && widget.categoryId == null)
                  const EmptyState(
                    'Sin promociones',
                    description: 'No encontramos ofertas activas en este momento. ¡Vuelve más tarde!',
                    icon: Icons.local_offer_outlined,
                  ),
                for (final store in stores!)
                  StoreCard(
                    store,
                    promo: widget.categoryId == null,
                    category: widget.categoryId != null,
                    requireOpen: widget.categoryId != null,
                  ),
              ],
            ),
          ),
  );
}
