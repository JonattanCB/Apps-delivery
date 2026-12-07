import '../views/account/account_deletion_page.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../controllers/app_controller.dart';
import '../config/system_ui.dart';
import '../views/widgets/ui.dart';
import '../views/auth/login_page.dart';
import '../views/auth/signup_page.dart';
import '../views/auth/password_page.dart';
import '../views/home/home_page.dart';
import '../views/orders/orders_page.dart';
import '../views/orders/detail_page.dart';
import '../views/catalog/catalog_page.dart';
import '../views/catalog/categories_page.dart';
import '../views/catalog/product_page.dart';
import '../views/catalog/addons_page.dart';
import '../views/account/account_page.dart';
import '../views/account/settings_page.dart';
import '../views/account/schedule_page.dart';
import '../views/plans/plans_page.dart';
import '../views/information/information_page.dart';
import 'app_scope.dart';

class StoreApp extends StatefulWidget {
  const StoreApp({
    super.key,
    required this.app,
    this.initialRoute,
    this.loadLocale = true,
  });
  final AppController app;
  final String? initialRoute;
  final bool loadLocale;
  @override
  State<StoreApp> createState() => _StoreAppState();
}

class _StoreAppState extends State<StoreApp> with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  final observer = _Routes();
  final modals = SystemModalObserver();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.app.session.addListener(sessionChanged);
    widget.app.notificationOpens.addListener(openNotification);
    if (widget.app.notificationOpens.value > 0) openNotification();
    unawaited(widget.app.syncNotifications());
    if (widget.loadLocale) {
      unawaited(
        widget.app
            .loadLocale()
            .timeout(const Duration(seconds: 5))
            .catchError((Object _) {}),
      );
    }
  }

  void openNotification() {
    if (widget.app.notificationOpens.value == 0) return;
    widget.app.notificationOpens.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.app.session.authenticated) {
        navigator.currentState?.pushNamedAndRemoveUntil('/home', (_) => false);
      }
    });
  }

  void sessionChanged() {
    if (!widget.app.session.authenticated &&
        ![
          'login',
          'signup',
          'changepass',
          'contact',
          'legal',
          'lang',
          // Let the deletion confirmation finish after local credentials are cleared.
          'delete-account',
        ].contains(Uri.parse(observer.current).pathSegments.firstOrNull)) {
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.app.foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) {
      widget.app.refreshNotificationPermission();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.app.session.removeListener(sessionChanged);
    widget.app.notificationOpens.removeListener(openNotification);
    modals.dispose();
    super.dispose();
  }

  Route<dynamic> route(RouteSettings settings) {
    final parts = Uri.parse(settings.name ?? '/').pathSegments;
    final page = parts.firstOrNull ?? 'home';
    final id = parts.length > 1 ? parts[1] : '';
    final allowed = [
      'login',
      'signup',
      'changepass',
      'contact',
      'legal',
      'lang',
    ];
    Widget child;
    if (!widget.app.session.authenticated && !allowed.contains(page)) {
      child = const LoginPage();
    } else {
      child = switch (page) {
        'login' || 'lang' => const LoginPage(),
        'signup' => const SignupPage(),
        'changepass' => const PasswordPage(),
        'home' || 'folder' => const HomePage(),
        'my' || 'delivery' => const OrdersPage(),
        'detail' => id.isEmpty ? const OrdersPage() : DetailPage(id: id),
        'dboy' => id.isEmpty ? const OrdersPage() : CourierPage(id: id),
        'item' => const CatalogPage(),
        'product' => ProductPage(id: id.isEmpty || id == '0' ? null : id),
        'edit' => id.isEmpty ? const CatalogPage() : ProductPage(id: id),
        'addons' => id.isEmpty ? const CatalogPage() : AddonsPage(id: id),
        'category' => const CategoriesPage(),
        'account' => const AccountPage(),
        'delete-account' => const AccountDeletionPage(),
        'setting' => const SettingsPage(),
        'shipping' => const SettingsPage(shipping: true),
        'schedule' => const SchedulePage(),
        'plan' => const PlansPage(),
        'contact' => const ContactPage(),
        'legal' => LegalPage(id: id),
        _ => const HomePage(),
      };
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
          (widget.app.session.authenticated ? '/home' : '/login'),
      onGenerateRoute: route,
      builder: (context, child) => ResponsiveTextMedia(
        child: AppSystemFrame(
          modals: modals,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
}

class _Routes extends NavigatorObserver {
  String current = '/login';
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    current = route.settings.name ?? current;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    current = previousRoute?.settings.name ?? '/login';
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    current = newRoute?.settings.name ?? current;
  }
}
