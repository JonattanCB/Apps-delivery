# D’todo! Tienda — Flutter

Migración de `../store` (Ionic) para **Android e iOS**, con la estructura MVC y la identidad visual de las apps `../delivery` y `../user`. El código Ionic original se conserva.

## Ejecutar

Requiere Flutter/Dart compatibles con `pubspec.yaml`, Android SDK/JDK y, para iOS, Xcode/CocoaPods.

1. Si falta `.env`, copiar `.env.example` a `.env`.
2. Configurar `API_URL` (termina en `/api/`), `STORE_API_PATH=store/`, `SITE_URL`, idioma, mapas y enlaces de soporte.
3. Ejecutar:

```sh
flutter pub get
dart run tool/configure_env.dart
flutter run -d <dispositivo>
```

En VS Code, las configuraciones «Tienda · desarrollo» y «Tienda · rendimiento» ejecutan el configurador antes de iniciar. Elegir un dispositivo Android o iOS.

`.env` y los archivos nativos con la clave de mapas están ignorados. Los valores del cliente se incorporan a la app: utilizar únicamente URLs e identificadores públicos y una clave de mapas restringida a la aplicación; las claves privadas permanecen en el servidor. El token Bearer se guarda con `flutter_secure_storage`.

El configurador genera las claves nativas de Google Maps y permite HTTP solo a los hosts configurados para desarrollo. En producción configurar HTTPS y ejecutarlo nuevamente. El teléfono debe alcanzar la URL del servidor; `localhost` apunta al propio teléfono.

## Organización

```text
lib/
  app/           Arranque, rutas protegidas e inyección de dependencias
  config/        .env, URLs y comportamiento del sistema
  models/        Pedidos, productos, planes y horarios
  controllers/   Estado y acciones de cada módulo
  services/      HTTP, sesión segura, ubicación, fotografías y push
  views/         Pantallas y componentes visuales
```

Las vistas usan controladores; los servicios concentran las llamadas HTTP. Los controladores no reciben `BuildContext`. Los IDs, métodos y campos se mantienen compatibles con el API de tienda actual.

## Funciones migradas

Acceso y registro con activación administrativa; recuperación de contraseña con OTP; apertura/cierre de tienda; panel e historial de pedidos; confirmación/cancelación y asignación de repartidor; validación OTP de recojo; productos con fotografía y varias presentaciones; categorías y complementos; perfil, ubicación, gastos de envío y dos turnos diarios; suscripciones, contacto y documentos legales.

Los pedidos en efectivo se cierran desde la app del repartidor con su OTP final. La tienda no confirma ese cobro. Los planes pagados usan la solicitud para revisión administrativa que implementa actualmente el backend; el formulario no procesa tarjetas ni simula una activación. El flujo heredado de Stripe/Razorpay no se trasladó como un cobro operativo: necesita un contrato de pago de tienda verificado en el servidor.

Los textos legales se reutilizaron de las apps hermanas; se incluye acceso a la versión del sitio. La documentación de migración identifica su contenido heredado para revisión del titular antes de publicar.

## Backend necesario

Se ajustaron `app/Store.php` y `app/Http/Controllers/Api/StoreController.php` en `../../New web/admin/local` para incluir productos inactivos exclusivamente en el catálogo autenticado de la tienda. El catálogo público conserva su filtro de activos.

El cambio y su prueba están en [docs/backend-store-catalog.patch](docs/backend-store-catalog.patch). Aplicarlo en el servidor que vaya a atender la app si aún no lo tiene; no cambia el esquema ni requiere migraciones. No se desactivan las claves foráneas ni se reinicia la base de datos.

## Notificaciones

Configurar el ID público OneSignal de Tienda en `ONESIGNAL_APP_ID` o en `s_push_app_id` del API. El comerciante activa «Avisos de pedidos» en Cuenta. Se conserva el tag `user_id` que usa el backend; cerrar sesión desvincula el teléfono. En primer plano se actualizan las pantallas de pedidos; tocar un aviso abre Inicio. Sin configuración válida, el control explica que está pendiente.

La entrega real requiere configurar FCM/APNs en OneSignal y el perfil de firma iOS con Push Notifications. No se incorporaron claves privadas ni se enviaron avisos reales durante la migración. Los adjuntos enriquecidos de iOS requieren su extensión específica y quedan fuera de este flujo básico.

## Compilar y verificar

```sh
flutter analyze
flutter test
./tool/build.sh android
./tool/build.sh ios-simulator
```

