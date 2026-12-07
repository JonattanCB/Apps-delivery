import 'package:flutter/foundation.dart';

import '../models/alert_message.dart';

abstract class BaseController extends ChangeNotifier {
  bool busy = false;
  String? error;
  bool disposed = false;
  Future<bool> run(
    Future<void> Function() action, {
    bool silent = false,
  }) async {
    if (busy || disposed) return false;
    busy = true;
    if (!silent) error = null;
    notifyListeners();
    try {
      await action();
      error = null;
      return true;
    } catch (e) {
      if (!silent) error = alertMessageEs(e);
      return false;
    } finally {
      busy = false;
      if (!disposed) notifyListeners();
    }
  }

  void dismissError() {
    if (error == null || disposed) return;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }
}
