import '../views/account/account_deletion_page.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

import '../controllers/app_controller.dart';
import '../config/system_ui.dart';
import '../views/auth/login_page.dart';
import '../views/auth/password_page.dart';
import '../views/home/home_page.dart';
import '../views/orders/orders_page.dart';
import '../views/orders/detail_page.dart';
import '../views/wallet/wallet_page.dart';
import '../views/account/account_page.dart';
import '../views/account/settings_page.dart';
import '../views/information/information_page.dart';
import '../views/widgets/ui.dart';
import '../views/widgets/brand_launch.dart';
import 'app_scope.dart';

class DeliveryApp extends StatefulWidget {
  const DeliveryApp({
    super.key,
    required this.app,
    this.initialRoute,
    this.startupPrepared = false,
  });
  final AppController app;
  final String? initialRoute;
  final bool startupPrepared;
  @override
  State<DeliveryApp> createState() => _DeliveryAppState();
}

class _DeliveryAppState extends State<DeliveryApp> with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  final observer = _RouteObserver();
  final modals = SystemModalObserver();
  late final Future<void> startup;
  bool initializing = true;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.app.session.addListener(sessionChanged);
    widget.app.notificationOpens.addListener(openNotification);
    if (widget.app.notificationOpens.value > 0) openNotification();
    if (widget.startupPrepared) {
      initializing = false;
      startup = Future<void>.value();
      return;
    }
    startup =
        Future.wait([
          widget.app
              .loadLocale()
              .timeout(const Duration(seconds: 4))
              .catchError((Object _) {}),
          if (widget.app.session.authenticated)
            widget.app.prepareAvailability().catchError((Object _) {}),
        ]).then((_) {
          initializing = false;
        });
  }

  void openNotification() {
    if (widget.app.notificationOpens.value == 0) return;
    widget.app.notificationOpens.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.app.session.authenticated) {
        navigator.currentState?.pushNamedAndRemoveUntil(
          '/home/0',
          (_) => false,
        );
      }
    });
  }

  void sessionChanged() {
    if (initializing) return;
    if (!widget.app.session.authenticated &&
        ![
          '/login',
          '/changepass',
          '/splash',
          '/delete-account',
        ].contains(observer.route) &&
        !observer.route.startsWith('/legal')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          navigator.currentState?.pushNamedAndRemoveUntil(
            '/login',
            (_) => false,
          );
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      widget.app.setForeground(state == AppLifecycleState.resumed);
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.app.session.removeListener(sessionChanged);
    widget.app.notificationOpens.removeListener(openNotification);
    modals.dispose();
    super.dispose();
  }

  Route<dynamic> route(RouteSettings settings) {
    final uri = Uri.parse(settings.name ?? '/');
    final parts = uri.pathSegments;
    final page = parts.firstOrNull ?? 'home';
    final id = parts.length > 1 ? parts[1] : '';
    final authenticated = widget.app.session.authenticated;
    Widget child;
    if (!authenticated &&
        !['login', 'splash', 'lang', 'changepass', 'legal'].contains(page)) {
      child = const LoginPage();
    } else {
      child = switch (page) {
        'login' || 'lang' => const LoginPage(),
        'splash' => SplashPage(ready: startup),
        'home' => HomePage(type: int.tryParse(id) ?? 0),
        'my' => const OrdersPage(),
        'detail' => id.isEmpty ? const DeliveryPage() : DetailPage(id: id),
        'order-detail' =>
          id.isEmpty
              ? const DeliveryPage()
              : DetailPage(id: id, readOnly: true),
        'earn' => const WalletPage(),
        'account' => const AccountPage(),
        'delete-account' => const AccountDeletionPage(),
        'setting' => const SettingsPage(),
        'changepass' => const PasswordPage(),
        'contact' => const ContactPage(),
        'legal' => LegalPage(id),
        'delivery' => const DeliveryPage(),
        'folder' => const HomePage(),
        _ => const HomePage(),
      };
    }
    if (settings.arguments is Map &&
        (settings.arguments as Map)['startup'] == true) {
      return PageRouteBuilder(
        settings: settings,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => child,
      );
    }
    return MaterialPageRoute(builder: (_) => child, settings: settings);
  }

  @override
  Widget build(BuildContext context) => AppScope(
    app: widget.app,
    child: MaterialApp(
      navigatorKey: navigator,
      navigatorObservers: [observer, modals],
      title: widget.app.config.name,
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      initialRoute:
          widget.initialRoute ??
          (widget.startupPrepared
              ? (widget.app.session.authenticated ? '/home/0' : '/login')
              : '/splash'),
      onGenerateInitialRoutes: (name) => [route(RouteSettings(name: name))],
      onGenerateRoute: route,
      builder: (context, child) {
        return ResponsiveTextMedia(
          child: AppSystemFrame(modals: modals, child: child!),
        );
      },
    ),
  );
}

class _RouteObserver extends NavigatorObserver {
  String route = '';
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    this.route = route.settings.name ?? '';
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    this.route = previousRoute?.settings.name ?? '';
  }
}

class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.ready});
  final Future<void> ready;
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await widget.ready;
      if (!mounted) return;
      final app = AppScope.read(context);
      Navigator.of(context).pushNamedAndRemoveUntil(
        app.session.authenticated ? '/home/0' : '/login',
        (_) => false,
        arguments: {'startup': true},
      );
    });
  }

  @override
  Widget build(BuildContext context) => const BrandLaunch(courier: true);
}