APK de desarrollo: `build/app/outputs/flutter-apk/app-debug.apk`. Simulador iOS: `build/ios/iphonesimulator/Runner.app`. El identificador Android es `com.optix.dtodo.tienda`. La versión Flutter es `1.0.5+10005`, posterior a la Ionic `1.0.4 / 10004`.

Para distribuir, copiar `android/key.properties.example` a `android/key.properties` y configurar la firma de publicación Android y el equipo/perfil iOS de la cuenta titular. El modo release de Android exige esa configuración y no reutiliza la firma debug. Los binarios de desarrollo no son entregas firmadas para las tiendas.

Las pruebas usan cuentas y pedidos ficticios: no envían pagos, SMS, correos ni pedidos al servidor real. Cubren contratos HTTP, token/401, errores de red, OTP, catálogo inactivo, presentaciones, fotos multipart, horarios, solicitudes de planes y rutas protegidas. La matriz visual de widget tests comprueba 14 rutas en Android/iOS a 320/430 px y texto ampliado. Las capturas nativas de revisión se obtienen aparte con fixtures dentro de emulador y simulador.

[Alcance de la migración](docs/MIGRACION_STORE.md) · [Resultados de validación](docs/VALIDACION.md).

## Ajustes de arranque y registro web

El arranque identifica el rol Tienda y muestra «Preparando tu tienda». El registro desde acceso abre el navegador: `STORE_REGISTER_PATH=partners/restaurants` y `BUSINESS_REGISTER_PATH=partners/business`, relativos a `SITE_URL`. Cambiar `API_URL` y `SITE_URL` al pasar a otro dominio, conservando `/api/` solo en la primera.

Android regenera la configuración nativa de red y mapas mediante `configureStoreEnvironment` antes de compilar. Al cambiar el host de `.env`, detener y ejecutar nuevamente la app para recompilar/reinstalar; hot reload no actualiza esos permisos. Para iOS, ejecutar `dart run tool/configure_env.dart` antes de compilar, como hacen las tareas de VS Code.

Se corrigió el permiso HTTP local que conservaba 192.168.18.31 mientras `.env` ya apuntaba a 192.168.18.32. Se verificaron las dos páginas de registro y el endpoint público de idioma en el servidor .32; esta comprobación no confirma credenciales de una tienda.

## Interfaz compartida de Tienda

Las pantallas usan `Screen`, `StoreHeader` y `StoreNavigation`: cabeceras con marca/rol/disponibilidad, páginas secundarias con regreso, superficie blanca como Usuario y navegación blanca en cápsula como Usuario/Repartidor. El tema y las secciones compartidas aplican tipografía, radios y espaciado a formularios, listas y estados. La navegación conserva Inicio/Pedidos/Productos/Cuenta y las acciones de negocio existentes.

Validación de este ajuste: 29 pruebas aprobadas (28 de la suite y 1 de cambio entre pestañas), analyzer limpio y compilación normal Android/iOS Simulator. Se revisaron 16 capturas nativas con fixtures, sin hallazgos materiales en el alcance visual.

## Arranque, diálogos y Cuenta

La presentación de arranque ahora es exclusivamente nativa: se prepara sesión/configuración antes del primer `StoreApp`, sin segunda pantalla Flutter ni espera artificial de 900 ms. El arte de Tienda se genera con `flutter test tool/generate_launch_assets.dart`; ese comando solo escribe recursos de este proyecto.

Los diálogos igualan las dos barras al color real de su barrera sobre blanco y restauran sus colores al terminar el cierre. Esta prioridad también se aplica al abrir un diálogo desde el selector de fotografías.

Cuenta agrupa perfil y foto, negocio, notificaciones, seguridad/ayuda e información legal. Si no se configuró OneSignal se muestran explicación y comprobación de configuración; no un interruptor bloqueado. Con servicio configurado, el estado incluye permiso real del dispositivo y acceso a ajustes cuando corresponda.

`ONESIGNAL_APP_ID=` queda preparado en `.env` y `.env.example`. Cuando se cree la aplicación Tienda en OneSignal, introducir su App ID público o configurar `s_push_app_id` en el backend, además de la configuración de envío FCM/APNs y credenciales privadas exclusivamente en servidor. Activar después los avisos desde Cuenta. Actualmente no se certifica entrega real de notificaciones.

Integración con el panel existente: [push de las tres apps](docs/PUSH_NOTIFICATIONS.md).

Verificación de esta integración: [pruebas y compilaciones de push](docs/PUSH_VALIDATION.md).
