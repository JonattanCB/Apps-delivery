import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_scope.dart';
import '../../controllers/app_controller.dart';
import '../../controllers/base_controller.dart';
import '../../config/system_ui.dart';
import '../../models/alert_message.dart';

const primary = Color(0xFF006B2D);
const dark = Color(0xFF03451F);
const muted = Color(0xFF5D7062);
const canvas = Color(0xFFF3F7F2);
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
TextStyle filterLabel(bool selected) => TextStyle(
  fontFamily: 'Plus Jakarta Sans',
  color: selected ? Colors.white : dark,
  fontSize: 12,
  fontWeight: FontWeight.w700,
);

void go(BuildContext context, String route, {bool root = false}) {
  if (root) {
    Navigator.of(context).pushNamedAndRemoveUntil(route, (_) => false);
  } else {
    Navigator.of(context).pushNamed(route);
  }
}

void notice(BuildContext context, Object? text) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(alertMessageEs(text))));
Future<void> openLink(BuildContext context, Uri uri) async {
  if (!['https', 'http', 'tel', 'mailto'].contains(uri.scheme)) {
    notice(context, 'No se pudo abrir el enlace.');
    return;
  }
  try {
    if (!await launchUrl(
          uri,
          mode: uri.scheme.startsWith('http')
              ? LaunchMode.externalApplication
              : LaunchMode.platformDefault,
        ) &&
        context.mounted) {
      notice(context, 'No se pudo abrir el enlace.');
    }
  } catch (_) {
    if (context.mounted) notice(context, 'No se pudo abrir el enlace.');
  }
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String message, {
  String action = 'Confirmar',
}) async {
  final restore = dimSystemBarsForModal(context);
  final route = DialogRoute<bool>(
    context: context,
    barrierColor: appModalScrim,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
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
  );
  try {
    final answer = await Navigator.of(context).push(route);
    await route.completed;
    return answer ?? false;
  } finally {
    restore();
  }
}

Future<T?> appBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) async {
  final restore = dimSystemBarsForModal(context);
  final route = ModalBottomSheetRoute<T>(
    builder: builder,
    isScrollControlled: false,
    modalBarrierColor: appModalScrim,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: Navigator.of(context).context,
    ),
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
  );
  try {
    final value = await Navigator.of(context).push(route);
    await route.completed;
    return value;
  } finally {
    restore();
  }
}

Future<bool> act(
  BuildContext context,
  BaseController controller,
  Future<void> Function() action, {
  String? success,
}) async {
  final result = await controller.run(action);
  if (context.mounted) {
    if (!result && controller.error != null) {
      notice(context, controller.error);
      controller.dismissError();
    } else if (result && success != null) {
      notice(context, success);
    }
  }
  return result;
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
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: isLandscape
            ? (MediaQuery.textScalerOf(context).scale(17) *
                      (tab == null ? 2.6 : 2.8))
                  .clamp(44, 56)
            : (MediaQuery.textScalerOf(context).scale(17) *
                      (tab == null ? 3.3 : 4.2))
                  .clamp(56, 112),
        automaticallyImplyLeading: tab == null,
        titleSpacing: tab == null ? null : 16,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.white,
        shape: const Border(
          bottom: BorderSide(color: Color(0xFFE4EDE0), width: 1),
        ),
        title: tab != null
            ? const CourierHeader()
            : Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: dark,
                  letterSpacing: -0.3,
                ),
              ),
        actions: actions,
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isLandscape ? double.infinity : 720,
            ),
            child: child,
          ),
        ),
      ),
      bottomNavigationBar: footer != null
          ? SafeArea(
              child: Padding(padding: const EdgeInsets.all(16), child: footer),
            )
          : tab == null
          ? null
          : RiderNavigation(selectedIndex: tab!),
    );
  }
}

class CourierHeader extends StatefulWidget {
  const CourierHeader({super.key});
  @override
  State<CourierHeader> createState() => _CourierHeaderState();
}

