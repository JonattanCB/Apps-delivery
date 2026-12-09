import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ui.dart' show canvas, lime, muted, soft;

/// Identical startup presentation for customer and courier applications.
class BrandLaunch extends StatelessWidget {
  const BrandLaunch({super.key, this.courier = false});
  final bool courier;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: canvas,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: canvas,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: Scaffold(
      backgroundColor: canvas,
      body: ColoredBox(
        color: canvas,
        child: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: canvas,
            child: LayoutBuilder(
              builder: (context, constraints) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 32,
                  ),
                  child: BrandLaunchContent(courier: courier),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class BrandLaunchContent extends StatelessWidget {
  const BrandLaunchContent({super.key, this.courier = false});
  final bool courier;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      BrandLaunchArtwork(courier: courier),
      const SizedBox(height: 40),
      Container(
        width: 32,
        height: 4,
        decoration: BoxDecoration(
          color: lime,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        'Preparando tu tienda',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 13,
          height: 1.5,
          color: muted,
        ),
      ),
    ],
  );
}

/// Kept separate so the native and web launch assets use the same artwork.
class BrandLaunchArtwork extends StatelessWidget {
  const BrandLaunchArtwork({super.key, this.courier = false});
  final bool courier;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 280,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Altoke',
          image: true,
          child: Image.asset(
            'assets/brand/altoke-logo.png',
            key: const Key('splash-logo'),
            width: 120,
            height: 120,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          key: const Key('splash-role'),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: soft,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                courier
                    ? Icons.delivery_dining_outlined
                    : Icons.storefront_outlined,
                size: 20,
                color: lime,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Altoke Tienda',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: lime,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
