# Inicio y detalle de Tienda — validación 13/11/2026

Se compactaron los accesos Productos/Categorías/Horarios/Mi plan, el encabezado de pedidos pendientes y las métricas de Inicio. Se organizaron cliente, llamada, dirección, entrega/pago/fecha y productos en detalle. Las cantidades sin presentación se muestran completas. Las tarjetas de pedidos adaptan el estado al espacio disponible.

- Suite completa `flutter test --no-pub --dart-define=PREVIEW=true`: 35 pruebas aprobadas. Incluye rutas a 320/430 con texto a 1.2 en Android/iOS.
- `flutter analyze --no-pub`: sin problemas.
- Detector de layout en las tres vistas modificadas: sin hallazgos.
- `flutter build apk --debug --no-pub -t lib/main.dart`: correcto.
- `flutter build ios --simulator --debug --no-pub -t lib/main.dart`: correcto.
- Capturas de iPhone 18 Pro/iOS 27.2 Simulator con fixtures y texto normal/ampliado: `.impeccable/review/layout-native/`. Se revisaron Inicio y detalle en ambas escalas.

El emulador Android informó ADB no autorizado; no se obtuvo captura nativa Android nueva ni se reinició el servidor ADB de los teléfonos conectados. Se verificaron los layouts Android mediante widget tests y compilación. Las capturas no representan pedidos reales. Se conservaron las condiciones y contratos de confirmar, cancelar, asignar repartidor y validar OTP.

## Binarios actuales

APK normal de depuración: `build/app/outputs/flutter-apk/app-debug.apk`, 248851861 bytes. SHA-256: `83a90563fe27e0f5bb6e3a30d3b7718aa97be039b4fd97cb8e8d750ba4a8b5bb`.

iOS: `build/ios/iphonesimulator/Runner.app`, compilado con `lib/main.dart`; corresponde al simulador, no a distribución. Los binarios actuales actualizan las referencias de hashes anteriores de esta app. Los binarios de preview fueron exclusivos de la revisión.
