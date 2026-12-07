# Delivery en Flutter

Migración del proyecto Ionic `../delivery` al nuevo proyecto `delivery_flutter_new`, con MVC y pantallas nativas Flutter. Usa los colores verde/lima y el logo de la app `user`, con la identificación «Repartidor» en el acceso, cabecera y nombre de la aplicación. No usa un WebView para envolver Ionic: solo el SDK de tokenización de Openpay utiliza una vista de plataforma en móviles.

## Ejecutar y cambiar el backend

El archivo `.env` ya apunta a `http://192.168.18.31:8000/api/`, y los endpoints del repartidor se resuelven bajo `dboy/`. `.env.example` sirve como plantilla y no contiene claves privadas.

```sh
flutter pub get
dart run tool/configure_env.dart
flutter run --profile
```

Cambia `API_URL` y `SITE_URL` cuando cambies de servidor. `DELIVERY_API_PATH` permite cambiar el prefijo `dboy/`. Al modificar `.env`, vuelve a ejecutar `dart run tool/configure_env.dart` y reinicia/recompila la app. El script genera la configuración nativa de mapas, la carga del SDK web y las excepciones HTTP únicamente para los hosts que configuraste con `http://`. Todos los demás destinos conservan TLS obligatorio; no se habilita HTTP globalmente. Usa HTTPS en el servidor público.

También están en `.env` las URLs de Google Maps/navegación, WhatsApp, SDKs de Openpay, rutas de registro/soporte/legales, idioma, moneda de respaldo, tiempos de espera y de actualización. `GOOGLE_MAPS_API_KEY` es una clave pública de cliente: debe permitir las APIs/plataformas y las restricciones del identificador de esta app. Las claves privadas de pagos permanecen en el backend. Si no configuras mapas, se conserva un acceso a navegación externa.

Las opciones de VS Code incluyen desarrollo y profile, con generación de configuración antes de iniciar. Para medir fluidez usa profile en un dispositivo físico.

## Estructura MVC

| Carpeta | Responsabilidad |
| --- | --- |
| `lib/models/` | Contratos JSON, pedido, estados, cobro, cambio y totales |
| `lib/controllers/` | Sesión, panel/pedidos, recojo/entrega, billetera y cuenta |
| `lib/services/` | HTTP, token seguro, geolocalización, fotos y SDK de pagos |
| `lib/views/` | Formularios, pantallas y componentes de presentación |
| `lib/app/` | Dependencias, navegación, rutas protegidas y ciclo de vida |
| `lib/config/` | Lectura y validación de `.env` |
| `test/` | Contratos, reglas operativas, navegación y adaptación móvil |

Los controladores no dependen de `BuildContext`. El token se conserva en `flutter_secure_storage`, no junto a los datos de perfil en preferencias. No se guardan contraseñas ni tarjetas. Las consultas GET, POST y multipart incluyen Bearer. Solo un 401 elimina la sesión: una caída de red o un error 500 conserva la cuenta y permite reintentar.

## Pantallas y rutas migradas

| Ionic | Flutter | Funciones |
| --- | --- | --- |
| `/splash`, `/login`, `/lang` | Misma ruta y acceso en español | Sesión persistente, registro de repartidores en la web y documentos legales |
| `/home/:type` | Panel de reparto | Conectarse/desconectarse, crédito, ganancias, inmediatos/programados, disponibles y activos, actualización periódica, mapa de zona sin pedidos |
| `/detail/:id` | Gestión de entrega | Recojo, cliente, direcciones y llamadas, mapa/navegación, productos/extras, OTP, viaje, cobro, cambio y entrega |
| `/order-detail/:id` | Detalle de consulta | Resumen de pedido y ruta; las vistas previas de disponibles usan los datos autorizados del panel |
| `/my` | Mis pedidos | Entregas en curso e historial |
| `/earn` | Billetera | Ganancias, saldo, límites, recargas, estados de pago, movimientos, pendientes y comprobantes |
| `/account` | Mi perfil | Datos, foto con cámara/selector, accesos, soporte y cierre de sesión |
| `/setting` | Gestionar cuenta | Edición de datos de contacto/vehículo con el contrato multipart/JSON del backend |
| `/changepass` | Recuperar/cambiar contraseña | Solicitud por correo y cambio con OTP, según el contrato vigente del servidor |
| `/contact` | Ayuda | Correo, teléfono, WhatsApp y web, usando la configuración del servidor |
| `/delivery`, `/detail` sin ID | Selección de entrega | Acceso a mis pedidos, sin consultar un ID vacío |
| `/folder/:id` | Alias del panel | Sustituye la pantalla de ejemplo de Ionic |

