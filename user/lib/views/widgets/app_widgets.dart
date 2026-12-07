import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:user_app_flutter/app/app_scope.dart';

import '../../controllers/app_controller.dart';
import '../../config/system_ui.dart';
import '../../models/json.dart';
import '../../models/alert_message.dart';

const brandPrimary = Color(0xFF006B2D);
const brandDark = Color(0xFF03451F);
const brandLime = Color(0xFFB7D600);
const brandSoft = Color(0xFFEFF7D5);
const brandBorder = Color(0xFFE3EBD9);
const ink = Color(0xFF152B1C);
const muted = Color(0xFF5D7062);
const canvas = Color(0xFFFFFFFF);

ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Plus Jakarta Sans',
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(
    seedColor: brandPrimary,
    primary: brandPrimary,
    onPrimary: Colors.white,
    secondary: brandLime,
    onSecondary: brandDark,
    onSurface: ink,
    outline: brandBorder,
    surface: Colors.white,
  ),
  textTheme: ThemeData.light().textTheme.apply(
    fontFamily: 'Plus Jakarta Sans',
    bodyColor: ink,
    displayColor: ink,
  ),
  dividerColor: brandBorder,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: ink,
    elevation: 0,
    centerTitle: true,
    titleTextStyle: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: 17,
      fontWeight: FontWeight.w700,
      color: ink,
    ),
    systemOverlayStyle: appSystemOverlay,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF6F9F2),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFE3EBD9)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFE3EBD9)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: brandPrimary),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: brandPrimary,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 48),
      textStyle: const TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: Color(0xFFE3EBD9)),
    ),
  ),
);

class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.width = 180});
  final double width;
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'D’todo! Delivery Huancayo',
    image: true,
    child: AppImage(
      'assets/brand/wordmark.svg',
      width: width,
      height: width / 3,
      fit: BoxFit.contain,
    ),
  );
}

void go(
  BuildContext context,
  String route, {
  Object? arguments,
  bool root = false,
}) {
  if (root) {
    Navigator.of(context)
        .pushNamedAndRemoveUntil(route, (_) => false, arguments: arguments);
  } else {
    Navigator.of(context).pushNamed(route, arguments: arguments);
  }
}

void back(BuildContext context, [String fallback = '/home']) {
  if (Navigator.canPop(context)) {
    Navigator.pop(context);
  } else {
    go(context, fallback, root: true);
  }
}

void toast(BuildContext context, dynamic message) {
  if (!context.mounted || !present(message)) return;
  final translated = alertMessageEs(message);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          translated,
          style: const TextStyle(
            color: ink,
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.white,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: brandPrimary),
        ),
        duration: const Duration(seconds: 3),
      ),
    );
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String message, {
  String action = 'Sí',
  String cancel = 'Cancelar',
}) async {
  FocusScope.of(context).unfocus();
  final restoreBars = dimSystemBarsForModal(context);
  try {
    final route = DialogRoute<bool>(
      context: context,
      barrierColor: appModalScrim,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text(
          alertMessageEs(title),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
        content: Text(
          alertMessageEs(message),
          style: const TextStyle(fontSize: 14, height: 1.5, color: muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    final result = await Navigator.of(context, rootNavigator: true).push(route);
    await route.completed;
    return result ?? false;
  } finally {
    restoreBars();
  }
}

Future<void> openLink(BuildContext context, Uri uri) async {
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      toast(context, 'No se pudo abrir el enlace.');
    }
  } catch (_) {
    if (context.mounted) toast(context, 'No se pudo abrir el enlace.');
  }
}

Future<void> openStore(
  BuildContext context,
  Json store, {
  bool requireOpen = false,
  dynamic type = 0,
}) async {
  if (requireOpen && !truth(store['open'])) return;
  if (context.mounted) go(context, '/item/${store['id']}/$type');
}

final appRouteObserver = RouteObserver<PageRoute<dynamic>>();

mixin PageActions<T extends StatefulWidget> on State<T> implements RouteAware {
  PageRoute<dynamic>? _observedRoute;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic> && route != _observedRoute) {
      appRouteObserver.unsubscribe(this);
      _observedRoute = route;
      appRouteObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    appRouteObserver.unsubscribe(this);
    super.dispose();
  }

  @override
  void didPush() {}
  @override
  void didPop() {}
  @override
  void didPushNext() {}
  @override
  void didPopNext() {}

  bool busy = false;
  String? error;
  late final AppController _app = AppScope.read(context);
  AppController get app => _app;
  Future<void> perform(
    Future<void> Function() action, {
    bool silent = false,
  }) async {
    if (!mounted || busy) return;
    if (mounted) {
      setState(() {
        busy = true;
        if (!silent) error = null;
      });
    }
    try {
      await action();
    } catch (exception) {
      if (mounted && !silent) {
        setState(() => error = alertMessageEs(exception));
        toast(context, error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.title,
    this.appBar,
    required this.child,
    this.footer,
    this.nav = true,
    this.brandHeader = false,
    this.actions,
    this.padding = false,
  });
  final String? title;
  final PreferredSizeWidget? appBar;
  final Widget child;
  final Widget? footer;
  final bool nav, brandHeader, padding;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: canvas,
    appBar:
        appBar ??
        (title == null
            ? null
            : AppBar(
                title: Text(title!, maxLines: 2, textAlign: TextAlign.center),
                toolbarHeight:
                    (MediaQuery.textScalerOf(context).scale(17) * 3.3).clamp(
                      56,
                      112,
                    ),
                leading: IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => back(context),
                ),
                actions: actions,
                backgroundColor: brandHeader ? brandPrimary : null,
                foregroundColor: brandHeader ? Colors.white : null,
                titleTextStyle: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: brandHeader ? Colors.white : ink,
                ),
              )),
    body: SafeArea(
      top: title == null && appBar == null,
      bottom: false,
      child: padding
          ? Padding(padding: const EdgeInsets.all(20), child: child)
          : child,
    ),
    bottomNavigationBar: footer != null
        ? Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: footer,
              ),
            ),
          )
        : nav
        ? const GlobalNav()
        : null,
  );
}

