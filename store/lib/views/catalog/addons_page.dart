import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/addons_controller.dart';
import '../../models/json.dart';
import '../widgets/ui.dart';

class AddonsPage extends StatefulWidget {
  const AddonsPage({super.key, required this.id});
  final String id;
  @override
  State<AddonsPage> createState() => _AddonsPageState();
}

class _AddonsPageState extends State<AddonsPage> {
  AddonsController? controller;
  final names = <String, TextEditingController>{},
      limits = <String, TextEditingController>{},
      free = <String, TextEditingController>{};
  bool loaded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (controller != null) return;
    controller = AddonsController(AppScope.read(context), widget.id)
      ..addListener(changed);
    load();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> load() async {
    final c = controller!;
    if (await c.load()) {
      for (final g in c.groups) {
        final id = string(g['id']);
        names.putIfAbsent(
          id,
          () => TextEditingController(text: string(g['display_name'])),
        );
        limits.putIfAbsent(
          id,
          () => TextEditingController(text: string(g['selection_limit'], '0')),
        );
        free.putIfAbsent(
          id,
          () => TextEditingController(text: string(g['free_limit'], '0')),
        );
      }
      if (mounted) setState(() => loaded = true);
    }
  }

  @override
  void dispose() {
    for (final c in [...names.values, ...limits.values, ...free.values]) {
      c.dispose();
    }
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller!;
    return Screen(
      title: 'Complementos del producto',
      child: !loaded
          ? Center(
              child: c.error == null
                  ? const CircularProgressIndicator()
                  : Empty(
                      'No se pudieron cargar los complementos',
                      detail: c.error,
                      action: TextButton(
                        onPressed: load,
                        child: const Text('Reintentar'),
                      ),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Heading(
                  'Opciones para el cliente',
                  subtitle: 'Selecciona los complementos disponibles para este producto.',
                ),
                if (c.groups.isEmpty)
                  const Empty(
                    'No hay complementos configurados',
                    detail: 'El administrador puede crear grupos y opciones para tu tienda.',
                  ),
                for (final g in c.groups)
                  Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          string(g['name']),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Entry(
                          names[string(g['id'])]!,
                          'Nombre visible (opcional)',
                        ),
                        Entry(
                          limits[string(g['id'])]!,
                          'Máximo de opciones (0: sin límite)',
                          type: TextInputType.number,
                        ),
                        Entry(
                          free[string(g['id'])]!,
                          'Complementos gratis',
                          type: TextInputType.number,
                        ),
                        for (final option in rows(g['options']))
                          CheckboxListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: Text(string(option['name'])),
                            subtitle: Text(
                              number(option['price']) > 0
                                  ? '${AppScope.of(context).currency}${amount(option['price'])}'
                                  : 'Gratis',
                            ),
                            value: truth(option['selected']),
                            onChanged: c.busy
                                ? null
                                : (v) => c.select(g, option, v ?? false),
                          ),
                      ],
                    ),
                  ),
                if (c.groups.isNotEmpty)
                  FilledButton(
                    onPressed: c.busy
                        ? null
                        : () async {
                            final config = <Json>[];
                            for (final g in c.groups) {
                              final id = string(g['id']);
                              final limit = int.tryParse(limits[id]!.text),
                                  gratis = int.tryParse(free[id]!.text);
                              if (limit == null ||
                                  gratis == null ||
                                  limit < 0 ||
                                  gratis < 0) {
                                notice(
                                  context,
                                  'Ingresa límites válidos, positivos o cero.',
                                );
                                return;
                              }
                              config.add({
                                'id': g['id'],
                                'display_name': names[id]!.text.trim(),
                                'selection_limit': limit,
                                'free_limit': gratis,
                                'selected': rows(g['options'])
                                    .where((o) => truth(o['selected']))
                                    .map((o) => o['id'])
                                    .toList(),
                              });
                            }
                            final ok = await act(
                              context,
                              c,
                              () => c.save(config),
                              success: 'Complementos actualizados.',
                            );
                            if (ok && context.mounted) Navigator.pop(context);
                          },
                    child: Text(c.busy ? 'Guardando…' : 'Guardar complementos'),
                  ),
              ],
            ),
    );
  }
}
