# Diseño implementado de Tienda D’todo!

Registro descriptivo de la migración Flutter para Android e iOS. El contrato visual sigue siendo [DESIGN.md](../DESIGN.md), con el contexto de producto en [PRODUCT.md](../PRODUCT.md). Modo **Operate**: administrar pedidos, catálogo, horarios y cuenta con la identidad heredada D’todo!. Este documento describe valores existentes; no aprueba una nueva identidad ni añade reglas globales.

## Fuentes y conservación del sistema

La fuente de valores concretos es `lib/views/widgets/ui.dart`; `lib/config/system_ui.dart` resuelve barras del sistema y escalado de texto; `lib/app/store_app.dart` aplica el tema y las rutas. La unificación del shell se contrasta con `../user/lib/views/widgets/app_widgets.dart` y `../delivery/lib/views/widgets/ui.dart`. El resultado tiene revisión visual nativa con disposición `ship` en [shell-review.md](../.impeccable/review/shell-review.md); esta pasada documental se apoya en ese veredicto y en los valores del código. La relación de evidencia y límites está en [shell-documentation.md](../.impeccable/review/shell-documentation.md).

`DESIGN.md` conserva el contrato heredado y la decisión ya autorizada de unificar Tienda con las apps hermanas. Se precisa el alcance y las medidas existentes del shell, sin regenerar la identidad ni añadir reglas ajenas al encargo. No se crea `.impeccable/design.json`: esta actualización acotada reconcilia la extensión con el código, no regenera el sistema. La ausencia heredada de frontmatter y sidecar se registra sin repararla en esta pasada.

## Paleta observada

El widget compartido conserva la paleta de la familia D’todo!, con una diferencia deliberada: `canvas` es blanco como en User. Delivery mantiene su fondo verdoso; no se traslada a Tienda.

| Constante | Valor Flutter / hex RGB | Uso implementado |
| --- | --- | --- |
| `primary` | `0xFF006B2D` / `#006B2D` | Acción principal, iconos seleccionados, enlaces y barra superior del sistema |
| `dark` | `0xFF03451F` / `#03451F` | Encabezados y texto sobre fondos claros de acción |
| `muted` | `0xFF5D7062` / `#5D7062` | Texto secundario e iconos sin seleccionar |
| `canvas` | `0xFFFFFFFF` / `#FFFFFF` | Fondo del scaffold y continuidad blanca del cuerpo como en User |
| `lime` | `0xFFB7D600` / `#B7D600` | Color secundario del esquema e identidad gráfica |
| `soft` | `0xFFEFF7D5` / `#EFF7D5` | Disponibilidad abierta, estados activos y sustitutos de imagen; la cápsula de navegación no usa indicador de fondo |
| `border` | `0xFFE3EBD9` / `#E3EBD9` | Bordes y divisores del tema |
| `ink` | `0xFF152B1C` / `#152B1C` | Texto principal |

El tema usa blanco para superficies y texto sobre el botón principal. Valores auxiliares, también presentes en el tema de Delivery: campos `#F6F9F2`; botón delineado `#EAF3E8` con borde `#CCDCC8`. `StatusTag` inactivo usa `#F0F2F0`; disponibilidad cerrada usa `#F0F3EE`; el borde de la cápsula inferior usa `#DCE5DA`. Son valores de implementación existentes, no una ampliación normativa del catálogo de tokens.

`ColorScheme.fromSeed` deriva los demás roles de Material 3. El código aplica un tema claro; no declara `darkTheme`. No se documenta soporte oscuro ni contraste aumentado como verificado.

## Tipografía y medidas

La familia local es **Plus Jakarta Sans**, con archivos Regular, Medium (500), SemiBold (600), Bold (700) y ExtraBold (800) declarados en `pubspec.yaml`. Los archivos Regular y Bold comparados coinciden por SHA-256 con ambas apps hermanas. No hay una nueva pareja tipográfica.

Las medidas siguientes son unidades lógicas de Flutter y tamaños de texto previos al `TextScaler`, no píxeles físicos de las capturas.

| Patrón observado | Tamaño / peso |
| --- | --- |
| `Heading` | 22 / 700 |
| Título de pantalla secundaria | 17 / 800, tracking −0.3 |
| Nombre de tienda en cabecera principal | 11 / heredado |
| Contexto «Tienda · pantalla» | 11 / 600 |
| Disponibilidad de tienda | 11 / 700 |
| Etiqueta de navegación seleccionada / en reposo | 10 / 700 y 10 / 500 |
| Botones del tema | 14 / 700 |
| Chips del tema y `StatusTag` | 12 / 700 |
| Título de estado vacío | 18 / 700 |
| Valor de fila `Info` | Tamaño del tema / 600 |

