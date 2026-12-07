# Validación de la migración — 13/11/2026

Versión `1.0.5+10005`, identificador Android `com.optix.dtodo.tienda`. Entrada normal `lib/main.dart`. Alcance: aplicación Tienda para Android e iOS, organización MVC y configuración `.env`.

| Comprobación ejecutada | Resultado |
|---|---|
| `flutter test --no-pub` | 26 pruebas aprobadas |
| `flutter analyze --no-pub` | Sin problemas |
| `dart format --output=none --set-exit-if-changed lib test tool` | 48 archivos, 0 cambios |
| `flutter build apk --debug -t lib/main.dart` | APK generado |
| Instalación y arranque del APK normal en Android API37 | Login visible; sin pantalla de error de arranque |
| `flutter build ios --simulator --debug -t lib/main.dart` | Runner.app generado |
| Instalación y arranque normal en iOS27.2 Simulator | Login visible con fuentes y marca correctas |
| PHP: sintaxis de los dos archivos modificados | Correcta |
| `StoreCatalogVisibilityTest.php` | 2 pruebas / 4 aserciones aprobadas |
| `SecurityHardeningTest.php` | 28 pruebas / 466 aserciones aprobadas |
| Aplicabilidad del patch sobre los originales respaldados | `git apply --check` correcto |
| Android release sin `key.properties`, ejecución en seco | Bloqueado con el mensaje de configuración esperado; no usa firma debug |
| Procedencia de assets raster heredados | 31 archivos, 0 sin procedencia |

Las pruebas Flutter cubren sesión segura, errores HTTP/JSON y 401, contratos Bearer, catálogo inactivo, múltiples presentaciones, multipart de fotos, selección de complementos, OTP, horarios, planes sin confirmación de pago inventada y asignación de repartidor con revalidación del pedido.

Las pruebas de interfaz recorren 14 rutas en las dos plataformas a 320/430 px con texto ampliado, además de las rutas públicas, cierre de sesión y reactivación de productos. Son pruebas con fixtures. Las 16 capturas nativas adicionales se obtuvieron de aplicaciones instaladas con esos fixtures: Android Pixel5 emulado/API37 y iPhone18Pro/iOS27.2 Simulator. Conservaron barras y áreas seguras reales.

El revisor visual pidió acortar la etiqueta de acceso y mostrar un marcador cuando falta la fecha. Tras corregir y recapturar, puntuó ambos hallazgos como `resolved` y emitió `ship` al alcance de esas dos correcciones. El informe y las capturas locales están en `.impeccable/review/`, ignorado por Git.

## Binarios

- Android: `build/app/outputs/flutter-apk/app-debug.apk` (236832246 bytes).
- SHA-256: `0be4fe15f43b5acf26f642279981e375cd7689d9e3f048b6e045066ff1bde1d4`.
- iOS: `build/ios/iphonesimulator/Runner.app` (simulador; no es un IPA para distribución).

Ambos binarios finales se compilaron con `lib/main.dart`, sin el controlador de pantallas de `tool/preview.dart`.

## Límites de lo comprobado

No se proporcionaron credenciales operativas ni se realizaron pagos, pedidos, envíos de correos/SMS o avisos reales. Quedan por validar en servicios y dispositivos reales el ciclo completo cliente/tienda/repartidor, OTP, mapas y restricciones de la clave de Tienda, GPS/cámara/galería, FCM/APNs y firma de distribución. Las suscripciones pagadas siguen el estado pendiente de revisión administrativa definido por el backend. No se migró como operativo el checkout heredado Stripe/Razorpay sin un contrato de cobro de tienda verificado.

Los textos legales heredados se identifican en `MIGRACION_STORE.md`. Las dependencias antiguas del backend emiten avisos de deprecación en el PHP local; las suites indicadas aprobaron. Xcode emitió un aviso de compatibilidad SPM del plugin de mapas y utilizó CocoaPods; la compilación concluyó correctamente.

El origen Ionic `../store` y las apps hermanas se conservaron. Los stubs iniciales de web/escritorio de este proyecto Flutter se archivaron fuera del proyecto para limitarlo a Android/iOS. El respaldo inicial está en `/private/tmp/store-flutter-original-vpk5yefc/original.zip`.

Actualización posterior: 27 pruebas aprobadas (26 de la suite y 1 de URLs de registro), analyzer limpio y APK Android recompilado tras adaptar arranque, registro web y permiso HTTP al host .32. La compilación iOS indicada arriba corresponde a la validación anterior; los ajustes posteriores no se recompilaron en iOS.

Ajuste visual posterior: 28 pruebas de suite más 1 prueba de navegación aprobadas (29); analyzer limpio, formato de 51 archivos sin cambios; compilaciones con `lib/main.dart` Android e iOS Simulator correctas. Dieciséis capturas nativas del nuevo shell en `.impeccable/review/shell-native/`; dictamen visual completo `ship`, sin material fixes, en `shell-review.md`. Los resultados se refieren a fixtures de emulador/simulador.

Cuenta/arranque/diálogos: 32 pruebas de la suite completa aprobadas y analyzer limpio. Incluye scrim real/restauración de las barras con y sin modo blanco de fotografía y configuración/permiso de push. Se generaron recursos nativos de Tienda desde código (33 rasters con procedencia registrada, 0 faltantes). Se eliminaron el splash Flutter adicional y la espera artificial; no se ha medido una secuencia de arranque en frío. Se capturaron seis pantallas nativas actuales en `account-native/` y se verificaron previews de Android/iOS. No existe App ID OneSignal operativo, por confirmación del titular; el cliente queda preparado, sin certificar envíos reales.

Compilaciones normales finales de este ajuste: APK Android y Runner.app de iOS Simulator correctos con entrada explícita `lib/main.dart`. Revisión posterior del único fix documental: resolved/ship en `account-review.md`.

Actualización de push en las tres apps: los binarios y sus hashes actuales están registrados en [PUSH_VALIDATION.md](PUSH_VALIDATION.md), que actualiza la referencia de artefactos de las comprobaciones anteriores. La entrega real sigue pendiente de credenciales y dispositivos suscritos.

Refinamiento posterior de Inicio y detalle de pedidos: [validación y binarios actuales](VALIDACION_LAYOUT.md).