Las pantallas `delivery` y `setting` eran placeholders en Ionic; aquí enlazan con pedidos y la edición real del perfil. El registro continúa en `partners/couriers`, como la aplicación original.

## Contratos y estados operativos

La red conserva los nombres, métodos y parámetros de `delivery/src/app/service/server.service.ts` y se contrastó con `routes/dboy.php` y `DboyController` del backend local. Se corrigieron incompatibilidades del cliente antiguo:

- Login guarda el `access_token` antes de abrir el panel.
- La recuperación de contraseña requiere el OTP que envía el servidor; no se cambia solo indicando un ID.
- Un pedido disponible se previsualiza con la información del panel. Su detalle privado se consulta después de asignarlo al repartidor. «Omitir por ahora» oculta un disponible hasta la próxima actualización; «Liberar pedido» actúa sobre uno ya asignado antes de validar el recojo.
- Se valida crédito y conexión antes de aceptar. La asignación solo se considera hecha cuando el servidor devuelve el pedido.
- En efectivo se exige OTP de recojo antes del viaje y OTP final/monto suficiente para completar la entrega. El código final no se revela al repartidor. La comisión usa `repartidor` o `restaurant`, como espera el API.
- Los estados se actualizan con la respuesta del backend; un error no marca la entrega como completada.
- La billetera conserva el saldo, los movimientos y los límites del servidor; no reemplaza esos valores por una estimación a partir de pedidos filtrados.
- Tarjetas se tokenizan con Openpay. Solo `token_id` y `device_session_id` van al API de recargas. Se mantienen SPEI, QR/Paynet, ficha/redirect y verificación del pago.
- Los comprobantes usan el archivo `voucher` y el perfil `profile_img`, con autorización también en las cargas multipart.

## Permisos y ubicación

Se solicita ubicación al conectarse. Se sincroniza cada 15 segundos por defecto mientras la sesión está conectada y la app visible; al pausar o cerrar sesión se detiene el temporizador. No se envían coordenadas 0,0 cuando falta GPS. Esto conserva el alcance del intervalo de la app Ionic; no implementa rastreo garantizado con la app cerrada ni un servicio de ubicación de fondo.

Cámara pide permiso nativo Android; iOS lo gestiona mediante el selector. Galería usa el selector del sistema y no pide acceso global a toda la biblioteca. Cancelar no sube archivos. Las imágenes se redimensionan antes de subirlas.

## Compilar y validar

```sh
flutter analyze
flutter test
bash tool/build.sh android
bash tool/build.sh web
bash tool/build.sh ios-simulator
```

Las pruebas usan HTTP simulado y cubren sesión segura, 401/500, métodos/parámetros/headers, registro de OTP/cobro/cambio, bloqueo sin crédito, error de negocio, vista previa sin consultar recursos privados, recargas/tokenización, nombres de archivos multipart, recuperación por correo, enlaces y navegación. Las pantallas se verifican en 320 y 430 px con texto ampliado. Para generar capturas en `/tmp/delivery-previews`:

```sh
flutter test test/widget_test.dart --dart-define=PREVIEW=true
```

Se comprobaron en vivo, sin modificar registros, las rutas de idiomas y páginas del API, la protección 401 de pedidos y los enlaces de registro, privacidad, cookies, términos y soporte del servidor configurado. No se realizaron cobros ni entregas reales. El recorrido con cuenta de repartidor, OTP recibido por correo y pagos de sandbox debe validarse con credenciales de prueba del backend.

Android conserva el ID independiente del proyecto nuevo (`com.example.delivery_flutter_new`), para no reemplazar la app Ionic ni la app de clientes. El APK release usa la firma de desarrollo del proyecto: configura tu identificador y clave de producción antes de publicarlo. iOS se compiló para simulador sin firma; necesita equipo/perfil de distribución para dispositivo. En web, usa HTTPS o localhost para ubicación y almacenamiento seguro.


## Inicio y estructura visual

El arranque nativo muestra el logo fijo de D’todo y la identificación Repartidor. Antes del primer frame de Flutter se resuelve la sesión y se prepara la configuración; la primera página es directamente el acceso o Inicio. No se encadena una segunda pantalla de marca ni una transición de Inicio al login. Android, iOS y web conservan la marca durante la preparación. La disponibilidad empieza desconectada y se activa desde la cabecera compartida por Inicio, Pedidos, Billetera y Mi perfil, junto al logo de D’todo.

El fondo verde suave separa las tarjetas blancas. Los botones principales son verdes; las acciones secundarias usan verde claro y cerrar sesión tiene un tratamiento rojo suave. La navegación conserva su posición, con borde fino y sombra suave, igual que `user`. Las barras del sistema mantienen el verde superior y el color del contenido principal en el espacio inferior; los diálogos oscurecen ambas hasta terminar de cerrarse.