El resto del cuerpo hereda `ThemeData.light().textTheme` con la familia y color de marca. No se inventa una escala completa. Existen tamaños particulares por pantalla, por ejemplo métricas de Inicio (28 / 800); no se promueven a roles globales.

`PhoneTextScaler` conserva la transformación del escalador del sistema y ajusta según ancho: para tamaños desde 20, factor `width / 390` acotado entre 0.88 y 1.08; entre 13 y menos de 20, entre 0.96 y 1.04; para tamaños menores, factor 1. Es el comportamiento actual, no una certificación de todos los tamaños accesibles.

## Estructura, superficies y componentes

- `Screen`: scaffold y cabecera blancos, sin elevación ni elevación al desplazar y con línea inferior `border`. Ancho máximo del cuerpo 720 en vertical; ancho disponible en horizontal. La altura de AppBar en vertical es `scale(17) × 4.4` en pantallas principales o `scale(17) × 3.3` en secundarias, acotada entre 64 y 112; en horizontal es 56.
- `StoreHeader`: wordmark de 112 × 36 y contexto «Tienda · pantalla» a la izquierda; disponibilidad y nombre de tienda a la derecha, separados por 12. En horizontal, wordmark de 90 × 26 y contexto compacto sin la línea de rol/pantalla. El título de pantalla secundaria queda centrado, con hasta dos líneas; regreso usa `Navigator.maybePop` y aparece cuando hay una ruta anterior. Se conservan las acciones propias de cada pantalla.
- `StoreNavigation`: Inicio, Pedidos, Productos y Cuenta son cuatro destinos implementados en una cápsula blanca, radio 32 y borde `#DCE5DA`, sin indicador relleno. Iconos de 23 en vertical y 19 en horizontal; etiqueta de 10, separación icono/texto 3, color `primary` y peso 700 al seleccionar, `muted` y peso 500 en reposo. Cada destino tiene altura mínima 48 y semántica de botón/selección. El contenedor usa margen lateral 10 en vertical o 24 en horizontal, superior 7 e inferior 4; relleno horizontal interior 4 y vertical por destino 9 o 5 según orientación. La navegación se envuelve en `SafeArea`.
- La cápsula sustituye al antiguo `NavigationBar` de `Screen`. `navigationBarTheme` sigue declarado en el tema, pero su indicador `soft` no describe la navegación realmente montada.
- Las listas principales usan relleno 20; algunas páginas de información y formularios usan 24. El acceso usa ancho máximo 480, relleno 28 y desplazamiento vertical. Los detalles y formularios usan navegación apilada mediante `MaterialPageRoute`. Sin `tab`, `Screen` no muestra navegación de secciones; si existe `footer`, la tarea ocupa la zona inferior sobre blanco, línea superior `border`, `SafeArea` y relleno 20/12/20/16.
- `Section`: superficie blanca, radio 22, borde `border`, relleno interior 18 y separación inferior 18. `OrderTile` también usa radio 22, relleno 16 y separación inferior 12. `CardTheme` conserva radio 22, borde y elevación 0. El borde y el espacio proporcionan separación entre superficies blancas; no se ha añadido una familia de sombras. `Heading` deja 8 arriba, 18 abajo y 6 antes del subtítulo.
- Botón lleno: altura mínima 52, radio 16, fondo `primary`, texto blanco. Botón delineado: altura mínima 50, radio 16 y combinación auxiliar clara descrita arriba. Las confirmaciones reducen la altura mínima del botón a 48. Son mínimos definidos en el tema, no medidas comprobadas de todos los objetivos táctiles.
- `Entry`: campo relleno, borde redondeado 16, relleno 16 y separación inferior 14. Los estados no sobrescritos, incluidos foco y deshabilitado, los resuelve Flutter. El acceso identifica el campo como «Correo, teléfono o ID» y permite mostrar u ocultar contraseña.
- Chips: radio 12, relleno horizontal 10 y vertical 9, sin marca de selección. Los filtros de catálogo y pedidos asignan texto blanco al seleccionado y `dark` al resto; el tema fija fondo seleccionado `primary`.
- `StatusTag`: radio 8 y relleno horizontal 10 / vertical 6; activo en `soft` con texto `dark`, inactivo en su gris claro con texto `muted`.
- `RemoteImage`: recorte de radio 12 y sustituto gráfico cuando falla la carga. `Info` presenta `—` cuando falta el valor. Ese guion explica ausencia de dato; no genera una fecha.
- `ManagedView`: indicador inicial de carga, indicador lineal mientras trabaja, error con acción «Reintentar» y actualización por arrastre en vistas habilitadas. Los estados vacíos admiten icono, explicación y acción. Los avisos transitorios usan `SnackBar`; confirmaciones usan `AlertDialog`; selección breve puede usar hoja inferior.

## Barras del sistema e identidad