class _CourierHeaderState extends State<CourierHeader> {
  bool busy = false;
  Future<void> toggle() async {
    final app = AppScope.read(context);
    final value = !app.online;
    if (value &&
        !await confirm(
          context,
          'Conectarte para repartir',
          'Compartiremos tu ubicación mientras estés conectado y la app esté abierta para encontrar pedidos y actualizar tu ruta.',
          action: 'Conectarme',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    try {
      await app.setOnline(value);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final isOnline = app.online;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: isLandscape ? 1 : 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: isLandscape
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          label: 'Dtodo',
                          image: true,
                          child: SvgPicture.asset(
                            'assets/brand/wordmark.svg',
                            width: 90,
                            height: 26,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: soft,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'REPARTIDOR',
                            style: TextStyle(
                              color: primary,
                              fontSize: 8.5,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          label: 'Dtodo',
                          image: true,
                          child: SvgPicture.asset(
                            'assets/brand/wordmark.svg',
                            width: 104,
                            height: 32,
                            fit: BoxFit.contain,
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: soft,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'REPARTIDOR',
                            style: TextStyle(
                              color: primary,
                              fontSize: 8.5,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            toggled: isOnline,
            button: true,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                color: isOnline
                    ? const Color(0xFFEAF5EC)
                    : const Color(0xFFF5F7F5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isOnline
                      ? const Color(0xFFB8DAC0)
                      : const Color(0xFFDCE2DA),
                  width: 1,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: busy ? null : toggle,
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6.5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (busy)
                          const SizedBox(
                            width: 8,
                            height: 8,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: muted,
                            ),
                          )
                        else
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: isOnline
                                  ? const Color(0xFF168039)
                                  : const Color(0xFF8C9B90),
                              shape: BoxShape.circle,
                            ),
                          ),
                        const SizedBox(width: 7),
                        Text(
                          busy
                              ? 'Espera…'
                              : isOnline
                              ? 'Conectado'
                              : 'Desconectado',
                          style: TextStyle(
                            color: isOnline
                                ? const Color(0xFF0F5B28)
                                : const Color(0xFF4A5C50),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1,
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
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile(
    this.label,
    this.value,
    this.icon, {
    super.key,
    this.accent,
    this.onTap,
  });
  final String label, value;
  final IconData icon;
  final Color? accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent = accent ?? primary;
    final tile = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: dark.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: soft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: effectiveAccent, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: dark,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.3,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: tile,
        ),
      );
    }
    return tile;
  }
}

class PageIntro extends StatelessWidget {
  const PageIntro(this.title, this.subtitle, {super.key});
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: dark,
            fontSize: 25,
            height: 1.25,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(color: muted, fontSize: 13, height: 1.5),
        ),
      ],
    ),
  );
}

class RiderNavigation extends StatelessWidget {
  const RiderNavigation({super.key, required this.selectedIndex});
  final int selectedIndex;
  @override
  Widget build(BuildContext context) {
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return Container(
      margin: EdgeInsets.fromLTRB(
        isLandscape ? 24 : 10,
        isLandscape ? 3 : 7,
        isLandscape ? 24 : 10,
        0,
      ),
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
          for (final entry in const [
            (Icons.home_rounded, 'Inicio', '/home/0'),
            (Icons.receipt_long_outlined, 'Pedidos', '/my'),
            (Icons.account_balance_wallet_outlined, 'Billetera', '/earn'),
            (Icons.person_outline, 'Mi perfil', '/account'),
          ].indexed)
            Expanded(
              child: Semantics(
                selected: entry.$1 == selectedIndex,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(25),
                  onTap: () {
                    if (entry.$1 != selectedIndex) {
                      go(context, entry.$2.$3, root: true);
                    }
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: isLandscape ? 4.5 : 9,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          entry.$2.$1,
                          size: isLandscape ? 19 : 23,
                          color: entry.$1 == selectedIndex ? primary : muted,
                        ),
                        SizedBox(height: isLandscape ? 1 : 3),
                        Text(
                          entry.$2.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: isLandscape ? 9 : 10,
                            fontWeight: entry.$1 == selectedIndex
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: entry.$1 == selectedIndex ? primary : muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Section extends StatelessWidget {
  const Section({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 8),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Padding(padding: const EdgeInsets.all(18), child: child),
    ),
  );
}

class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.subtitle});
  final String title;
  final String? subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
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
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              subtitle!,
              style: const TextStyle(color: muted, height: 1.5),
            ),
          ),
      ],
    ),
  );
}

class Info extends StatelessWidget {
  const Info(this.title, this.value, {super.key, this.icon, this.onTap});
  final String title, value;
  final IconData? icon;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    leading: icon == null
        ? null
        : Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: .07),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: primary),
          ),
    title: Text(
      title,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    ),
    subtitle: value.isEmpty
        ? null
        : Text(
            value,
            style: const TextStyle(fontSize: 12, color: muted, height: 1.5),
          ),
    trailing: onTap == null ? null : const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class Total extends StatelessWidget {
  const Total(this.label, this.value, {super.key, this.emphasis = false});
  final String label, value;
  final bool emphasis;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: emphasis ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: primary,
              fontSize: emphasis ? 20 : 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

class Entry extends StatefulWidget {
  const Entry(
    this.controller,
    this.label, {
    super.key,
    this.hint,
    this.secret = false,
    this.required = false,
    this.type,
    this.validator,
    this.action,
    this.onSubmit,
    this.onChanged,
  });
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool secret, required;
  final TextInputType? type;
  final String? Function(String?)? validator;
  final TextInputAction? action;
  final ValueChanged<String>? onSubmit, onChanged;
  @override
  State<Entry> createState() => _EntryState();
}

class _EntryState extends State<Entry> {
  bool visible = false;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: widget.controller,
      obscureText: widget.secret && !visible,
      keyboardType: widget.type,
      textInputAction: widget.action,
      onFieldSubmitted: widget.onSubmit,
      onChanged: widget.onChanged,
      autocorrect:
          !widget.secret && widget.type?.index != TextInputType.number.index,
      enableSuggestions:
          !widget.secret && widget.type?.index != TextInputType.number.index,
      validator:
          widget.validator ??
          (v) => widget.required && (v == null || v.trim().isEmpty)
              ? 'Completa este campo'
              : null,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        suffixIcon: widget.secret
            ? IconButton(
                tooltip: visible ? 'Ocultar contraseña' : 'Mostrar contraseña',
                onPressed: () => setState(() => visible = !visible),
                icon: Icon(
                  visible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null,
      ),
    ),
  );
}