class GlobalNav extends StatelessWidget {
  const GlobalNav({super.key});
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final route = ModalRoute.of(context)?.settings.name ?? '';
    final account = ['/account', '/my', '/done'].any(route.startsWith);
    Widget tab(IconData icon, String label, String target, bool active) =>
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(25),
            onTap: () {
              if (target == '/cart' && !app.storage.authenticated) {
                toast(context, 'Inicia sesión para acceder al carrito.');
                return;
              }
              if (route == target) return;
              go(
                context,
                target == '/account' && !app.storage.authenticated
                    ? '/login'
                    : target,
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Badge(
                    isLabelVisible: target == '/cart' && app.cartCount > 0,
                    label: Text('${app.cartCount}'),
                    child: Icon(
                      icon,
                      size: 23,
                      color: active ? brandPrimary : muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? brandPrimary : muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 7, 10, 0),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0xFFDCE5DA)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A03451F),
              blurRadius: 6,
              offset: Offset(0, -1),
            ),
          ],
        ),
        child: Row(
          children: [
            tab(Icons.home_rounded, 'Inicio', '/home', route == '/home'),
            tab(
              Icons.card_giftcard,
              'Promociones',
              '/promos',
              route == '/promos',
            ),
            tab(
              Icons.shopping_cart_outlined,
              'Carrito',
              '/cart',
              route == '/cart',
            ),
            tab(Icons.person_outline, 'Cuenta', '/account', account),
            if (route != '/login')
              tab(Icons.search, 'Buscar', '/search', route == '/search'),
          ],
        ),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.subtitle, this.size = 25});
  final String title;
  final String? subtitle;
  final double size;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            height: 1.25,
            color: ink,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              subtitle!,
              style: const TextStyle(fontSize: 13, color: muted, height: 1.6),
            ),
          ),
      ],
    ),
  );
}

class Section extends StatelessWidget {
  const Section({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 7),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(padding: padding, child: child),
    ),
  );
}

class ActionButton extends StatelessWidget {
  const ActionButton(
    this.label, {
    super.key,
    this.onPressed,
    this.busy = false,
    this.icon,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              width: 23,
              height: 23,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: Text(label, textAlign: TextAlign.center)),
                if (icon != null) ...[const SizedBox(width: 12), Icon(icon)],
              ],
            ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.title, {
    super.key,
    this.description,
    this.icon = Icons.shopping_bag_outlined,
    this.action,
    this.actionLabel = 'Explorar tiendas',
  });
  final String title;
  final String? description;
  final IconData icon;
  final VoidCallback? action;
  final String actionLabel;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 50),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 72, color: brandPrimary.withValues(alpha: .3)),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          if (description != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                description!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted, height: 1.6),
              ),
            ),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: 15),
              child: ActionButton(actionLabel, onPressed: action),
            ),
        ],
      ),
    ),
  );
}

class LoadError extends StatelessWidget {
  const LoadError(this.message, this.retry, {super.key});
  final String message;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => EmptyState(
    alertMessageEs(message),
    icon: Icons.wifi_off,
    action: retry,
    actionLabel: 'Reintentar',
  );
}

