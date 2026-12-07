import 'package:flutter/material.dart';

import '../../controllers/catalog_controller.dart';
import '../../models/product.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Categorías',
    child: ManagedView(
      create: CatalogController.new,
      load: (c) => c.load(),
      builder: (context, c) => ListView(
        padding: const EdgeInsets.all(20),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          FilledButton.icon(
            onPressed: () => _edit(context, c),
            icon: const Icon(Icons.add),
            label: const Text('Crear categoría'),
          ),
          const SizedBox(height: 20),
          if (c.categories.isEmpty)
            const Empty(
              'Organiza tu catálogo',
              detail: 'Crea categorías para agrupar tus productos.',
            ),
          for (final cat in c.categories)
            Section(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.category_outlined,
                      color: primary,
                    ),
                    title: Text(cat.name),
                    subtitle: Text(cat.active ? 'Activa' : 'Desactivada'),
                    trailing: IconButton(
                      tooltip: 'Editar categoría',
                      onPressed: () => _edit(context, c, cat),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: c.busy
                          ? null
                          : () async {
                              if (await confirm(
                                    context,
                                    'Eliminar categoría',
                                    'Solo puedes eliminar categorías sin productos.',
                                    action: 'Eliminar',
                                  ) &&
                                  context.mounted) {
                                await act(
                                  context,
                                  c,
                                  () => c.deleteCategory(cat),
                                  success: 'Categoría eliminada.',
                                );
                              }
                            },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Eliminar'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
  Future<void> _edit(
    BuildContext context,
    CatalogController c, [
    MenuCategory? cat,
  ]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _CategoryForm(controller: c, category: cat),
      ),
    );
    if (saved == true) await c.load();
  }
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({required this.controller, this.category});
  final CatalogController controller;
  final MenuCategory? category;
  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.category?.name),
      sort = TextEditingController(
        text: string(widget.category?.data['sort_no'], '0'),
      );
  late bool active = widget.category?.active ?? true;
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    sort.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: widget.category == null ? 'Crear categoría' : 'Editar categoría',
    child: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Entry(name, 'Nombre', required: true),
          Entry(
            sort,
            'Orden',
            type: TextInputType.number,
            validator: (v) => (int.tryParse(v ?? '') ?? -1) < 0
                ? 'Ingresa un número positivo o cero.'
                : null,
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Categoría activa'),
            value: active,
            onChanged: (v) => setState(() => active = v),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    if (!form.currentState!.validate()) return;
                    setState(() => busy = true);
                    final ok = await act(
                      context,
                      widget.controller,
                      () => widget.controller.category({
                        'id': widget.category?.id ?? 0,
                        'name': name.text.trim(),
                        'sort_no': int.parse(sort.text),
                        'status': active ? 0 : 1,
                      }),
                      success: 'Categoría guardada.',
                    );
                    if (context.mounted) {
                      setState(() => busy = false);
                      if (ok) Navigator.pop(context, true);
                    }
                  },
            child: Text(busy ? 'Guardando…' : 'Guardar categoría'),
          ),
        ],
      ),
    ),
  );
}
