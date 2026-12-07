import 'package:flutter/foundation.dart';

import '../services/api_service.dart';
import '../services/push_service.dart';

/// Role-specific configuration and session identity are provided by the app.
/// SDK operations are serialized so logout always detaches the previous account.
class PushController extends ChangeNotifier {
  PushController({
    required this.service,
    required this.appId,
    required this.userId,
    required this.readEnabled,
    required this.writeEnabled,
    required this.onOrder,
    required this.onOpen,
  }) {
    service?.isCurrentIdentity = (identity) =>
        !disposed && userId() == identity;
    service?.onPermission = () {
      changed();
      sync();
    };
    service?.onOrder = () {
      if (enabled && userId().isNotEmpty) onOrder();
    };
    service?.onOpen = () {
      if (enabled && userId().isNotEmpty) onOpen();
    };
  }
  final PushService? service;
  final String Function() appId, userId;
  final bool Function() readEnabled;
  final Future<void> Function(bool) writeEnabled;
  final VoidCallback onOrder, onOpen;
  Future<void> _queue = Future.value();
  bool disposed = false;
  bool get available =>
      service != null &&
      service!.supported &&
      RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$')
          .hasMatch(appId().trim());
  bool get enabled => readEnabled();
  bool get permitted => service?.permissionGranted ?? false;
  void changed() {
    if (!disposed) notifyListeners();
  }

  Future<void> sync() {
    final operation = _queue.then((_) async {
      if (disposed || service == null) return;
      if (!available) {
        if (service!.initialized) await service!.sync(appId(), '');
        return;
      }
      await service!.sync(appId().trim(), enabled ? userId() : '');
      changed();
    });
    _queue = operation.catchError((Object _) {});
    return _queue;
  }

  Future<void> setEnabled(bool value) {
    final operation = _queue.then((_) async {
      if (disposed) return;
      if (!value) {
        await service?.sync(appId(), '');
        await writeEnabled(false);
        changed();
        return;
      }
      if (!available) {
        throw const ApiException(
          'Los avisos aún no están configurados. Contacta a soporte.',
        );
      }
      final identity = userId();
      if (identity.isEmpty) {
        throw const ApiException('Inicia sesión para activar los avisos.');
      }
      final granted = await service!.sync(
        appId().trim(),
        identity,
        request: true,
      );
      if (disposed || userId() != identity) {
        await service!.sync(appId().trim(), '');
        return;
      }
      await writeEnabled(granted);
      changed();
      if (!granted) {
        throw const ApiException(
          'Permite las notificaciones desde los ajustes del teléfono.',
        );
      }
    });
    _queue = operation.catchError((Object _) {});
    return operation;
  }

  @override
  void dispose() {
    disposed = true;
    service?.dispose();
    super.dispose();
  }
}
