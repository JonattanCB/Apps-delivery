import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/catalog_controller.dart';
import '../../models/json.dart';
import '../../models/product.dart';
import '../../services/photo_service.dart';
import '../widgets/ui.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key, this.id});
  final String? id;
  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _VariantFields {
  _VariantFields([PriceVariant? v])
    : unit = TextEditingController(text: v?.unit),
      price = TextEditingController(text: v == null ? '' : amount(v.price));
  final TextEditingController unit, price;
  void dispose() {
    unit.dispose();
    price.dispose();
  }
}

class _ProductPageState extends State<ProductPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      description = TextEditingController(),
      sort = TextEditingController(text: '0'),
      imageUrl = TextEditingController(),
      newCategory = TextEditingController();
  final variants = <_VariantFields>[];
  CatalogController? controller;
  String? category;
  int food = 0;
  bool active = true, loaded = false;
  Uint8List? photo;
  String filename = 'product.jpg';
  String? loadError;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (controller != null) return;
    controller = CatalogController(AppScope.read(context))
      ..addListener(changed);
    load();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> load() async {
    final c = controller!;
    await c.load();
    if (!mounted) return;
    if (c.error != null) {
      setState(() => loadError = c.error);
      return;
    }
    Product? existing;
    if (widget.id != null) {
      existing = c.products.where((p) => p.id == widget.id).firstOrNull;
      if (existing == null) {
        setState(() => loadError = 'No encontramos el producto.');
        return;
      }
    }
    if (existing != null) {
      name.text = existing.name;
      description.text = existing.description;
      category = existing.categoryId;
      food = number(existing.data['food_type']).toInt();
      sort.text = string(existing.data['sort_no'], '0');
      active = existing.active;
      imageUrl.text = string(existing.data['img']);
      variants.addAll(existing.variants.map(_VariantFields.new));
    }
    if (variants.isEmpty) variants.add(_VariantFields());
    setState(() {
      loaded = true;
      loadError = null;
    });
  }

  @override
  void dispose() {
    for (final c in [name, description, sort, imageUrl, newCategory]) {
      c.dispose();
    }
    for (final v in variants) {
      v.dispose();
    }
    controller?.dispose();
    super.dispose();
  }

  Future<void> choosePhoto() async {
    try {
      final picked = await PhotoService.choose(context);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        photo = bytes;
        filename = picked.name;
      });
    } catch (e) {
      if (mounted) notice(context, e);
    }
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final values = <String, dynamic>{
      'name': name.text.trim(),
      'description': description.text.trim(),
      'category_id': category,
      'food_type': food,
      'status': active ? 0 : 1,
      'sort_no': int.tryParse(sort.text) ?? 0,
      if (category == '999999') 'new_cate_name': newCategory.text.trim(),
      if (photo == null && imageUrl.text.trim().isNotEmpty)
        'file': imageUrl.text.trim(),
    };
    final ok = await act(
      context,
      controller!,
      () async {
        await controller!.save(
          values,
          variants
              .map((v) => PriceVariant(v.unit.text, inputAmount(v.price.text)))
              .toList(),
          id: widget.id,
          photo: photo,
          filename: filename,
        );
      },
      success: widget.id == null ? 'Producto creado.' : 'Producto actualizado.',
    );
    if (ok && mounted) go(context, '/item', root: true);
  }

  @override
  Widget build(BuildContext context) {
    final c = controller!;
    final app = AppScope.of(context);
    return Screen(
      title: widget.id == null ? 'Agregar producto' : 'Editar producto',
      child: !loaded
          ? Center(
              child: loadError == null
                  ? const CircularProgressIndicator()
                  : Empty(
                      'No se pudo cargar el producto',
                      detail: loadError,
                      action: TextButton(
                        onPressed: load,
                        child: const Text('Reintentar'),
                      ),
                    ),
            )
          : Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (c.busy) const LinearProgressIndicator(),
                  Center(
                    child: InkWell(
                      onTap: c.busy ? null : choosePhoto,
                      borderRadius: BorderRadius.circular(16),
                      child: photo != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.memory(
                                photo!,
                                height: 160,
                                width: 160,
                                fit: BoxFit.cover,
                              ),
                            )
                          : RemoteImage(
                              app.config.asset(
                                imageUrl.text,
                                fallback: 'upload/product/default.jpeg',
                              ),
                              size: 160,
                              icon: Icons.add_photo_alternate_outlined,
                            ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: c.busy ? null : choosePhoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Elegir imagen'),
                  ),
                  const SizedBox(height: 16),
                  Entry(name, 'Nombre del producto', required: true),
                  Entry(description, 'Descripción', lines: 3, required: true),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    isExpanded: true,
                    items: [
                      for (final cat in c.categories)
                        DropdownMenuItem(
                          value: cat.id,
                          child: Text(
                            cat.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      const DropdownMenuItem(
                        value: '999999',
                        child: Text('Crear categoría'),
                      ),
                    ],
                    validator: (v) =>
                        v == null ? 'Selecciona una categoría.' : null,
                    onChanged: c.busy
                        ? null
                        : (v) => setState(() => category = v),
                  ),
                  const SizedBox(height: 14),
                  if (category == '999999')
                    Entry(newCategory, 'Nueva categoría', required: true),
                  DropdownButtonFormField<int>(
                    initialValue: food,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de alimento',
                    ),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Todos')),
                      DropdownMenuItem(value: 1, child: Text('Vegetariano')),
                      DropdownMenuItem(value: 2, child: Text('No vegetariano')),
                    ],
                    onChanged: (v) => setState(() => food = v ?? 0),
                  ),
                  const SizedBox(height: 14),
                  Entry(
                    sort,
                    'Orden en el catálogo',
                    type: TextInputType.number,
                    validator: (v) => (int.tryParse(v ?? '') ?? -1) < 0
                        ? 'Ingresa un número positivo o cero.'
                        : null,
                  ),
                  Entry(
                    imageUrl,
                    'URL de imagen (opcional)',
                    type: TextInputType.url,
                    validator: (v) {
                      if ((v ?? '').trim().isEmpty || photo != null) {
                        return null;
                      }
                      final uri = Uri.tryParse(v!);
                      return uri != null &&
                              ['http', 'https'].contains(uri.scheme) &&
                              uri.host.isNotEmpty
                          ? null
                          : 'Ingresa una URL http o https válida.';
                    },
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Producto activo'),
                    value: active,
                    onChanged: (v) => setState(() => active = v),
                  ),
                  const SizedBox(height: 16),
                  const Heading(
                    'Presentaciones y precios',
                    subtitle: 'Agrega las unidades o tamaños que ofreces.',
                  ),
                  for (var i = 0; i < variants.length; i++)
                    Section(
                      key: ObjectKey(variants[i]),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Presentación ${i + 1}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Eliminar presentación',
                                onPressed: variants.length == 1
                                    ? null
                                    : () {
                                        final removed = variants[i];
                                        setState(
                                          () => variants.remove(removed),
                                        );
                                        WidgetsBinding.instance
                                            .addPostFrameCallback(
                                              (_) => removed.dispose(),
                                            );
                                      },
                                icon: const Icon(Icons.close),
                              ),
                            ],
                          ),
                          Entry(
                            variants[i].unit,
                            'Unidad o tamaño',
                            required: true,
                            hint: 'Ej. Porción, familiar, 1 litro',
                          ),
                          Entry(
                            variants[i].price,
                            'Precio',
                            type: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            validator: (v) => inputAmount(v ?? '') <= 0
                                ? 'Ingresa un precio mayor a cero.'
                                : null,
                          ),
                        ],
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => variants.add(_VariantFields())),
                    icon: const Icon(Icons.add),
                    label: const Text('Agregar presentación'),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: c.busy ? null : save,
                    child: Text(c.busy ? 'Guardando…' : 'Guardar producto'),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
    );
  }
}