class Empty extends StatelessWidget {
  const Empty(
    this.title, {
    super.key,
    this.subtitle,
    this.icon = Icons.inbox_outlined,
  });
  final String title;
  final String? subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(color: soft, shape: BoxShape.circle),
          child: Icon(icon, size: 34, color: primary),
        ),
        Heading(title, subtitle: subtitle),
      ],
    ),
  );
}

class HeroCard extends StatelessWidget {
  const HeroCard(
    this.title,
    this.amount, {
    super.key,
    this.subtitle,
    this.badge,
    this.badgeIcon,
    this.icon,
    this.trailing,
    this.bottom,
    this.onTap,
  });

  final String title, amount;
  final String? subtitle;
  final String? badge;
  final IconData? badgeIcon;
  final IconData? icon;
  final Widget? trailing;
  final Widget? bottom;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cardBody = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF023618), Color(0xFF005824), Color(0xFF007532)],
          stops: [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF003816).withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Decorative background glowing circular elements
            Positioned(
              right: -30,
              top: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: lime.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              right: 15,
              bottom: -20,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.05),
                    width: 20,
                  ),
                ),
              ),
            ),
            if (icon != null)
              Positioned(
                right: 12,
                top: 24,
                child: Icon(
                  icon,
                  size: 96,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            // Card Content
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: (badge != null || badgeIcon != null)
                            ? Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(30),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.2,
                                      ),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (badgeIcon != null) ...[
                                        Icon(badgeIcon, color: lime, size: 13),
                                        const SizedBox(width: 5),
                                      ],
                                      Flexible(
                                        child: Text(
                                          (badge ?? title).toUpperCase(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                      ),
                      if (trailing != null) ...[
                        const SizedBox(width: 8),
                        trailing!,
                      ],
                    ],
                  ),
                  if (badge != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ] else
                    const SizedBox(height: 14),
                  Text(
                    amount,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.6,
                      height: 1.15,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: lime.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: lime,
                            size: 11,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            subtitle!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (bottom != null) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.12),
                          width: 1,
                        ),
                      ),
                      child: bottom!,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: onTap != null
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(26),
                child: cardBody,
              ),
            )
          : cardBody,
    );
  }
}

class RemoteImage extends StatelessWidget {
  const RemoteImage(
    this.source, {
    super.key,
    this.size = 64,
    this.fallback = 'upload/default/deliverydefault.png',
  });
  final dynamic source;
  final double size;
  final String fallback;
  @override
  Widget build(BuildContext context) {
    final url = AppScope.of(context).config.asset(source, fallback: fallback);
    final placeholder = Container(
      color: primary.withValues(alpha: .08),
      child: const Icon(Icons.person_outline, color: primary),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        width: size,
        height: size,
        child: url.startsWith('assets/')
            ? Image.asset(
                url,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                gaplessPlayback: true,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              )
            : Image.network(
                url,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                    .ceil(),
                gaplessPlayback: true,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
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
  AppController? pushApp;
  bool loaded = false;
  Widget? content;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (controller != null) return;
    final app = AppScope.read(context);
    pushApp = app;
    if (widget.poll) app.orderUpdates.addListener(pushReceived);
    controller = widget.create(app);
    controller!.addListener(changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => reload());
    if (widget.poll) {
      timer = Timer.periodic(
        Duration(
          seconds: app.config.integer('POLL_SECONDS', 15).clamp(10, 300),
        ),
        (_) {
          if (mounted &&
              app.foreground &&
              (ModalRoute.of(context)?.isCurrent ?? false) &&
              FocusManager.instance.primaryFocus?.context
                      ?.findAncestorWidgetOfExactType<TextField>() ==
                  null) {
            reload();
          }
        },
      );
    }
  }

  @override
  void didUpdateWidget(covariant ManagedView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.builder != widget.builder) content = null;
  }

  void pushReceived() {
    if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) reload();
  }

  void changed() {
    content = null;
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
    pushApp?.orderUpdates.removeListener(pushReceived);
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
                  child: content ??= widget.builder(context, c),
                )
              : content ??= widget.builder(context, c),
        ),
      ],
    );
  }
}

/// Shared customer wordmark with a separate, explicit courier role marker.
class RiderBrand extends StatelessWidget {
  const RiderBrand({super.key, this.onDark = false, this.width = 250});
  final bool onDark;
  final double width;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: SvgPicture.asset(
          'assets/brand/wordmark.svg',
          width: width,
          height: width / 3,
          fit: BoxFit.contain,
          semanticsLabel: 'D’todo! Delivery Huancayo',
        ),
      ),
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: onDark ? lime : soft,
          borderRadius: BorderRadius.circular(30),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delivery_dining_outlined, size: 20, color: dark),
            SizedBox(width: 8),
            Text(
              'REPARTIDOR',
              style: TextStyle(
                color: dark,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