class AppImage extends StatelessWidget {
  const AppImage(
    this.source, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback = 'upload/default/storedefault.png',
    this.radius = 0,
  });
  final dynamic source;
  final double? width, height;
  final BoxFit fit;
  final String fallback;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final config = AppScope.of(context).config;
    final url = config.assetUrl(source, config.assetUrl(fallback));
    Widget placeholder() => Container(
      width: width,
      height: height,
      color: const Color(0xFFEFF7D5),
      child: const Icon(Icons.image_outlined, color: muted),
    );
    Widget imageFor(String value, bool retry) {
      Widget failed(BuildContext _, Object error, StackTrace? stack) =>
          retry && value != config.assetUrl(fallback)
          ? imageFor(config.assetUrl(fallback), false)
          : placeholder();
      if (value.endsWith('.svg')) {
        return value.startsWith('assets/')
            ? SvgPicture.asset(
                value,
                width: width,
                height: height,
                fit: fit,
                placeholderBuilder: (_) => placeholder(),
              )
            : SvgPicture.network(
                value,
                width: width,
                height: height,
                fit: fit,
                placeholderBuilder: (_) => placeholder(),
              );
      }
      if (value.startsWith('data:')) {
        try {
          return Image.memory(
            base64Decode(value.split(',').last),
            width: width,
            height: height,
            fit: fit,
            errorBuilder: failed,
          );
        } catch (_) {
          return placeholder();
        }
      }
      return value.startsWith('assets/')
          ? Image.asset(
              value,
              width: width,
              height: height,
              cacheWidth: (width == null || !width!.isFinite)
                  ? null
                  : (width! * MediaQuery.devicePixelRatioOf(context)).ceil(),
              gaplessPlayback: true,
              fit: fit,
              errorBuilder: failed,
            )
          : Image.network(
              value,
              width: width,
              height: height,
              cacheWidth: (width == null || !width!.isFinite)
                  ? null
                  : (width! * MediaQuery.devicePixelRatioOf(context)).ceil(),
              gaplessPlayback: true,
              fit: fit,
              errorBuilder: failed,
            );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: imageFor(url, true),
    );
  }
}

class AppField extends StatefulWidget {
  const AppField(
    this.controller,
    this.label, {
    super.key,
    this.password = false,
    this.required = false,
    this.keyboard,
    this.icon,
    this.lines = 1,
    this.onChanged,
    this.readOnly = false,
    this.maxLength,
    this.focusNode,
    this.textInputAction,
    this.onSubmitted,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });
  final TextEditingController controller;
  final String label;
  final bool password, required, readOnly;
  final TextInputType? keyboard;
  final IconData? icon;
  final int lines;
  final int? maxLength;
  final FocusNode? focusNode;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool autocorrect, enableSuggestions;
  final ValueChanged<String>? onChanged;
  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool show = false;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      autocorrect:
          widget.password ||
              widget.keyboard == TextInputType.number ||
              widget.keyboard?.index == TextInputType.number.index
          ? false
          : widget.autocorrect,
      enableSuggestions:
          widget.password ||
              widget.keyboard?.index == TextInputType.number.index
          ? false
          : widget.enableSuggestions,
      readOnly: widget.readOnly,
      obscureText: widget.password && !show,
      keyboardType: widget.keyboard,
      maxLines: widget.password ? 1 : widget.lines,
      maxLength: widget.maxLength,
      onChanged: widget.onChanged,
      validator: (value) =>
          widget.required && (value == null || value.trim().isEmpty)
          ? 'Completa este campo'
          : null,
      decoration: InputDecoration(
        labelText: widget.label,
        counterText: '',
        prefixIcon: widget.icon == null
            ? null
            : Icon(widget.icon, size: 20, color: muted),
        suffixIcon: widget.password
            ? IconButton(
                onPressed: () => setState(() => show = !show),
                icon: Icon(
                  show
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              )
            : null,
      ),
    ),
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow(
    this.label,
    this.value, {
    super.key,
    this.icon,
    this.onTap,
    this.trailing,
  });
  final String label, value;
  final IconData? icon;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    leading: icon == null
        ? null
        : Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: brandPrimary.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: brandPrimary),
          ),
    title: Text(
      label,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
    subtitle: value.isEmpty
        ? null
        : Text(value, style: const TextStyle(fontSize: 12, color: muted)),
    trailing:
        trailing ??
        (onTap == null ? null : const Icon(Icons.chevron_right, color: muted)),
    onTap: onTap,
  );
}

class TotalRow extends StatelessWidget {
  const TotalRow(this.label, this.value, {super.key, this.total = false});
  final String label, value;
  final bool total;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: total ? 17 : 13,
              fontWeight: total ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: total ? 21 : 13,
            color: total ? brandPrimary : ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}
