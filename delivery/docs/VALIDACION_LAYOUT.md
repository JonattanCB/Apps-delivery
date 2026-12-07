# Delivery: Inicio y pedidos — 13/11/2026

Se compactaron balance/crédito y contadores de Inicio, se agruparon acciones de tarjetas y contactos de recojo/entrega, y se ordenó el resumen de productos/cargos/cobro. Las llamadas duplicadas del panel se concentraron junto a cada contacto. Se conservaron las fórmulas y los controles operativos.

- `flutter test --no-pub --dart-define=PREVIEW=true`: **93 pruebas aprobadas**. Incluye contratos, navegación, OTP/cobro, teclado y rutas a 320/430 con texto ampliado; las comprobaciones horizontales existentes también pasaron.
- `flutter analyze --no-pub`: sin problemas.
- Detector mecánico de las cinco vistas/componentes modificados: sin hallazgos.
- Android e iOS Simulator debug compilados correctamente con entrada explícita `lib/main.dart`.
- Capturas nativas en iPhone 18 Pro/iOS 27.2 Simulator, usando fixtures: `.impeccable/review/layout-native/`. Se inspeccionaron Inicio, contactos y resumen a tamaño normal, además de Inicio/contactos con texto de accesibilidad. El intento de enfocar Resumen con texto muy grande no lo llevó al viewport; esa captura no acredita la revisión ampliada del resumen.

Los widget previews de Android están en `/tmp/delivery-previews/`; no son capturas de un dispositivo Android. No se verificaron gestos o rendimiento en hardware ni se realizaron pedidos, navegación de rutas o cobros reales. No se modificó el backend.

## Artefactos normales

APK de depuración: `build/app/outputs/flutter-apk/app-debug.apk`, 197927665 bytes. SHA-256: `f0fffad9f2430bea0a8a094b52a0a697f3e4b4e7d06654f84b4feb275f6328cb`.

iOS Simulator: `build/ios/iphonesimulator/Runner.app`. No es un IPA de distribución. La entrada aislada `tool/preview.dart` usa MockClient y MemoryVault; los binarios finales indicados usan `lib/main.dart`.

Diseño aplicado: [DISENO_LAYOUT.md](DISENO_LAYOUT.md). Estos artefactos actualizan las referencias anteriores de APK de esta app.