## Iconos adaptativos

Los iconos Android separan el fondo lima del símbolo de la casa verde; incluyen variantes redondas de compatibilidad y usan la versión a color. iOS y web usan iconos a fondo completo; las variantes web maskable conservan margen adicional.

Desde `user`, `flutter test tool/generate_launcher_icons.dart` regenera las imágenes y comprueba que el dibujo quede dentro de la zona circular segura. Los recursos de carga de `generate_launch_assets.dart` se usan como presentación estática al arrancar.

## Fotos y formularios

Las fotos de perfil se seleccionan con límite de 720 × 720 y calidad 75, con vista previa local durante la subida y restauración de la foto anterior si falla. Los comprobantes mantienen su resolución de 1400 × 1400 y calidad 85. La respuesta de perfil actualiza tanto `profile_img_url` como `image_url`, evitando que la URL anterior oculte la foto nueva.

Las imágenes del perfil se decodifican al tamaño de presentación. `ManagedView` conserva el contenido durante los cambios de insets del teclado y lo invalida cuando cambian el controlador o el constructor de la vista. Las consultas periódicas se posponen mientras se escribe. Los campos numéricos desactivan autocorrección y sugerencias.

## Estado de pedidos y conexión

La disponibilidad cambia al confirmar `setStatus`, sin que una respuesta anterior de perfil o Inicio reemplace la última selección. Los errores de acciones se muestran como avisos; una carga correcta limpia los errores anteriores. Al aceptar, la lista y las vistas previas se actualizan de inmediato. Las confirmaciones del servidor se conservan durante la sesión para que una lista atrasada no vuelva a ofrecer el pedido; se limpian al liberar el pedido o cerrar sesión.

Gestionar entrega muestra mapa, puntos de recojo/destino, vehículo del perfil y acciones para navegar o llamar. Las ilustraciones de moto, auto y bicicleta son SVG locales. El mapa marca la ubicación del repartidor y conserva el recorrido dentro de la app. La información se presenta en un panel inferior deslizable, con posiciones inicial, reducida y ampliada.

Android genera la política HTTP para los hosts exactos de `API_URL` y `SITE_URL` antes de compilar, también desde el IDE. Para iOS y web, ejecutar `dart run tool/configure_env.dart` al cambiar `.env`. No se habilita HTTP para otros hosts.

## Navegación integrada con Google Routes

`GOOGLE_ROUTES_URL` apunta a `https://routes.googleapis.com/directions/v2:computeRoutes`. `GOOGLE_ROUTES_API_KEY` es opcional: si está vacía se usa `GOOGLE_MAPS_API_KEY`. La clave es pública de mapas; las claves privadas de pagos y la configuración de base de datos pertenecen únicamente al backend.

El proyecto propietario de la clave debe tener Routes API habilitada: https://console.cloud.google.com/apis/library/routes.googleapis.com. Una clave que permite dibujar el mapa no habilita automáticamente el cálculo de recorridos. La comprobación de la clave actual devolvió `SERVICE_DISABLED`; hasta habilitarla el mapa y el panel funcionan, pero Google no entrega la geometría vial ni las indicaciones. No se sustituye por una línea recta ni se cambia a otro proveedor.

Al gestionar un pedido activo, la navegación calcula el recorrido al punto de recojo y cambia al destino cuando comienza la entrega. Usa indicaciones en español, distancia, duración, seguimiento de ubicación y puntos de recojo/entrega seleccionables. Al cerrar la pantalla se detiene el seguimiento. Todas las acciones de recorrido permanecen dentro de la aplicación.

## Corrección del backend al aceptar

Se corrigió `admin/local/app/Http/Controllers/Api/DboyController.php`: una asignación al mismo repartidor con estado disponible pasa a En recojo. La aceptación es transaccional, conserva las restricciones de crédito y notifica el pedido correcto después de confirmar. `tests/Feature/DeliveryAcceptanceTest.php` cubre recuperación, reintentos, titularidad y crédito con SQLite temporal.

Flutter comprueba el detalle privado cuando la respuesta de aceptación es parcial o cuando un fallo pudo ocurrir después de asignar. No repite la aceptación para comprobarla ni inventa un estado activo.

Integración con el panel existente: [push de las tres apps](docs/PUSH_NOTIFICATIONS.md).

Verificación de esta integración: [pruebas y compilaciones de push](docs/PUSH_VALIDATION.md).

Refinamiento de Inicio y pedidos: [diseño](docs/DISENO_LAYOUT.md) y [validación/binarios actuales](docs/VALIDACION_LAYOUT.md).
