import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_scope.dart';
import '../../controllers/app_controller.dart';
import '../../controllers/base_controller.dart';
import '../../config/system_ui.dart';
import '../../models/alert_message.dart';
import '../../models/json.dart';

const primary = Color(0xFF006B2D);
const dark = Color(0xFF03451F);
const muted = Color(0xFF5D7062);
const canvas = Color(0xFFFFFFFF);
const lime = Color(0xFFB7D600);
const soft = Color(0xFFEFF7D5);
const border = Color(0xFFE3EBD9);
const ink = Color(0xFF152B1C);
ThemeData appTheme() => ThemeData(
  useMaterial3: true,
  fontFamily: 'Plus Jakarta Sans',
  scaffoldBackgroundColor: canvas,
  colorScheme: ColorScheme.fromSeed(
    seedColor: primary,
    primary: primary,
    onPrimary: Colors.white,
    secondary: lime,
    onSecondary: dark,
    surface: Colors.white,
    onSurface: ink,
    outline: border,
  ),
  textTheme: ThemeData.light().textTheme.apply(
    fontFamily: 'Plus Jakarta Sans',
    bodyColor: ink,
    displayColor: ink,
  ),
  dividerColor: border,
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    indicatorColor: soft,
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        color: states.contains(WidgetState.selected) ? primary : muted,
      ),
    ),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: ink,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    systemOverlayStyle: appSystemOverlay,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFFF6F9F2),
    contentPadding: const EdgeInsets.all(16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFE3EBD9)),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFE3EBD9)),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      backgroundColor: primary,
      foregroundColor: Colors.white,
      textStyle: const TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      backgroundColor: const Color(0xFFEAF3E8),
      foregroundColor: dark,
      side: const BorderSide(color: Color(0xFFCCDCC8)),
      textStyle: const TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.white,
    selectedColor: primary,
    showCheckmark: false,
    side: const BorderSide(color: border),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    labelStyle: const TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: ink,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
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

void go(BuildContext context, String route, {bool root = false}) {
  if (root) {
    Navigator.of(context).pushNamedAndRemoveUntil(route, (_) => false);
  } else {
    Navigator.of(context).pushNamed(route);
  }
}

void notice(BuildContext context, Object? message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(alertMessageEs(message))));
Future<void> openLink(BuildContext context, Uri uri) async {
  if (!['http', 'https', 'tel', 'mailto'].contains(uri.scheme)) {
    notice(context, 'No se pudo abrir el enlace.');
    return;
  }
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) notice(context, 'No se pudo abrir el enlace.');
  } catch (_) {
    if (context.mounted) notice(context, 'No se pudo abrir el enlace.');
  }
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String text, {
  String action = 'Confirmar',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
Future<T?> appBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: builder,
);
Future<bool> act(
  BuildContext context,
  BaseController controller,
  Future<void> Function() action, {
  String? success,
}) async {
  final ok = await controller.run(action);
  if (context.mounted) {
    if (!ok && controller.error != null) notice(context, controller.error);
    if (ok && success != null) notice(context, success);
  }
  return ok;
}

class StoreBrand extends StatelessWidget {
  const StoreBrand({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SvgPicture.asset(
        'assets/brand/wordmark.svg',
        width: compact ? 140 : 230,
        height: compact ? 44 : 80,
        semanticsLabel: 'D’todo!',
      ),
      if (!compact)
        const Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text(
            'Tu tienda, en tus manos',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: dark,
            ),
          ),
        ),
    ],
  );
}

class Screen extends StatelessWidget {
  const Screen({
    super.key,
    required this.title,
    required this.child,
    this.tab,
    this.actions,
    this.footer,
  });
  final String title;
  final Widget child;
  final int? tab;
  final List<Widget>? actions;
  final Widget? footer;
  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final scale = MediaQuery.textScalerOf(context).scale(17);
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        toolbarHeight: landscape
            ? 56
            : (scale * (tab == null ? 3.3 : 4.4)).clamp(64, 112),
        automaticallyImplyLeading: false,
        leading: tab == null && Navigator.canPop(context)
            ? IconButton(
                tooltip: 'Volver',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => Navigator.maybePop(context),
              )
            : null,
        titleSpacing: tab == null ? null : 20,
        backgroundColor: Colors.white,
        foregroundColor: dark,
        shape: const Border(bottom: BorderSide(color: border)),
        title: tab == null
            ? Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: dark,
                  letterSpacing: -0.3,
                ),
              )
            : StoreHeader(title: title, compact: landscape),
        actions: actions,
      ),
      body: SafeArea(
        top: false,
        bottom: footer == null && tab == null,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: landscape ? double.infinity : 720,
            ),
            child: child,
          ),
        ),
      ),
      bottomNavigationBar: footer != null
          ? DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: border)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: footer,
                ),
              ),
            )
          : tab == null
          ? null
          : StoreNavigation(selectedIndex: tab!),
    );
  }
}

