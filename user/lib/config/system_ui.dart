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

const appModalScrim = Color(0x66000000);

/// Track blocking popup routes globally, including their closing transitions.
class SystemModalObserver extends NavigatorObserver with ChangeNotifier {
  final Set<ModalRoute<dynamic>> _routes = {};
  bool _disposed = false;
  bool get blocking => _routes.isNotEmpty;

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

class _SystemModalScope extends InheritedWidget {
  const _SystemModalScope({required this.begin, required super.child});
  final VoidCallback Function() begin;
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

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final contentBackground = Theme.of(context).scaffoldBackgroundColor;
    Color surface(Color color) =>
        (modalDepth > 0 || (widget.modals?.blocking ?? false))
        ? Color.alphaBlend(appModalScrim, color)
        : color;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemOverlay.copyWith(
        statusBarColor: surface(const Color(0xFF0D1112)),
        systemNavigationBarColor: surface(contentBackground),
        systemNavigationBarIconBrightness:
            ThemeData.estimateBrightnessForColor(surface(contentBackground)) ==
                Brightness.dark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: _SystemModalScope(
        begin: beginModal,
        child: ColoredBox(
          color: contentBackground,
          child: Column(
            children: [
              ColoredBox(
                key: const Key('system-status-background'),
                color: surface(const Color(0xFF0D1112)),
                child: SizedBox(height: padding.top, width: double.infinity),
              ),
              Expanded(
                child: _SystemBodyMedia(
                  child: TabletContentFrame(child: widget.child),
                ),
              ),
              ColoredBox(
                key: const Key('system-navigation-background'),
                color: surface(contentBackground),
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

/// Keep catalog cards and forms readable on large tablets. Route-local media
/// uses the actual content width so percentage-based layouts stay in bounds.
class TabletContentFrame extends StatelessWidget {
  const TabletContentFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 840),
      child: SizedBox.expand(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                size: Size(constraints.maxWidth, media.size.height),
              ),
              child: child,
            );
          },
        ),
      ),
    ),
  );
}