[AppSystemFrame](../lib/config/system_ui.dart) pinta el inset superior verde principal con iconos claros y el inferior con el fondo blanco del scaffold e iconos oscuros. Consume esos insets alrededor del contenido; `Screen` y las hojas conservan sus `SafeArea` correspondientes. `SystemModalObserver` identifica `PopupRoute` con barrera visible, combina sus colores reales mediante `Color.alphaBlend` y conserva el estado hasta completar el cierre de la ruta. El fallback `appModalScrim` es negro con alfa `0x8A` (aproximadamente 54%).

Durante la confirmación de abrir/cerrar tienda, ambas barras usan `Color.alphaBlend(scrim, Colors.white)` e iconos oscuros para continuar el mismo tono de la barrera sobre el cuerpo blanco. El modal tiene prioridad sobre la solicitud temporal de barras blancas de la selección de fotos. Al completar el cierre, se recupera la barra superior verde y la inferior blanca, salvo que siga activa esa solicitud de selección de fotos. Esta decisión corresponde al diálogo de disponibilidad de la tienda confirmado por el usuario.

El wordmark SVG e icono SVG de marca son idénticos por SHA-256 a los de User y Delivery. El acceso muestra el wordmark heredado con «Delivery Huancayo» dentro del propio recurso y el texto adicional «Tu tienda, en tus manos». No se altera ni se inventa una marca nueva. El nombre del negocio aparece en las cabeceras autenticadas.

El archivo `assets/brand/logo.png` tiene dimensiones 512 × 512 en las tres apps. Los 31 PNG heredados recibieron metadatos de procedencia mediante `impeccable embed-prompt`, identificados como recursos preexistentes reutilizados, sin generar ni redibujar imágenes. Esos metadatos cambian el SHA-256 del archivo sin cambiar sus píxeles; por tanto, una diferencia de hash por sí sola no demuestra drift visual. El registro `/private/tmp/store-raster-provenance.log` informa `SCAN: 31 rasters, 0 missing`. Esta pasada no realizó una comparación de píxeles. El SVG utilizado por `StoreBrand` sí coincide por hash con las apps hermanas.

## Cuenta y avisos

[AccountPage](../lib/views/account/account_page.dart) conserva las superficies blancas, radios e iconos del shell compartido. El perfil se dispone en fila: foto de 68 con marco claro, insignia de cámara y acción «Cambiar foto»; nombre de tienda 20/700, correo 12 y disponibilidad. A continuación aparecen Mi negocio (datos, horarios, gastos de envío, categorías y suscripción), Notificaciones, Seguridad y ayuda, Información legal y la acción de cierre de sesión con confirmación. Las opciones usan icono, nombre y flecha de acceso; no se cambia la identidad heredada.

El estado de avisos distingue configuración de servicio y permiso del teléfono. Sin AppID válido, muestra «El servicio de avisos aún no está configurado para Tienda» y las acciones «Comprobar configuración» y «Contactar a soporte», sin interruptor que sugiera un servicio disponible. Si quedó una preferencia previa activa, permite desactivarla en ese teléfono. Con servicio configurado aparece «Recibir avisos en este teléfono»: su valor requiere preferencia local y permiso real concedido. La activación solicita permiso; si está denegado, se explica y ofrece abrir ajustes. El observador de permisos y la actualización al volver a primer plano mantienen la presentación sincronizada.

[AppController](../lib/controllers/app_controller.dart) toma el AppID público de `ONESIGNAL_APP_ID` o, si está vacío, de `s_push_app_id` del API; comprueba su formato antes de ofrecer activación. [PushService](../lib/services/push_service.dart) prepara la suscripción y sus observadores. El usuario confirmó que aún no dispone del AppID: `.env` y [.env.example](../.env.example) lo mantienen vacío. Completar ese identificador público y la configuración del servicio sigue pendiente; no requiere introducir claves privadas en la app. La preparación en código no acredita entrega real de notificaciones.

## Arranque nativo único

[main.dart](../lib/main.dart) inicializa configuración y sesión, y espera la carga de locale/configuración con un timeout de cuatro segundos antes del primer `StoreApp(app: app, loadLocale: false)`. Ese timeout corresponde a la carga de locale, no a una duración garantizada de todo el arranque. No se monta `BrandLaunch` durante el arranque ni se añade su antigua espera de 900 ms. Si falla la preparación inicial, se presenta el mensaje de configuración de error.

Android conserva su lanzamiento nativo, incluidos recursos para Android 12 y posteriores; iOS usa `LaunchScreen` con `LaunchImage`. [generate_launch_assets.dart](../tool/generate_launch_assets.dart) genera el arte desde widgets de marca y Plus Jakarta Sans: `assets/brand/launch.png`, el wordmark nativo, la leyenda Android «TIENDA» y las tres escalas de `LaunchImage` para iOS. `assets/brand/launch.png` es artwork generado por código, no captura de un arranque. Se conserva la identidad de User/Delivery y se explicita el rol Tienda.

