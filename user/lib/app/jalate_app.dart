import '../views/account/account_deletion_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../controllers/app_controller.dart';
import '../config/system_ui.dart';
import '../models/json.dart';
import '../views/account/account.dart';
import '../views/auth/auth.dart';
import '../views/cart/cart.dart';
import '../views/catalog/catalog.dart';
import '../views/checkout/checkout.dart';
import '../views/information/information.dart';
import '../views/location/location.dart';
import '../views/misc/legacy_folder_page.dart';
import '../views/orders/orders.dart';
import '../views/widgets/app_widgets.dart';
import 'app_scope.dart';
import 'navigation.dart';

class JalateApp extends StatefulWidget {
  const JalateApp({
    super.key,
    required this.state,
    this.initialRoute = '/splash',
  });
  final AppController state;
  final String initialRoute;
  @override
  State<JalateApp> createState() => _JalateAppState();
}

class _JalateAppState extends State<JalateApp> with WidgetsBindingObserver {
  final navigator = GlobalKey<NavigatorState>();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.notificationOpens.addListener(openNotification);
    if (state.notificationOpens.value > 0) openNotification();
  }

  void openNotification() {
    if (state.notificationOpens.value == 0) return;
    state.notificationOpens.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && state.storage.authenticated) {
        navigator.currentState?.pushNamed('/my?type=running');
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) state.notifications.changed();
  }

  final modals = SystemModalObserver();
  AppController get state => widget.state;
  String get initialRoute => widget.initialRoute;
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    state.notificationOpens.removeListener(openNotification);
    modals.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: MaterialApp(
      navigatorKey: navigator,
      title: 'D’todo! Delivery Huancayo',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      builder: (context, child) {
        return ResponsiveTextMedia(
          child: AppSystemFrame(modals: modals, child: child!),
        );
      },
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      initialRoute: initialRoute,
      onGenerateInitialRoutes: (name) => [routeFor(RouteSettings(name: name))],
      navigatorObservers: [appRouteObserver, modals],
      onGenerateRoute: routeFor,
    ),
  );

  Route<dynamic> routeFor(RouteSettings settings) {
    final uri = Uri.parse(settings.name ?? '/splash');
    final parts = uri.pathSegments;
    final route = parts.firstOrNull ?? 'splash';
    final id = parts.length > 1 ? parts[1] : '';
    final arguments = object(settings.arguments);
    final page = switch (route) {
      'splash' => const SplashPage(),
      'welcome' => const WelcomePage(),
      'city' || 'lang' => const LocationPage(),
      'home' => const HomePage(),
      'login' => const LoginPage(),
      'signup' => const SignupPage(),
      'forgot' => const ForgotPage(),
      'promos' => const StoreListPage(),
      'view' => StoreListPage(categoryId: id),
      'search' => const SearchPage(),
      'item' => StorePage(id: id, type: parts.length > 2 ? parts[2] : '0'),
      'info' => const StoreInfoPage(),
      'option' => ProductOptionsPage(item: object(arguments['item'])),
      'cart' => const CartPage(),
      'offer' => const OffersPage(),
      'note' => NotePage(initial: state.storage.get('cooking_notes')),
      'checkout' => const CheckoutPage(),
      'address' => const LocationPage(saveToAccount: true),
      'select-address' => AddressSelectionPage(
        addresses: rows(arguments['address']),
      ),
      'payment' => PaymentPage(
        total: number(arguments['total']),
        wallet: number(arguments['wallet']),
        initial: arguments,
      ),
      'tip' => TipPage(
        tips: arguments['tips'] is List
            ? values(arguments['tips']).map((v) => string(v)).toList()
            : const ['5', '10', '15', '20', '25'],
        selected: number(arguments['filterPress']),
      ),
      'account' => const AccountPage(),
      'delete-account' => const AccountDeletionPage(),
      'setting' => const SettingsPage(),
      'menu' => const MenuPage(),
      'my' => OrdersPage(type: uri.queryParameters['type'] ?? 'all'),
      'done' => const OrdersPage(running: true),
      'detail' => OrderDetailPage(id: id),
      'rate' => RatePage(id: id),
      'about' => const AboutPage(),
      'faq' => const FaqPage(),
      'contact' => const ContactPage(),
      'chat' => const AppPage(title: 'chat', child: SizedBox.shrink()),
      'folder' => LegacyFolderPage(title: id),
      _ => const SplashPage(),
    };
    return animatedPageRoute<void>(
      settings: settings,
      builder: (_) => page,
      fadeOnly: arguments['splash_fade'] == true,
      instant: route == 'splash' || arguments['splash_instant'] == true,
    );
  }
}
