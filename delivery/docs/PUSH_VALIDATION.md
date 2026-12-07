# Verificación de push — 13/11/2026

Integración del panel OneSignal existente con Usuario, Repartidor y Tienda. Configuración y despliegue: [PUSH_NOTIFICATIONS.md](PUSH_NOTIFICATIONS.md).

| App | Suite Flutter completa | Análisis | Android debug | iOS Simulator debug |
|---|---|---|---|---|
| user | 111 aprobadas | Sin problemas | Correcto | Correcto |
| delivery | 93 aprobadas | Sin problemas | Correcto | Correcto |
| store_new_flutter | 35 aprobadas | Sin problemas | Correcto | Correcto |

Total: **239 pruebas Flutter aprobadas**. Se repitió además `test/native_push_test.dart` en las tres apps después del último ajuste de formato. `flutter analyze --no-pub` terminó con código 0 en cada app. La primera pasada detectó una recomendación de llaves en el test nativo; se corrigió y las tres pasadas finales quedaron limpias.

Backend: `vendor/bin/phpunit --filter 'PushNotificationsTest|SecurityHardeningTest' tests/Feature`: **33 pruebas y 488 aserciones aprobadas**. Sintaxis PHP correcta en los seis archivos PHP creados/modificados de esta integración.

Los tests comprueban la configuración propia de cada rol, etiqueta `user_id`, cierre de sesión, cambio de cuenta durante el permiso nativo, recuperación al restaurar permisos y selección de credenciales/filtros del emisor mediante HTTP simulado. Las suites completas conservan las comprobaciones previas de contratos y pantallas.

## Compilaciones

En cada proyecto se ejecutó `flutter build apk --debug -t lib/main.dart` y `flutter build ios --simulator --debug -t lib/main.dart` con resultado 0. La primera ejecución final de iOS fue interrumpida; después se repitieron y completaron las tres compilaciones.

Artefactos por proyecto:

- Android: `build/app/outputs/flutter-apk/app-debug.apk`.
- iOS Simulator: `build/ios/iphonesimulator/Runner.app`.

| Proyecto | APK, bytes | SHA-256 |
|---|---:|---|
| user | 200087681 | `feb18326fd1ddc2700e046d01807c9b9491c44e0effd382b7c07bf138ad84bdc` |
| delivery | 170610594 | `31f128590f81c18ac9886203563c3dd4ae8e5f94a42a7f23a5a01ffc63b6d16c` |
| store_new_flutter | 236833346 | `95768ab9f12ff3b1e80c101dd8524f69e288a014217aea8a5cf3df29a3e0147c` |

Los APK son de depuración. Los Runner.app corresponden al simulador; la firma y distribución de iOS se verifican por separado. El aviso heredado del plugin de mapas sobre Swift Package Manager no impidió compilar.

## Límites

En la configuración local revisada estaban vacíos los tres App ID y sus claves privadas. No hubo envíos push reales ni validación de entrega en dispositivos suscritos. La activación operativa requiere cargar las credenciales propias de cada app en Ajustes y configurar FCM/APNs en OneSignal.

PHPUnit se ejecutó con PHP 8.5.12 local y mostró deprecaciones de dependencias heredadas. No se probó el runtime PHP 8.4 del hosting. PHPStan no estaba instalado en vendor/bin; no se declara aprobado. Se verificaron sintaxis y las suites indicadas.
