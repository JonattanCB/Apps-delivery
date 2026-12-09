import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AltokeColors {
  static const canvas = Color(0xFF0D1112);
  static const card = Color(0xFF192224);
  static const ink = Color(0xFFF5F7FA);
  static const muted = Color(0xFFA7B1B5);
  static const border = Color(0xFF354640);
  static const lime = Color(0xFFB6FF00);
  static const soft = Color(0xFF213B2A);
  static const orange = Color(0xFFFF8538);
}

ThemeData altokeTheme(SystemUiOverlayStyle overlay) {
  const palette = ColorScheme.dark(
    primary: AltokeColors.lime,
    onPrimary: AltokeColors.canvas,
    primaryContainer: AltokeColors.soft,
    onPrimaryContainer: AltokeColors.lime,
    secondary: AltokeColors.orange,
    onSecondary: AltokeColors.canvas,
    surface: AltokeColors.card,
    surfaceContainerLow: AltokeColors.card,
    surfaceContainerHigh: Color(0xFF26312E),
    onSurface: AltokeColors.ink,
    onSurfaceVariant: AltokeColors.muted,
    outline: AltokeColors.border,
    outlineVariant: AltokeColors.border,
    error: Color(0xFFFFAAA3),
  );
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AltokeColors.border),
  );
  final button = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
  );
  const label = TextStyle(
    fontFamily: 'Plus Jakarta Sans',
    fontWeight: FontWeight.w700,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: palette,
    fontFamily: 'Plus Jakarta Sans',
    scaffoldBackgroundColor: AltokeColors.canvas,
    dividerColor: AltokeColors.border,
    appBarTheme: AppBarTheme(
      backgroundColor: AltokeColors.canvas,
      foregroundColor: AltokeColors.ink,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: true,
      systemOverlayStyle: overlay,
      titleTextStyle: label.copyWith(color: AltokeColors.ink, fontSize: 18),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AltokeColors.card,
      indicatorColor: AltokeColors.soft,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AltokeColors.lime
              : AltokeColors.muted,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AltokeColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: const BorderSide(color: AltokeColors.lime, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: button,
        textStyle: label,
        backgroundColor: AltokeColors.lime,
        foregroundColor: AltokeColors.canvas,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        shape: button,
        textStyle: label,
        side: const BorderSide(color: AltokeColors.border),
        foregroundColor: AltokeColors.ink,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AltokeColors.card,
      selectedColor: AltokeColors.soft,
      checkmarkColor: AltokeColors.lime,
      side: const BorderSide(color: AltokeColors.border),
      labelStyle: label.copyWith(color: AltokeColors.ink, fontSize: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    cardTheme: CardThemeData(
      color: AltokeColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AltokeColors.border),
      ),
    ),
  );
}

class AltokeWordmark extends StatelessWidget {
  const AltokeWordmark({
    super.key,
    required this.width,
    required this.height,
    this.fit = BoxFit.contain,
    this.semanticsLabel = 'Altoke',
  });
  final double width;
  final double height;
  final BoxFit fit;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: semanticsLabel,
    child: ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: FittedBox(
          fit: fit,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/brand/altoke-logo.png',
                width: 48,
                height: 48,
              ),
              const SizedBox(width: 8),
              const Text(
                'Altoke',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 34,
                  color: AltokeColors.ink,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
