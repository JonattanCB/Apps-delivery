import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/catalog_controller.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  String search = '', category = '', availability = '';
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Productos',
    tab: 2,
    actions: [
      IconButton(
        tooltip: 'Agregar producto',
        onPressed: () => go(context, '/product/0'),
        icon: const Icon(Icons.add_circle_outline),
      ),
    ],
    child: ManagedView(
      create: CatalogController.new,
      load: (c) => c.load(),
      builder: (context, c) {
        final app = AppScope.of(context);
        final products = c.products
            .where(
              (p) =>
                  (category.isEmpty || p.categoryId == category) &&
                  (availability.isEmpty ||
                      (availability == 'active') == p.active) &&
                  '${p.name} ${p.category}'.toLowerCase().contains(
                    search.toLowerCase(),
                  ),
            )
            .toList();
        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => search = v),
                    decoration: const InputDecoration(
                      hintText: 'Buscar producto',
                      prefixIcon: Icon(Icons.search),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Gestionar categorías',
                  onPressed: () => go(context, '/category'),
                  icon: const Icon(Icons.category_outlined),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Todas las categorías'),
                    selected: category.isEmpty,
                    labelStyle: TextStyle(
                      color: category.isEmpty ? Colors.white : dark,
                    ),
                    onSelected: (_) => setState(() => category = ''),
                  ),
                  for (final cat in c.categories)
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: Text(cat.name),
                        selected: category == cat.id,
                        labelStyle: TextStyle(
                          color: category == cat.id ? Colors.white : dark,
                        ),
                        onSelected: (_) => setState(() => category = cat.id),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: availability,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Disponibilidad',
                    ),
                    items: const [
                      DropdownMenuItem(value: '', child: Text('Todos')),
                      DropdownMenuItem(value: 'active', child: Text('Activos')),
                      DropdownMenuItem(
                        value: 'inactive',
                        child: Text('Desactivados'),
                      ),
                    ],
                    onChanged: (v) => setState(() => availability = v ?? ''),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${products.length} productos',
                  style: const TextStyle(color: muted),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (products.isEmpty)
              Empty(
                c.products.isEmpty
                    ? 'Agrega tu primer producto'
                    : 'Sin productos que coincidan',
                detail: c.products.isEmpty
                    ? 'Crea una categoría y empieza a armar tu catálogo.'
                    : 'Prueba con otros filtros.',
                action: TextButton.icon(
                  onPressed: () => go(context, '/product/0'),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar producto'),
                ),
              ),
            for (final p in products)
              Section(
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RemoteImage(
                          app.config.asset(
                            p.data['img'],
                            fallback: 'upload/product/default.jpeg',
                          ),
                          icon: Icons.restaurant_outlined,
                          size: 70,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                p.category,
                                style: const TextStyle(color: muted),
                              ),
                              if (p.variants.isNotEmpty)
                                Text(
                                  '${app.currency}${amount(p.variants.first.price)} · ${p.variants.first.unit}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: primary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: p.active,
                          onChanged: c.busy
                              ? null
                              : (_) => act(context, c, () => c.toggle(p)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: () => go(context, '/product/${p.id}'),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Editar'),
                        ),
                        TextButton.icon(
                          onPressed: () => go(context, '/addons/${p.id}'),
                          icon: const Icon(Icons.tune, size: 18),
                          label: const Text('Complementos'),
                        ),
                        TextButton.icon(
                          onPressed: c.busy
                              ? null
                              : () async {
                                  if (await confirm(
                                        context,
                                        'Eliminar producto',
                                        '¿Eliminar ${p.name}? Esta acción no se puede deshacer.',
                                        action: 'Eliminar',
                                      ) &&
                                      context.mounted) {
                                    await act(
                                      context,
                                      c,
                                      () => c.delete(p),
                                      success: 'Producto eliminado.',
                                    );
                                  }
                                },
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Eliminar'),
                        ),
                      ],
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
