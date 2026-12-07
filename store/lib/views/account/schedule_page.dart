import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../controllers/account_controller.dart';
import '../../models/json.dart';
import '../../models/schedule.dart';
import '../widgets/ui.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  AccountController? controller;
  final times = <String, TextEditingController>{};
  bool loaded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (controller != null) return;
    controller = AccountController(AppScope.read(context))
      ..addListener(changed);
    load();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> load() async {
    if (await controller!.load()) {
      for (final day in ScheduleDay.all) {
        for (final key in day.fields) {
          times.putIfAbsent(
            key,
            () => TextEditingController(text: string(controller!.profile[key])),
          );
        }
      }
      if (mounted) setState(() => loaded = true);
    }
  }

  @override
  void dispose() {
    for (final c in times.values) {
      c.dispose();
    }
    controller?.dispose();
    super.dispose();
  }

  Future<void> choose(String key) async {
    final parts = times[key]!.text.split(':');
    final initial = parts.length == 2
        ? TimeOfDay(
            hour: (int.tryParse(parts[0]) ?? 9).clamp(0, 23),
            minute: (int.tryParse(parts[1]) ?? 0).clamp(0, 59),
          )
        : const TimeOfDay(hour: 9, minute: 0);
    final value = await showTimePicker(context: context, initialTime: initial);
    if (value != null && mounted) {
      setState(
        () => times[key]!.text =
            '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  Widget clock(String key, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: times[key],
      readOnly: true,
      onTap: controller!.busy ? null : () => choose(key),
      decoration: InputDecoration(
        labelText: label,
        hintText: 'Sin horario',
        suffixIcon: IconButton(
          tooltip: 'Borrar hora',
          onPressed: () => setState(() => times[key]!.clear()),
          icon: const Icon(Icons.close, size: 18),
        ),
      ),
    ),
  );
  Widget shift(String opening, String closing) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < 350
        ? Column(
            children: [clock(opening, 'Apertura'), clock(closing, 'Cierre')],
          )
        : Row(
            children: [
              Expanded(child: clock(opening, 'Apertura')),
              const SizedBox(width: 12),
              Expanded(child: clock(closing, 'Cierre')),
            ],
          ),
  );

  @override
  Widget build(BuildContext context) {
    final c = controller!;
    return Screen(
      title: 'Horarios de atención',
      child: !loaded
          ? Center(
              child: c.error == null
                  ? const CircularProgressIndicator()
                  : Empty(
                      'No se pudieron cargar los horarios',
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
                  'Tu semana de atención',
                  subtitle: 'Configura hasta dos turnos por día. Deja las horas vacías cuando no atiendas.',
                ),
                OutlinedButton.icon(
                  onPressed: c.busy
                      ? null
                      : () {
                          final source = ScheduleDay.all.first.fields;
                          setState(() {
                            for (final day in ScheduleDay.all.skip(1)) {
                              for (var i = 0; i < 4; i++) {
                                times[day.fields[i]]!.text =
                                    times[source[i]]!.text;
                              }
                            }
                          });
                        },
                  icon: const Icon(Icons.copy_all_outlined),
                  label: const Text('Copiar domingo a toda la semana'),
                ),
                const SizedBox(height: 20),
                for (final day in ScheduleDay.all)
                  Section(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                day.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: c.busy
                                  ? null
                                  : () => setState(() {
                                      for (final key in day.fields) {
                                        times[key]!.clear();
                                      }
                                    }),
                              child: const Text('Cerrado'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        shift(day.fields[0], day.fields[1]),
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: const Text('Segundo turno'),
                          initiallyExpanded:
                              times[day.fields[2]]!.text.isNotEmpty ||
                              times[day.fields[3]]!.text.isNotEmpty,
                          children: [shift(day.fields[2], day.fields[3])],
                        ),
                      ],
                    ),
                  ),
                FilledButton(
                  onPressed: c.busy
                      ? null
                      : () => act(
                          context,
                          c,
                          () => c.saveSchedule({
                            for (final field in times.entries)
                              field.key: field.value.text,
                          }),
                          success: 'Horarios actualizados.',
                        ),
                  child: Text(c.busy ? 'Guardando…' : 'Guardar horarios'),
                ),
              ],
            ),
    );
  }
}
