import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Identical startup presentation for customer and courier applications.
class BrandLaunch extends StatelessWidget {
  const BrandLaunch({super.key, this.courier = false});
  final bool courier;
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: const SystemUiOverlayStyle(
      statusBarColor: Color(0xFF006B2D),
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: Colors.white,
      body: ColoredBox(
        color: const Color(0xFF006B2D),
        child: SafeArea(
          bottom: false,
          child: ColoredBox(
            color: Colors.white,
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
          color: const Color(0xFFB7D600),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(height: 16),
      Text(
        courier ? 'Preparando tus entregas' : 'Preparando todo para ti',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 13,
          height: 1.5,
          color: Color(0xFF5D7062),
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
          label: 'D’todo! Delivery Huancayo',
          image: true,
          child: SvgPicture.asset(
            'assets/brand/wordmark.svg',
            key: const Key('splash-logo'),
            width: 180,
            height: 180 / 3,
            fit: BoxFit.contain,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          key: const Key('splash-role'),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF7D5),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                courier
                    ? Icons.delivery_dining_outlined
                    : Icons.shopping_bag_outlined,
                size: 20,
                color: const Color(0xFF03451F),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  courier ? 'Repartidor' : 'Delivery a tu puerta',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF03451F),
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