## Alcance compartido y evidencia

El shell de `Screen` se reutiliza en Inicio, Pedidos, Catálogo y Cuenta, así como en registro y recuperación de contraseña; detalle de pedido y asignación de repartidor; producto, categorías y complementos; edición de tienda, gastos de envío, horarios y ubicación; información, suscripción y solicitud de plan. La navegación de cuatro destinos corresponde a las cuatro secciones principales; los detalles y formularios conservan regreso o footer de tarea. El acceso y el lanzamiento tienen composición propia sobre el tema compartido, sin navegación autenticada. Esta cobertura se obtiene del uso del componente en código; no implica una captura individual de cada ruta.

La evidencia visual final del shell está en `.impeccable/review/shell-native/`: ocho superficies por plataforma (`home`, `item`, `account`, `detail-102`, `product-10`, `schedule`, `plan`, `login`), con prefijos `android-` e `ios-`. Son capturas de una app instalada con fixtures de `tool/preview.dart`. El [veredicto de revisión](../.impeccable/review/shell-review.md) registra que se inspeccionaron las dieciséis, Android a 1080 × 2340 con escala de fuente 1.2 e iOS a 1206 × 2622 con escala predeterminada, y declara `ship` para el alcance completo solicitado de AppBar, cuerpo y navegación inferior, sin correcciones materiales pendientes. Las capturas anteriores de `review/native/` y el veredicto anterior de dos correcciones no son la evidencia final de esta unificación.

La pasada documental comprueba valores y referencias del código y la existencia/dimensiones de las capturas; no abre otra revisión visual ni repite builds. El constructor reportó 28 pruebas de suite y una de navegación (29 en total), análisis limpio, APK Android y compilación iOS para simulador. Esos resultados se atribuyen al constructor; no se ejecutaron de nuevo en esta pasada.

Las capturas validan presentación con datos de prueba. No certifican servicios reales ni transacciones, gestos en hardware, retroceso predictivo, teclado, selección de fotos, rendimiento, lectores de pantalla, modo oscuro, tabletas u otras escalas de letra. La ausencia de esas pruebas no se convierte en una promesa de soporte verificado. Se conserva el estilo expresamente fijado por el usuario; las recomendaciones nativas genéricas no introducen una identidad ni un patrón de navegación distintos.

La actualización de Cuenta, avisos y diálogo usa la evidencia posterior de `.impeccable/review/account-native/`: `android-account.png`, `android-account-notifications.png`, `android-dialog.png` y sus equivalentes `ios-`. El [revisor fresco](../.impeccable/review/account-review.md) inspeccionó las seis imágenes y el artwork; no encontró correcciones visuales materiales. Su única corrección solicitada fue persistir los valores y comportamientos finales en documentación, resuelta en esta actualización. Estas capturas posteriores sustituyen las de Cuenta del paquete del shell como referencia de esa pantalla; las demás capturas del shell conservan su alcance.

El constructor reportó 32 pruebas pasadas y análisis sin incidencias en `/private/tmp/store-account-tests.log` y `/private/tmp/store-account-analyze.log`; la suite incluye el scrim y su restauración en diálogo normal y con modo blanco de fotos. También reportó previews nativos Android/iOS completados para esta refinación. Se consultaron esos logs; las pruebas y builds no se repiten en la pasada documental. No se ha medido una secuencia de arranque en frío ni comprobado entrega real de push con OneSignal. El [registro documental de Cuenta](../.impeccable/review/account-documentation.md) relaciona fuentes y límites sin abrir otra revisión visual.


## Refinamiento de Inicio y detalle — 13/11/2026

Los accesos de Inicio comparten un panel de dos columnas, en lugar de chips con anchos naturales. Mantienen Productos, Categorías, Horarios y Mi plan y sus rutas. A partir de 600 de ancho útil, con texto moderado, los cuatro accesos caben en una fila. El mínimo táctil es 52 y los márgenes exteriores continúan en 20.

En detalle se agrupan cliente/llamada/dirección y datos de entrega/pago/fecha. Productos integra su título dentro de la sección y separa nombre, cantidad/presentación, complementos e importes. El total conserva exclusivamente el valor servido por el API. Una unidad ausente ya no produce un signo de multiplicación aislado. Las tarjetas de Inicio y Pedidos permiten que el estado salte de fila con contenido largo.

Se preservan marca, verde, tipografía, shell y condiciones de confirmación, cancelación, asignación y OTP. La verificación y las limitaciones están en [VALIDACION_LAYOUT.md](VALIDACION_LAYOUT.md).
