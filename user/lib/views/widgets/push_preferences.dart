import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../models/alert_message.dart';
import 'app_widgets.dart' show brandPrimary, muted;

/// Common native push preference; never claims activation without OS permission.
class PushPreferences extends StatefulWidget {
  const PushPreferences({
    super.key,
    required this.available,
    required this.enabled,
    required this.permitted,
    required this.onToggle,
    required this.onRefresh,
  });
  final bool available, enabled, permitted;
  final Future<void> Function(bool) onToggle;
  final Future<void> Function() onRefresh;
  @override
  State<PushPreferences> createState() => _PushPreferencesState();
}

class _PushPreferencesState extends State<PushPreferences> {
  bool busy = false;
  String? message;
  Future<void> perform(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => message = alertMessageEs(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(Icons.notifications_outlined, color: brandPrimary),
        title: Text(
          'Avisos de pedidos',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      if (busy) const LinearProgressIndicator(),
      if (!widget.available) ...[
        const Text(
          'El servicio de avisos todavía no está configurado para esta app. Puedes seguir consultando tus pedidos.',
          style: TextStyle(color: muted, height: 1.5),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () => perform(() async {
                  await widget.onRefresh();
                  if (mounted) {
                    setState(
                      () => message = 'Configuración comprobada. Si el servicio sigue pendiente, contacta a soporte.',
                    );
                  }
                }),
          icon: const Icon(Icons.refresh),
          label: const Text('Comprobar configuración'),
        ),
        if (widget.enabled)
          TextButton(
            onPressed: busy
                ? null
                : () => perform(() => widget.onToggle(false)),
            child: const Text('Desactivar avisos en este teléfono'),
          ),
      ] else ...[
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Recibir avisos en este teléfono'),
          subtitle: Text(
            !widget.enabled
                ? 'Actívalos para permitir las notificaciones.'
                : widget.permitted
                ? 'Avisos activados.'
                : 'Permiso desactivado en los ajustes del teléfono.',
          ),
          value: widget.enabled && widget.permitted,
          onChanged: busy
              ? null
              : (value) => perform(() => widget.onToggle(value)),
        ),
        if (widget.enabled && !widget.permitted)
          TextButton.icon(
            onPressed: busy ? null : openAppSettings,
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Abrir ajustes del teléfono'),
          ),
      ],
      if (message != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            message!,
            style: const TextStyle(color: muted, height: 1.5),
          ),
        ),
    ],
  );
}
