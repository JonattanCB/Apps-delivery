import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const appSystemOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarIconBrightness: Brightness.light,
  systemNavigationBarDividerColor: Colors.transparent,
  systemStatusBarContrastEnforced: false,
  systemNavigationBarContrastEnforced: false,
);

const appModalScrim = Color(0x8A000000);

/// Track blocking popup routes globally, including their closing transitions.
class SystemModalObserver extends NavigatorObserver with ChangeNotifier {
  final Set<ModalRoute<dynamic>> _routes = {};
  bool _disposed = false;
  bool get blocking => _routes.isNotEmpty;
  Color get scrim => _routes.fold(
    Colors.transparent,
    (color, route) => Color.alphaBlend(route.barrierColor!, color),
  );

  void _track(Route<dynamic>? route) {
    if (route is! PopupRoute<dynamic> ||
        route.barrierColor == null ||
        route.barrierColor!.a == 0 ||
        !_routes.add(route)) {
      return;
    }
    notifyListeners();
    route.completed.then((_) {
      if (_disposed) return;
      if (_routes.remove(route)) notifyListeners();
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _track(route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _track(newRoute);
  @override
  void dispose() {
    _disposed = true;
    _routes.clear();
    super.dispose();
  }
}

/// Dim system insets together with a modal barrier, including edge-to-edge.
VoidCallback dimSystemBarsForModal(BuildContext context) =>
    context.getInheritedWidgetOfExactType<_SystemModalScope>()?.begin() ??
    () {};

/// Enforce white system status and navigation bars (e.g. for photo / gallery selection).
VoidCallback requestWhiteSystemBars(BuildContext context) =>
    context.getInheritedWidgetOfExactType<_SystemModalScope>()?.beginWhite() ??
    () {};

class _SystemModalScope extends InheritedWidget {
  const _SystemModalScope({
    required this.begin,
    required this.beginWhite,
    required super.child,
  });
  final VoidCallback Function() begin;
  final VoidCallback Function() beginWhite;
  @override
  bool updateShouldNotify(_SystemModalScope oldWidget) => false;
}

class AppSystemFrame extends StatefulWidget {
  const AppSystemFrame({super.key, required this.child, this.modals});
  final Widget child;
  final SystemModalObserver? modals;
  @override
  State<AppSystemFrame> createState() => _AppSystemFrameState();
}

class _AppSystemFrameState extends State<AppSystemFrame> {
  int modalDepth = 0;
  int whiteDepth = 0;
  @override
  void initState() {
    super.initState();
    widget.modals?.addListener(_modalChanged);
  }

  @override
  void didUpdateWidget(AppSystemFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.modals != widget.modals) {
      oldWidget.modals?.removeListener(_modalChanged);
      widget.modals?.addListener(_modalChanged);
    }
  }

  void _modalChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.modals?.removeListener(_modalChanged);
    super.dispose();
  }

  VoidCallback beginModal() {
    setState(() => modalDepth++);
    var released = false;
    return () {
      if (released) return;
      released = true;
      if (mounted) setState(() => modalDepth--);
    };
  }

  VoidCallback beginWhite() {
    setState(() => whiteDepth++);
    var released = false;
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
    return () {
      if (released) return;
      released = true;
      if (mounted) {
        setState(() => whiteDepth--);
        if (whiteDepth <= 0) {
          SystemChrome.setSystemUIOverlayStyle(appSystemOverlay);
        }
      }
    };
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final contentBackground = Theme.of(context).scaffoldBackgroundColor;
    final blocked = modalDepth > 0 || (widget.modals?.blocking ?? false);
    final scrim = widget.modals?.blocking == true
        ? widget.modals!.scrim
        : appModalScrim;
    final isWhite = whiteDepth > 0;
    final modalSurface = Color.alphaBlend(
      scrim,
      isWhite ? Colors.white : contentBackground,
    );
    final statusBarColor = blocked
        ? modalSurface
        : isWhite
        ? Colors.white
        : const Color(0xFF0D1112);
    final navBarColor = blocked
        ? modalSurface
        : isWhite
        ? Colors.white
        : contentBackground;
    final statusBrightness =
        ThemeData.estimateBrightnessForColor(statusBarColor) == Brightness.light
        ? Brightness.dark
        : Brightness.light;
    final statusBrightnessIos =
        ThemeData.estimateBrightnessForColor(statusBarColor) == Brightness.light
        ? Brightness.light
        : Brightness.dark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemOverlay.copyWith(
        statusBarColor: statusBarColor,
        statusBarIconBrightness: statusBrightness,
        statusBarBrightness: statusBrightnessIos,
        systemNavigationBarColor: navBarColor,
        systemNavigationBarIconBrightness:
            ThemeData.estimateBrightnessForColor(navBarColor) ==
                Brightness.light
            ? Brightness.dark
            : Brightness.light,
      ),
      child: _SystemModalScope(
        begin: beginModal,
        beginWhite: beginWhite,
        child: ColoredBox(
          color: contentBackground,
          child: Column(
            children: [
              ColoredBox(
                key: const Key('system-status-background'),
                color: statusBarColor,
                child: SizedBox(height: padding.top, width: double.infinity),
              ),
              Expanded(child: _SystemBodyMedia(child: widget.child)),
              ColoredBox(
                key: const Key('system-navigation-background'),
                color: navBarColor,
                child: SizedBox(height: padding.bottom, width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Adapt headings to narrow phones without discarding accessibility scaling.
class PhoneTextScaler extends TextScaler {
  const PhoneTextScaler(this.system, this.width);
  final TextScaler system;
  final double width;

  @override
  double scale(double fontSize) {
    final factor = fontSize >= 20
        ? (width / 390).clamp(.88, 1.08)
        : fontSize >= 13
        ? (width / 390).clamp(.96, 1.04)
        : 1.0;
    return system.scale(fontSize * factor);
  }

  @override
  // Required by TextScaler for consumers that still use its legacy estimate.
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhoneTextScaler &&
          other.system == system &&
          other.width == width;

  @override
  int get hashCode => Object.hash(system, width);
}

/// Keep keyboard inset updates below the application/system-bar builders.
class ResponsiveTextMedia extends StatelessWidget {
  const ResponsiveTextMedia({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        textScaler: PhoneTextScaler(media.textScaler, media.size.width),
      ),
      child: child,
    );
  }
}

class _SystemBodyMedia extends StatelessWidget {
  const _SystemBodyMedia({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => MediaQuery.removePadding(
    context: context,
    removeTop: true,
    removeBottom: true,
    child: child,
  );
}