class StoreHeader extends StatelessWidget {
  const StoreHeader({super.key, required this.title, this.compact = false});
  final String title;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SvgPicture.asset(
                'assets/brand/wordmark.svg',
                width: compact ? 90 : 112,
                height: compact ? 26 : 36,
                fit: BoxFit.contain,
                semanticsLabel: 'D’todo!',
              ),
              if (!compact) ...[
                const SizedBox(height: 3),
                Text(
                  'Tienda · $title',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: 2,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: app.open ? soft : const Color(0xFFF0F3EE),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: app.open ? primary : muted,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        app.open ? 'Abierta' : 'Cerrada',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: dark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ...[
                const SizedBox(height: 4),
                Text(
                  string(app.user['name'], 'Mi tienda'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class StoreNavigation extends StatelessWidget {
  const StoreNavigation({super.key, required this.selectedIndex});
  final int selectedIndex;
  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          landscape ? 24 : 10,
          7,
          landscape ? 24 : 10,
          4,
        ),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
            side: const BorderSide(color: Color(0xFFDCE5DA)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                for (final entry in const [
                  (Icons.home_rounded, 'Inicio', '/home'),
                  (Icons.receipt_long_outlined, 'Pedidos', '/my'),
                  (Icons.restaurant_menu_outlined, 'Productos', '/item'),
                  (Icons.person_outline, 'Cuenta', '/account'),
                ].indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: selectedIndex == entry.$1,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(25),
                        onTap: () {
                          if (selectedIndex != entry.$1) {
                            go(context, entry.$2.$3, root: true);
                          }
                        },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: landscape ? 5 : 9,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  entry.$2.$1,
                                  size: landscape ? 19 : 23,
                                  color: selectedIndex == entry.$1
                                      ? primary
                                      : muted,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  entry.$2.$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: selectedIndex == entry.$1
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selectedIndex == entry.$1
                                        ? primary
                                        : muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18, top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: dark,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              subtitle!,
              style: const TextStyle(color: muted, height: 1.4),
            ),
          ),
      ],
    ),
  );
}

class Section extends StatelessWidget {
  const Section({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: border),
      ),
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    ),
  );
}

class Entry extends StatelessWidget {
  const Entry(
    this.controller,
    this.label, {
    super.key,
    this.required = false,
    this.secret = false,
    this.type,
    this.lines = 1,
    this.validator,
    this.enabled = true,
    this.hint,
  });
  final TextEditingController controller;
  final String label;
  final bool required, secret, enabled;
  final TextInputType? type;
  final int lines;
  final String? Function(String?)? validator;
  final String? hint;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      enabled: enabled,
      obscureText: secret,
      maxLines: secret ? 1 : lines,
      keyboardType: type,
      textCapitalization: type == TextInputType.emailAddress || secret
          ? TextCapitalization.none
          : TextCapitalization.sentences,
      autocorrect: !secret,
      enableSuggestions: !secret,
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator:
          validator ??
          (v) => required && (v ?? '').trim().isEmpty
              ? 'Completa este campo.'
              : null,
    ),
  );
}

class Info extends StatelessWidget {
  const Info(this.label, this.value, {super.key});
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: muted)),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value.trim().isEmpty ? '—' : value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class Empty extends StatelessWidget {
  const Empty(
    this.title, {
    super.key,
    this.detail,
    this.action,
    this.icon = Icons.inbox_outlined,
  });
  final String title;
  final String? detail;
  final Widget? action;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 48, color: muted),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: dark,
          ),
        ),
        if (detail != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              detail!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted),
            ),
          ),
        if (action != null)
          Padding(padding: const EdgeInsets.only(top: 12), child: action!),
      ],
    ),
  );
}

class RemoteImage extends StatelessWidget {
  const RemoteImage(
    this.url, {
    super.key,
    this.size = 64,
    this.icon = Icons.storefront_outlined,
  });
  final String url;
  final double size;
  final IconData icon;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => SizedBox(
        width: size,
        height: size,
        child: ColoredBox(
          color: soft,
          child: Icon(icon, color: primary, size: size * .45),
        ),
      ),
    ),
  );
}

class StatusTag extends StatelessWidget {
  const StatusTag(this.text, {super.key, this.active = false});
  final String text;
  final bool active;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: active ? soft : const Color(0xFFF0F2F0),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: active ? dark : muted,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class ManagedView<T extends BaseController> extends StatefulWidget {
  const ManagedView({
    super.key,
    required this.create,
    required this.load,
    required this.builder,
    this.poll = false,
    this.refreshable = true,
  });
  final T Function(AppController) create;
  final Future<bool> Function(T) load;
  final Widget Function(BuildContext, T) builder;
  final bool poll, refreshable;
  @override
  State<ManagedView<T>> createState() => _ManagedViewState<T>();
}

class _ManagedViewState<T extends BaseController>
    extends State<ManagedView<T>> {
  T? controller;
  Timer? timer;
  AppController? appController;
  bool loaded = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (controller != null) return;
    final app = AppScope.read(context);
    appController = app;
    if (widget.poll) app.orderUpdates.addListener(notificationReceived);
    controller = widget.create(app)..addListener(changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
    if (widget.poll) {
      timer = Timer.periodic(
        Duration(
          seconds: app.config.integer('POLL_SECONDS', 15).clamp(10, 300),
        ),
        (_) {
          if (mounted &&
              app.foreground &&
              (ModalRoute.of(context)?.isCurrent ?? false)) {
            reload();
          }
        },
      );
    }
  }

  void notificationReceived() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) reload();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> reload() async {
    if (!mounted) return;
    await widget.load(controller!);
    if (mounted) setState(() => loaded = true);
  }

  @override
  void dispose() {
    timer?.cancel();
    appController?.orderUpdates.removeListener(notificationReceived);
    controller?.removeListener(changed);
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const Center(child: CircularProgressIndicator());
    final c = controller!;
    return Column(
      children: [
        if (c.busy) const LinearProgressIndicator(),
        if (c.error != null)
          MaterialBanner(
            content: Text(c.error!),
            actions: [
              TextButton(
                onPressed: c.busy ? null : reload,
                child: const Text('Reintentar'),
              ),
            ],
          ),
        Expanded(
          child: widget.refreshable
              ? RefreshIndicator(
                  onRefresh: reload,
                  child: widget.builder(context, c),
                )
              : widget.builder(context, c),
        ),
      ],
    );
  }
}
