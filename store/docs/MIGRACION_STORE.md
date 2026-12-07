# Migración de Store Ionic a Flutter

## Mapa de rutas

| Ionic | Flutter | Comportamiento |
|---|---|---|
| login | /login | Sesión segura; tienda pendiente no recibe acceso |
| signup | /signup | Alta sujeta a activación administrativa |
| changepass | /changepass | Solicitud y validación OTP de recuperación |
| home | /home | Panel, disponibilidad y pedidos activos |
| my | /my | Activos, completados, cancelados y búsqueda |
| detail | /detail/:id | Detalle obtenido del API por ID |
| dboy/:id | /dboy/:id | Selección y asignación de repartidor |
| item | /item | Catálogo con activos e inactivos |
| product/:type, edit | /product/:id o /product | Alta/edición, variantes y fotografía |
| category | /category | Alta, edición, estado y eliminación validada |
| account | /account | Perfil, foto, accesos y cierre de sesión |
| schedule | /schedule | Siete días, dos turnos y selector de hora nativo |
| plan | /plan | Plan actual y solicitudes revisadas por administración |
| contact | /contact | Teléfono, correo, WhatsApp y sitio |
| setting | /setting y /shipping | Datos, ubicación y gastos de envío |
| delivery, folder/:id | /my, /home | Sustituyen pantallas de plantilla |
| lang | /login | Español configurado con LANGUAGE_ID; sin selector ficticio |
| complementos | /addons/:id | Opciones ofrecidas y límites para cada producto |

## Decisiones de compatibilidad

- Las operaciones usan el prefijo `/api/store/` y la identidad de la sesión. La autorización y los precios finales siguen siendo responsabilidad del backend.
- Un 401 elimina la sesión; un 500 o una respuesta inválida permite reintentar sin perderla.
- No se guardan contraseñas. La configuración persistida usa una lista de campos públicos permitidos.
- OTP de recojo disponible para pedidos de efectivo a domicilio asignados/en camino; no puede completar un pedido desde tienda ni saltarse el OTP final del repartidor.
- Las presentaciones no se limitan a tres. El multipart respeta `file` y los arreglos indexados que espera Laravel.
- El catálogo público sigue excluyendo los productos inactivos. El endpoint autenticado permite administrarlos y reactivarlos sin mostrar productos ajenos.
- Los complementos seleccionados por el comerciante son las opciones ofrecidas; una categoría de elección única para el cliente puede ofrecer varias alternativas.
- Las renovaciones pagadas quedan pendientes en `StorePlan::addNew`. Las gratuitas pueden aprobarse en servidor. El cliente no envía importes calculados ni IDs de pago inventados.
- Los permisos de cámara, fotos, ubicación y avisos se solicitan al usar la función correspondiente. El polling se limita a pantallas de pedidos visibles y a la app en primer plano.

## Cambios del backend local

Solo se modifican dos archivos de aplicación para la visibilidad del catálogo. Se añade `tests/Feature/StoreCatalogVisibilityTest.php`; no se tocaron datos de la base real. El patch adjunto permite trasladar el cambio a otro entorno.

## Pendientes de validación con servicios reales

Acceso con una tienda activa, una venta completa entre cliente/tienda/repartidor, OTP enviado por los servicios reales, fotos en dispositivos físicos, permisos/GPS y visualización de mapas con las restricciones de la clave de Tienda, entrega push FCM/APNs y firma de distribución. Las credenciales operativas no fueron proporcionadas ni se crearon transacciones reales.

Los assets legales heredados mencionan Jálate y condiciones mexicanas. Se conservaron como contenido existente; el titular debe validar su vigencia para D’todo!/Huancayo antes de distribución. No se redactaron condiciones legales nuevas.

La app mantiene los identificadores de la aplicación Ionic para facilitar su sustitución. Actualizar una instalación existente también exige la misma firma de Android y los permisos/perfiles del titular en iOS.

## Revisión nativa reproducible

`tool/preview.dart` es una entrada aislada de revisión con fixtures de `test/fixtures.dart`, sin token real ni llamadas al API configurado. Se compila solo al indicar `-t tool/preview.dart`; `lib/main.dart` es siempre la entrada normal.

La entrada de revisión abre un controlador de rutas en loopback: puerto8876 en iOS y8877 en Android. Por ejemplo, `GET /route?path=/item` cambia la pantalla. En Android usar `adb forward tcp:8877 tcp:8877`. Las rutas están limitadas a las pantallas de revisión y las operaciones utilizan respuestas ficticias en memoria. Las capturas nativas se realizan con `simctl io screenshot`/`adb exec-out screencap`, conservando barras e insets reales.
