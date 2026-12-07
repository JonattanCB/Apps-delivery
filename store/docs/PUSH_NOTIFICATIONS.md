# Push de Usuario, Tienda y Repartidor

Se reutiliza OneSignal y el panel de notificaciones existente. No se creó un sistema de envío distinto.

| Selector del panel | App Flutter | App ID público del API | Clave privada del servidor |
|---|---|---|---|
| Usuario (1) | `user` | `push_app_id` | `push_rest_api` |
| Tienda (2) | `store` | `s_push_app_id` | `s_push_rest_api` |
| Repartidor (3) | `delivery` | `d_push_app_id` | `d_push_rest_api` |

## Configuración

1. En Ajustes del panel (`/setting`), guardar el App ID y la clave de envío correspondientes a cada aplicación de OneSignal. La pantalla `/push` selecciona el destino; no sustituye esos ajustes.
2. Configurar Android/FCM e iOS/APNs en los proyectos de OneSignal. Los Bundle ID/package ID deben corresponder a los proyectos Flutter y a los perfiles de firma utilizados. Los permisos/capacidades de publicación deben habilitarse en las cuentas titulares.
3. En las apps, `ONESIGNAL_APP_ID=` permite un override **público por app**. Si está vacío se usa el campo de su propio rol que entrega el API de `API_URL`. No copiar el ID de Usuario a las otras dos apps.
4. Recompilar, iniciar sesión y activar «Avisos de pedidos» en Cuenta. Si el permiso del teléfono está desactivado se ofrece abrir ajustes. En navegador no se inicializa el SDK nativo.

Las REST API Keys permanecen en el servidor y no se agregan a `.env` de Flutter ni a la respuesta del API. El cambio de `app/User.php` permite serializar los tres App ID públicos y sigue ocultando las claves privadas.

**Estado observado en la base local:** los tres App ID y las tres claves privadas estaban vacíos al comenzar esta integración. No se sustituyeron por valores inventados ni se enviaron mensajes reales. Si esas credenciales existen en otro entorno, configurar el entorno correspondiente y aplicar allí los cambios del backend.

### Identificadores nativos actuales

| App | Android package | iOS Bundle ID |
|---|---|---|
| Usuario | `com.fdaUserNewApp.App` | `com.fdaUserNewApp.App` |
| Tienda | `com.optix.dtodo.tienda` | `com.optix.dtodo.tienda` |
| Repartidor | `com.example.delivery_flutter_new` | `com.example.deliveryFlutterNew` |

Usar estos identificadores al vincular los proyectos nativos con FCM/APNs. Se conservaron los identificadores existentes; el nombre de carpeta `delivery` es independiente del package ID.

## Despliegue del backend

Los cambios del servidor están en `New web/admin/local`. Incluir en el despliegue:

- `app/User.php`
- `app/Http/Controllers/Controller.php`
- `app/Http/Controllers/PushController.php`
- `app/Services/PushNotificationSender.php`
- `config/services.php`

Después de configurar el servidor, limpiar o regenerar su caché de configuración con el procedimiento habitual de Laravel (`php artisan config:clear`). Este ajuste de push no añade tablas ni requiere migraciones. Los App ID y las claves se guardan desde Ajustes del panel; las variables `ONESIGNAL_*` del backend documentan las opciones adicionales del emisor.

## Comportamiento

- Permiso solicitado exclusivamente al activar la preferencia. El resultado del permiso no se deduce de la preferencia local.
- Se conserva la etiqueta `user_id` de las apps Ionic para los envíos específicos del servidor. Cada app lee su App ID propio; no se mezclan las tres configuraciones.
- Cambiar de sesión/cerrar sesión o recibir un 401 desvincula la identidad anterior. No se vincula una identidad que haya cambiado mientras estaba abierto el diálogo de permisos.
- En primer plano se solicita actualizar únicamente las pantallas de pedidos visibles. Tocar una notificación abre Pedidos en Usuario e Inicio en Tienda/Repartidor. No se navega a URLs arbitrarias del payload.
- Revocar y volver a conceder el permiso del sistema restaura la suscripción sin conservar un estado interno de activación anterior.
- Se conservan eventos de apertura recibidos antes de montar el navegador Flutter, evitando perder el toque al arrancar.
- Los tres clientes usan el mismo `PushService`, `PushController` y `PushPreferences`, con adaptadores al estado y sesión de cada proyecto.
- iOS usa `aps-environment` de desarrollo en Debug y producción en Release; se mantienen las demás capacidades existentes. Las notificaciones enriquecidas/extensiones de medios no se añadieron.

## Emisor del panel

`App\Services\PushNotificationSender` usa el endpoint actual de OneSignal mediante el cliente HTTP de Laravel. Selecciona destinatarios con filtros de `user_id`, sin combinar segmentos con filtros. El envío general exige una identidad registrada; se excluye la etiqueta heredada `NAN`.

`ONESIGNAL_ENDPOINT` permite configurar el endpoint de servidor; por defecto es `https://api.onesignal.com/notifications?c=push`. `ONESIGNAL_AUTH_SCHEME=Key` es el valor predeterminado actual. Se conserva la opción `Basic` para entornos que necesiten su configuración de autenticación heredada.

`ONESIGNAL_DELIVERY_ANDROID_CHANNEL_ID` y `ONESIGNAL_STORE_ANDROID_CHANNEL_ID` son opcionales. Vacíos usan el canal predeterminado del proveedor; se eliminaron IDs fijos de canales antiguos que podían pertenecer a otro proyecto.

Solo se informa aceptación cuando el proveedor devuelve un ID de mensaje. Un HTTP 200 sin ID no se considera envío aceptado. Aceptación del proveedor no certifica entrega al dispositivo.

Referencias primarias: [envío y selección de destinatarios](https://documentation.onesignal.com/reference/create-message), [API push y autenticación](https://documentation.onesignal.com/reference/push-notification).

## Verificación y límites

Se ejecutan suites Flutter, pruebas de rol/sesión/carrera de permisos y pruebas del límite nativo del SDK con MethodChannels simulados. El backend usa `Http::fake` para comprobar ID, clave, filtros, idioma y respuesta, sin envíos reales. `SecurityHardeningTest` comprueba que las claves siguen fuera de serialización y conserva las restricciones existentes.

Las compilaciones de iOS Simulator no certifican perfiles de distribución ni APNs. Los tests de SDK/proveedor simulados no sustituyen una prueba con App ID, claves, FCM/APNs y dispositivos suscritos reales. PHPStan no estaba instalado en `vendor/bin`; se verificó sintaxis PHP y PHPUnit, sin afirmar una pasada de PHPStan.

La ejecución local de PHPUnit se realizó con PHP 8.5.12 y mostró deprecaciones de dependencias heredadas. No se certificó el runtime PHP 8.4 del hosting en esta revisión.

Resultados ejecutados y hashes de los APK: [PUSH_VALIDATION.md](PUSH_VALIDATION.md).
