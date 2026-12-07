import 'package:flutter/material.dart';

/// Shared by named pages and product/payment/address sheets.
PageRoute<T> animatedPageRoute<T>({
  required WidgetBuilder builder,
  RouteSettings? settings,
  bool fadeOnly = false,
  bool instant = false,
}) => PageRouteBuilder<T>(
  settings: settings,
  transitionDuration: instant
      ? Duration.zero
      : const Duration(milliseconds: 380),
  reverseTransitionDuration: instant
      ? Duration.zero
      : const Duration(milliseconds: 300),
  pageBuilder: (context, _, _) => builder(context),
  transitionsBuilder: (context, animation, secondaryAnimation, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    final fade = FadeTransition(opacity: curved, child: child);
    if (fadeOnly) return fade;
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(.045, 0),
        end: Offset.zero,
      ).animate(curved),
      child: fade,
    );
  },
);
