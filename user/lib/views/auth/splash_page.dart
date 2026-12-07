import 'dart:async';

import 'package:flutter/material.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../widgets/app_widgets.dart';
import '../widgets/brand_launch.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? opening;

  @override
  void initState() {
    super.initState();
    final app = AppScope.read(context);
    final nextRoute = app.storage.get('jalate_user_onboarding_done') != '1'
        ? '/welcome'
        : app.storage.hasLocation
        ? '/home'
        : '/city';
    unawaited(app.loadLocale().catchError((Object _) {}));
    opening = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      go(context, nextRoute, root: true, arguments: {'splash_instant': true});
    });
  }

  @override
  void dispose() {
    opening?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const BrandLaunch();
}
