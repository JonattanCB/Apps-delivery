# D’todo! Delivery Huancayo — Flutter

Migración de la aplicación de usuario de `../user` (Ionic/Angular) a pantallas Flutter en Dart. La carpeta original se conserva.

## Ejecutar

```sh
flutter pub get
flutter run
```

## Cambiar las URL

Edita **`.env`** en esta carpeta:

```dotenv
API_URL=http://192.168.18.31:8000/api/
```

`API_URL` centraliza los endpoints del servidor. Las imágenes con rutas relativas, el registro de comercios y las fichas PDF de Openpay se resuelven desde su mismo origen. Las URL de Google Maps, Places, WhatsApp y los SDK de Openpay también están en `.env`. Después de cambiarlo, vuelve a ejecutar o compilar la app; no es una configuración remota.

`.env.example` contiene las variables necesarias para otro entorno. La configuración comercial de Openpay, moneda, países, textos y `push_app_id` sigue llegando de la API, igual que en la app original.

El backend local usa `/api/` para los endpoints y la raíz `http://192.168.18.31:8000/` para imágenes y páginas. Los recursos de ese servidor conservan HTTP. La web Ionic de `../user` usa la misma base en `src/environments/environment.ts` y `environment.prod.ts`. Para probar desde otro dispositivo, debe tener acceso a esa red local; sirve la web por HTTP para acceder a este backend HTTP. Una publicación HTTPS requiere un backend HTTPS accesible desde su entorno.

Comprobación del 6 de noviembre de 2026: el servidor local respondió HTTP 200 con JSON en `api/welcome?lang_id=0` y `api/getLang?lang_id=0`, y permitió el origen web en la consulta CORS de `api/login`. No se crearon cuentas, pedidos ni cobros.

## Organización

- `lib/models/`: modelos de carrito, usuario y checkout, conversión JSON y reglas de importes.
- `lib/views/`: una pantalla por archivo, agrupada por módulo; widgets compartidos en `views/widgets/`.
- `lib/controllers/`: controladores de acceso, catálogo, carrito, checkout, ubicación, cuenta, pedidos y contenido; coordinan las solicitudes y la persistencia.
- `lib/services/`: HTTP, almacenamiento, GPS/Google Maps y SDK de Openpay.
- `lib/app/`: composición de la app, dependencias y transiciones comunes.
- `lib/config/`: lectura de `.env` e inicialización de plataformas.
- `assets/`: imágenes, SVG, documentos legales y fuente Poppins.
- `test/`: pruebas de endpoints y parámetros, cálculos, sesión, pantallas y flujos de compra con servidor simulado.

Se conservan las rutas de acceso, registro/OTP, recuperación de contraseña, ubicación/direcciones, inicio, categorías, promociones, búsqueda, tienda/productos/variantes/extras, carrito/cupones/notas, checkout/programación/propinas, pagos, pedidos/seguimiento/calificación, perfil/foto/ajustes, menú, ayuda y documentos legales. `/lang` sigue redirigiendo a la ubicación; `/chat` sigue siendo una pantalla vacía y `/folder/:id` conserva el contenido de ejemplo original.

El cliente mantiene los nombres, métodos y campos de `server.service.ts`, incluidos `applyCoupen`, `cart_no`, `temp_user_id`, `device_id`, `client_platform: app` y la restricción de una tienda por carrito. Las tarjetas se tokenizan con el SDK de Openpay; solo esa integración usa una vista de plataforma. Los formularios y pantallas están escritos en Flutter. PAN y CVV se mantienen en memoria mientras se completa el pedido.

## Android e iOS

El identificador Android es `com.optix.dtodo`; se conservan los iconos y colores originales. Android usa target SDK 36. La firma Android original se trasladó a `signing/` y `android/key.properties`; ambos están excluidos de Git. Una copia nueva necesita sus propios archivos locales de firma antes de generar un release. `android/key.properties.example` muestra los campos.

La clave de Google Maps está en `.env`: Gradle la incorpora al manifiesto Android; iOS la recibe desde Dart por un canal nativo; web carga el SDK desde la misma configuración. La cuenta de Google debe tener habilitados los SDK de los destinos y las API de Places/Geocoding. Consulta la [configuración oficial de Google Maps para Flutter](https://pub.dev/packages/google_maps_flutter).

Se declararon los permisos de ubicación, cámara, galería y notificaciones. Para distribuir iOS, selecciona el equipo y perfil de aprovisionamiento que correspondan a este identificador y a Push Notifications. OneSignal conserva el identificador recibido del backend.

## Verificación

```sh
flutter analyze
flutter test
flutter build appbundle --release
flutter build apk --release
flutter build web
flutter build ios --simulator --no-codesign
```

Resultado local: análisis sin incidencias, 78 pruebas aprobadas y compilaciones de Android (debug y release firmado), web e iOS para simulador completadas. El paquete de publicación firmado está en `build/app/outputs/bundle/release/app-release.aab`. El APK para instalar y revisar está en `build/app/outputs/flutter-apk/app-release.apk`.

Las pruebas de interfaz generan capturas en `build/previews/` con datos simulados. Sirven para revisar el layout; no certifican igualdad visual píxel por píxel con Ionic. Las integraciones con GPS, cámara, Google Maps, notificaciones y pagos requieren una comprobación en dispositivos y con las cuentas reales.

El 5 de noviembre de 2026, las consultas públicas a `welcome?lang_id=0`, `getLang?lang_id=0` y `city?lid=0` devolvieron HTTP 500. Esto impidió verificar el recorrido completo contra el servidor de producción. No se generaron pedidos ni cobros reales durante las comprobaciones.

## Inicio, navegación y ubicación

El inicio usa un fondo blanco con el logo vectorial completo de D’todo!, la etiqueta «Delivery a tu puerta» y una indicación estática de preparación durante 900 ms. No añade animaciones, un spinner ni esperas al API para navegar. Login, registro y el resto de pantallas comparten transiciones de entrada y regreso. Se respeta la preferencia del sistema de reducir movimiento.

Al entrar en ubicación se muestra primero Perú sin pedir permiso. La búsqueda está limitada a Perú y el permiso del sistema se solicita al tocar «Usar mi ubicación actual». El punto se confirma por el usuario antes de guardar o cambiar una dirección. Si se deniega el permiso, continúa disponible la búsqueda manual; si está bloqueado, aparece acceso a Ajustes; si el GPS está apagado, aparece la opción de activarlo. Al volver de Ajustes se vuelve a comprobar el permiso. Inicio no provoca solicitudes repetidas de permiso.

Se solicita ubicación en primer plano, sin acceso en segundo plano. El target SDK 36 corresponde al [requisito de Google Play para nuevos envíos y actualizaciones](https://support.google.com/googleplay/android-developer/answer/11926878?hl=es). El AAB firmado permite preparar el envío; la ficha, los formularios de Play Console y la prueba final con backend y credenciales reales siguen siendo parte de la publicación.

La prueba de ejecución en Android queda pendiente: el emulador arrancó, pero ADB lo detectó como `unauthorized`. No se instaló la aplicación ni se modificó el teléfono del usuario. Los casos de permisos y centrado del mapa se verificaron con pruebas automatizadas de plataforma.

## Identidad D’todo!

La app y la web Ionic comparten la marca de `http://192.168.18.31:8000/`: verde `#006B2D`, verde oscuro `#03451F`, lima `#B7D600`, texto `#152B1C`, bordes `#E3EBD9` y fondos blancos. La tipografía Plus Jakarta Sans se incluye localmente en cinco pesos con su licencia OFL.

`assets/brand/wordmark.svg` e `icon.svg` son los vectores oficiales descargados de la web. Para regenerar los PNG de marca y los iconos de Android, iOS, macOS y web desde ese SVG:

```sh
flutter test tool/generate_brand_assets.dart
```

Los documentos de `assets/legal/` contienen el texto publicado en `/privacy-policy`, `/terms` y `/politica-cookies`, copiado el 6 de noviembre de 2026. La pantalla de contacto enlaza a `/contact-us` y muestra Huancayo, como la web.

La barra superior se pinta verde con iconos blancos; el área inferior del sistema se pinta blanca con iconos oscuros. Esto incluye los insets del [modo edge-to-edge de Flutter en Android](https://api.flutter.dev/flutter/services/SystemChrome/setSystemUIOverlayStyle.html). La navegación inferior conserva sus accesos y forma, con sombra superior y sin separación respecto del área inferior blanca.

Los títulos adaptan su escala al ancho del móvil conservando la ampliación de accesibilidad del sistema. Las comprobaciones cubren anchos de 320, 390 y 430 px, teclado abierto, texto ampliado y el flujo de primera entrada: carga → anuncios → Perú → permiso opcional → confirmación.

## Mapa, cabecera y alertas

La selección de ubicación reserva el área principal para el mapa y mantiene «Confirmar ubicación» fijo en la parte inferior, también por encima del teclado. Los registros de ciudades del backend se conservan para la cobertura; ya no se dibujan como pines rojos ni círculos. El único punto destacado es el lugar de entrega seleccionado en verde.

La cabecera de Inicio muestra el selector de dirección con hasta dos líneas. El logo aparece al costado de «De todo, directo a tu puerta» en el bloque principal. La cuenta se abre desde la navegación inferior, sin un botón adicional en la cabecera. Su altura considera el tamaño de letra del sistema.

`lib/models/alert_message.dart` centraliza las traducciones de avisos, confirmaciones y errores de API/SDK. Los mensajes externos desconocidos usan un texto de respaldo en español. Los diálogos propios de Android o iOS, como el permiso de ubicación, dependen del idioma del dispositivo.

## Espaciado de acceso y tienda

El formulario de acceso conserva su diseño anterior: cabecera verde, logo y tarjeta blanca redondeada. La tarjeta comienza a 336 px del contenido. La tarjeta, el logo y los círculos decorativos se desplazaron juntos 56 px respecto de la versión anterior, manteniendo el desplazamiento al abrir el teclado. La tienda incorpora una cabecera simple, portada con margen, datos agrupados, tarjetas de productos y controles de cantidad con áreas de toque amplias. La personalización conserva la validación de opciones y extras.

Las confirmaciones atenúan también las áreas de status bar y navegación del sistema. El sombreado se mantiene durante el cierre del diálogo y luego se restaura; se verifica tanto al cancelar como al ir al login desde una tienda.

## Respuesta de entrada de texto

Los campos de login mantienen nodos de foco propios: «Siguiente» pasa a la contraseña y «Hecho» envía el formulario. El teclado se solicita en el primer ciclo de foco; las pruebas verifican que un cambio de insets no pierda ni el foco ni el texto. El desplazamiento manual del formulario ya no cierra el teclado.

La escala de texto tiene igualdad por configuración, de modo que cambiar únicamente los insets del teclado no se anuncie como una escala nueva. La cabecera decorativa se reutiliza como widget constante dentro de un RepaintBoundary. La medición del 6 de noviembre de 2026 se realizó en un Motorola moto g04s con Android 14 y Gboard. La app instalada era debug/JIT. Sus registros mostraron 860–1.049 ms entre solicitar y mostrar el teclado, con saltos de fotogramas. En la prueba profile/AOT, el primer inset llegó en 306 ms (login), 141 ms (registro) y 140 ms (búsqueda de tienda); Android notificó el teclado completamente visible en 538, 355 y 356 ms. Son muestras puntuales, con datos de catálogo simulados, no un benchmark controlado de toda la app. Los saltos registrados al arrancar el runner no se incluyen como latencia del teclado.


## Títulos de categorías y diagnóstico en dispositivo

Inicio conserva «¿Qué se te antoja hoy?» aunque no haya categorías. Cada tarjeta usa el nombre recibido y evita etiquetas vacías. El backend local devolvía `name: null` porque `app/Cate.php::getLang` descartaba el nombre base cuando faltaba la traducción española. Se corrigió ese accesor en el backend compartido por web y app, sin modificar los registros de la base de datos. Las pruebas del backend cubren el respaldo de traducciones; las pruebas Flutter cubren catálogo vacío y nombres incompletos.

`integration_test/keyboard_latency_test.dart` mide el primer inset del teclado nativo en login, registro y búsqueda usando datos simulados, sin enviar credenciales ni pedidos. Ejecutar con `flutter drive --profile --driver=test_driver/keyboard_driver.dart --target=integration_test/keyboard_latency_test.dart -d <dispositivo>`. Al terminar, reinstalar el APK normal generado con `flutter build apk --profile --target=lib/main.dart`; el runner no debe quedar como app de uso diario. Conservar la misma firma para actualizar sin borrar los datos.

La configuración de VS Code de la carpeta principal incluye profile, release y debug. Para evaluar fluidez usar profile en un dispositivo físico, como indica https://docs.flutter.dev/perf/ui-performance. Debug mantiene hot reload y no representa el rendimiento final.


## Sesión, perfil e inicio

La sesión recibida del API (`access_token`, tipo, vencimiento y carrito asociado) se persiste antes de completar login/registro. Las peticiones GET, POST y multipart incluyen Bearer; cerrar sesión elimina el token. Una instalación antigua que solo conservó `user_id` se convierte en invitado al iniciar, sin borrar el carrito, para evitar consultas privadas sin token. Necesita iniciar sesión una vez para obtener el token.

El carrito de invitado se muestra vacío sin consultar endpoints privados ni emitir un aviso de error. Visitar tiendas como invitado tampoco consulta `cartCount`; iniciar un pedido sí requiere sesión. El inicio respeta la dirección de entrega confirmada y carga los pedidos en segundo plano, sin bloquear el catálogo ni refrescar GPS en cada apertura.

El perfil separa accesos y secciones, conserva los datos visibles durante la recarga y evita duplicarla al volver. Pedidos abre todos los pedidos; los accesos en curso e historial mantienen sus filtros. Gestionar cuenta omite la contraseña vacía y renueva la sesión cuando se cambia la contraseña.

Cámara solicita permiso nativo Android antes de abrirse y permite abrir Ajustes si está bloqueado permanentemente. Galería usa el selector del sistema, sin permiso de acceso a toda la biblioteca. Ambos explican la selección y permiten cancelar sin subir archivos; solo la imagen confirmada se envía al perfil. No se solicita metadata completa. `permission_handler` 12.0.1 conserva compatibilidad con compileSdk 36.


## Cambiar de tienda con un carrito existente

Un carrito anterior no bloquea explorar otra tienda. Al agregar productos, se consulta el carrito actual del servidor y, si pertenece a otra tienda, se pide confirmar su reemplazo. Cancelar conserva los productos; confirmar vacía el carrito remoto, comprueba que quedó vacío y después agrega el nuevo producto. Si falla el vaciado no se agrega nada. Las cantidades y el botón de carrito de una tienda solo corresponden a sus productos.

El carrito de una tienda cerrada permanece visible para conservarlo o vaciarlo, con una explicación y el pago desactivado. No redirige a Inicio ni impide elegir otra tienda. Las pruebas cubren conservar, reemplazar, fallo remoto al vaciar y bloqueo de pago cuando la tienda está cerrada.


## Presentación de carrito y pedidos

El carrito usa `store_meta.logo` (campo entregado por el backend) y conserva `img` como respaldo para contratos anteriores. Los botones de Mis pedidos ocupan el mismo ancho, con altura mínima de 52 px y separación uniforme. El detalle agrupa tienda, número y total en la cabecera, usa tarjetas espaciadas y colores de marca en el mapa. Los pedidos cancelados conservan su detalle y detienen el refresco, en lugar de redirigir a Inicio. Las pruebas verifican logo, igualdad de tamaños de los botones y detalle con texto ampliado en 320 y 430 px.


## Arranque compartido con repartidores

`lib/views/widgets/brand_launch.dart` mantiene la misma composición en las dos apps: marca vectorial, etiqueta verde suave y detalle lima. Delivery usa el icono de moto y «Repartidor». Los recursos nativos y web se renderizan desde esa composición, sin recuadros sobre el logo. Android 12 conserva el icono de sistema y añade el nombre/rol en su imagen de marca. La barra superior conserva verde con iconos blancos.

Para regenerar los recursos de ambas aplicaciones, ejecutar desde `user`: `flutter test tool/generate_launch_assets.dart`. Si también se regeneran los iconos con `generate_brand_assets.dart`, ejecutar el generador de arranque al final.


## Iconos adaptativos y recorte del arranque

Los iconos Android separan el fondo lima del símbolo de la casa; el sistema puede aplicar formas circulares, cuadradas y otros contornos sin recortar el dibujo. Incluyen versiones redondas de compatibilidad y capa monocromática. iOS y web usan iconos a fondo completo; las variantes web maskable conservan margen adicional. El icono nativo de Android 12 tiene una composición independiente y más pequeña para respetar la máscara circular del splash; el logo horizontal de Flutter mide 180 px.

Desde `user`, regenerar en este orden: `flutter test tool/generate_launcher_icons.dart` y `flutter test tool/generate_launch_assets.dart`. La primera herramienta comprueba los píxeles del dibujo dentro de la zona circular segura. Medidas de referencia: [iconos adaptativos](https://source.android.com/docs/core/display/adaptive-icons) y [splash de Android](https://developer.android.com/develop/ui/views/launch/splash-screen).

Integración con el panel existente: [push de las tres apps](docs/PUSH_NOTIFICATIONS.md).

Verificación de esta integración: [pruebas y compilaciones de push](docs/PUSH_VALIDATION.md).
