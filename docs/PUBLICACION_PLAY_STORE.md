# Preparación de publicación · D’todo! 1.0.4 (5)

Responsable indicado por el titular: **Jonattan Contreras Baltazar**. Las tres aplicaciones son nuevas. Los nombres legales son configurables; no es necesario cambiar los identificadores para modificar el nombre visible.

## Estado del código

| App | Android applicationId | Versión / código | API objetivo |
|---|---|---|---|
| Cliente (`user`) | `com.fdaUserNewApp.App` | `1.0.4` / `5` | 36 |
| Tienda (`store`) | `com.fdaStoreAppNew.app` | `1.0.4` / `5` | 36 |
| Repartidor (`delivery`) | `com.dtodo.huancayo.repartidor` | `1.0.4` / `5` | 36 |

Se conservan los identificadores propios de Cliente/Tienda. Se sustituye el identificador de ejemplo de Repartidor en Android/iOS, ya que el titular confirmó que no hay apps publicadas que deban actualizarse. El bundle ID de Repartidor es también `com.dtodo.huancayo.repartidor`. Al registrar mapas, OneSignal, FCM y APNs, usar estos identificadores definitivos.

La versión visible de Cliente procede de los metadatos nativos; se eliminó el texto fijo que mostraba una versión distinta. `versionCode` no es el nivel de Android: el código 5 identifica esta entrega y API 36 identifica el sistema objetivo. Google Play exige API 36 para nuevas publicaciones a la fecha revisada. [Requisito de API](https://support.google.com/googleplay/android-developer/answer/11926878).

Quedan implementados: orientación vertical y adaptación de tablet/iPad; solicitud de eliminación en Cuenta de las tres apps; página pública de eliminación; borrado/anonimización real en el servidor; revocación de sesiones; almacenamiento seguro y migración del token de Cliente; textos propios de D’todo!; control de transporte HTTPS en release; firma propia de las tres apps; preparación de AAB; comprobación automática de configuración de publicación y alineación ELF64.

En Tienda, Android/iOS permiten consultar los planes existentes. Se retiraron las solicitudes de planes con transferencia/efectivo y los enlaces de compra externa de esas plataformas. El flujo de contratación externa queda limitado a web/escritorio. No se ha añadido facturación de productos digitales mediante Play Billing. [Política de pagos](https://support.google.com/googleplay/android-developer/answer/9858738).

## Configuración que corresponde al hosting

En el `.env` de cada app, antes de recompilar el paquete que se subirá:

```dotenv
API_URL=https://TU_DOMINIO_REAL/api/
# En Tienda y Repartidor:
SITE_URL=https://TU_DOMINIO_REAL/
PRIVACY_CONTROLLER_NAME="Jonattan Contreras Baltazar"
PRIVACY_CONTACT_EMAIL=TU_CORREO_REAL
ACCOUNT_DELETION_PATH=account-deletion
```

Los valores de ejemplo se deben sustituir por datos reales. El correo aún no fue proporcionado por el titular y se dejó vacío. El `.env` móvil se incluye en el paquete y contiene únicamente configuración pública. No colocar allí contraseñas SMTP, claves privadas Openpay, claves REST de OneSignal ni credenciales del hosting. Cambiar `.env` exige recompilar la app: una app instalada no lee los cambios de este archivo en tu ordenador.

Configurar también las claves públicas de mapas con restricciones por app y por certificado de firma de Google Play. `ONESIGNAL_APP_ID` puede quedar vacío para usar el App ID público de su rol entregado por el backend; si se sobrescribe en Flutter debe coincidir con el del servidor para poder atender también la eliminación en el proveedor. Las claves privadas se guardan solo en el panel/backend.

Las compilaciones release rechazan un API/sitio HTTP durante el arranque. Android release tampoco admite excepciones de tráfico sin cifrar. Se mantiene la configuración de desarrollo original para Debug; los paquetes hechos con esa configuración sirven para validar la compilación, **no para subirlos como producción**.

## Backend: desplegar junto con las apps

La implementación está en `../New web/admin/local`. El paquete de cambios preparado corresponde a ese backend actualizado, no a la copia antigua `jalate delivery`.

Después de desplegar, configurar su `.env` con `APP_URL` HTTPS, correo real/SMTP y los demás servicios del hosting; añadir:

```dotenv
PRIVACY_CONTROLLER_NAME="Jonattan Contreras Baltazar"
PRIVACY_CONTACT_EMAIL=TU_CORREO_REAL
APP_DEBUG=false
```

Ejecutar desde `admin/local` con la base de datos correcta y una copia de seguridad previa:

```bash
php artisan migrate --force
php artisan config:clear
php artisan config:cache
php artisan privacy:process-deletions
```

La nueva migración crea `account_deletion_requests`. No se ejecutó contra la base local con datos existentes; las pruebas usan SQLite en memoria. Configurar el cron habitual de Laravel para ejecutar `php artisan schedule:run` cada minuto. La tarea de eliminación se programa cada hora, evita solapamientos y también se puede ejecutar con el comando anterior. La solicitud permanece registrada si hay un error y se reintenta. Supervisar los registros y el estado de las solicitudes; después de restaurar una copia de seguridad hay que reaplicar las eliminaciones confirmadas y no reactivar cuentas borradas.

Endpoints autenticados:

- Cliente: `POST /api/account-deletion`.
- Tienda: `POST /api/store/account-deletion`.
- Repartidor: `POST /api/dboy/account-deletion`.

Todos exigen Bearer token del rol correcto, contraseña actual y confirmación. La identidad procede de la sesión, nunca de un ID enviado por el cliente. El antiguo borrado por GET deja de estar disponible.

Página pública para las tres fichas de Play: `https://TU_DOMINIO_REAL/account-deletion`. Permite verificar la cuenta sin instalar la app y tiene protección CSRF y límite de intentos. Soporte puede ayudar si el titular perdió el acceso; no se publica una vía que permita borrar a otra persona solo con conocer su correo.

Sin pedidos activos, la solicitud borra o anonimiza el perfil y sus datos personales asociados, conserva una referencia técnica y los importes/estados para trazabilidad sin el antiguo contacto de perfil, e invalida las credenciales anteriores. Se mantienen filas técnicas anonimizadas para no romper el historial de otras partes. Con pedidos activos queda pendiente; comercios/repartidores dejan de aceptar nueva actividad y los pedidos existentes pueden terminarse. La tarea completa la eliminación cuando desaparece esa condición. Debe revisarse y atenderse cualquier incidencia operativa; una solicitud pendiente no puede dejarse indefinidamente sin gestión.

La limpieza cubre direcciones, ubicación guardada, valoraciones, carrito de API, datos personales incrustados en pedidos del cliente, documentos de registro, credenciales temporales, fotos y comprobantes asociados tratados por el servicio. Los registros de otras personas involucradas en una operación no se borran por la solicitud de un tercero.

OneSignal usa ahora `external_id` por cuenta además de la etiqueta heredada para pedidos. Al eliminar una cuenta el servidor solicita borrar ese usuario con la clave del rol. Un error del proveedor deja la solicitud pendiente para reintento. Las claves REST nunca salen al cliente. Las tres apps solicitan desactivar el envío de coordenadas a OneSignal; verificar además su configuración de privacidad en el panel, especialmente en iOS. Los proveedores de pagos conservan sus propias obligaciones y mecanismos de privacidad; atender solicitudes que les correspondan desde el canal del responsable. [Eliminación de usuarios OneSignal](https://documentation.onesignal.com/reference/delete-user), [Referencia SDK](https://documentation.onesignal.com/docs/en/mobile-sdk-reference).

## Firma y generación del AAB definitivo

Cliente conserva su clave local existente. Tienda y Repartidor tienen nuevas claves de subida RSA de 3072 bits y alias `upload`, válidas para estas apps nuevas. Las claves y contraseñas son privadas y se excluyen del control de versiones:

- Clave por app: carpeta `signing/`.
- Configuración/contraseñas por app: `android/key.properties`.

Guardar una copia segura de esas carpetas/archivos antes de depender de ellas para publicar. En Google Play, activar Play App Signing y registrar la clave de subida correspondiente. Los certificados de firma de app administrados por Play se usan después para restringir los mapas en las instalaciones de la tienda.

Desde la raíz de `New apps flutter`:

```bash
python3 tool/release.py check --online
python3 tool/release.py build --online
```

Puede indicarse una app: `python3 tool/release.py build store --online`. El chequeo detecta dominios locales/de ejemplo, falta de HTTPS, correo ausente, claves privadas en la configuración móvil, versiones/SDK no esperados, firma ausente y enlaces públicos que no responden por HTTPS. No muestra contraseñas. `build` genera un AAB firmado y verifica su firma y los segmentos ELF64; lo copia en `dist/<app>/` junto a su informe.

El control de API de este script refleja el requisito consultado el 14/11/2026; debe mantenerse cuando cambien las exigencias de Play. Una clave de mapas presente no demuestra que sus restricciones, cuota y APIs estén bien configuradas; probarlo con la firma de Google Play.

## Datos y formularios de Google Play

La declaración de Seguridad de los datos debe presentarse por paquete y corresponder a todo el comportamiento de la app, backend y SDK activos. Base técnica para contrastar:

| Datos | Cliente | Tienda | Repartidor | Uso principal |
|---|---|---|---|---|
| Nombre, correo, teléfono, ID de cuenta | Sí | Sí | Sí | Cuenta, soporte y operación |
| Direcciones/coordenadas | Sí | Sí | Sí | Entrega, recojo y rutas |
| Fotos elegidas/cámara | Perfil | Perfil y catálogo | Perfil y comprobantes | Función solicitada |
| Pedidos y transacciones | Compras/pagos | Ventas y liquidaciones | Entregas/ganancias/crédito | Ejecutar y conciliar operaciones |
| Documentos enviados al registro web vinculado | Revisar alcance | Según alta | Según alta | Verificar solicitudes |
| Identificadores de dispositivo/suscripción | Sí | Sí | Sí | Sesión y notificaciones opcionales |
| Datos técnicos, IP y diagnósticos de SDK | Según SDK activos | Según SDK activos | Según SDK activos | Funcionamiento y estabilidad |

No declarar “no recoge datos”. Revisar la diferencia entre recogida, procesamiento efímero y compartición con proveedores según los contratos aplicables. Maps informa recogida automática de metadatos, IP, identificador propio y diagnósticos. No se accede a contactos ni a la galería completa y no se solicita ubicación en segundo plano en los manifiestos revisados. Las apps no integran redes publicitarias. [Formulario Data safety](https://support.google.com/googleplay/android-developer/answer/10787469), [Datos de Maps SDK](https://developers.google.com/maps/documentation/android-sdk/play-data-disclosure).

En las tres fichas: añadir política pública `https://TU_DOMINIO_REAL/privacy-policy`, URL de eliminación, correo real, icono, capturas de teléfono/tablet, descripción precisa, clasificación de contenido y público objetivo apropiados. Completar verificación de desarrollador e identidad. Si corresponde a una cuenta personal nueva, cumplir la prueba cerrada exigida por Google Play. [Pruebas de cuentas nuevas](https://support.google.com/googleplay/android-developer/answer/14151465).

Al crear las cuentas reales en el hosting, entregar al revisor credenciales funcionales por rol, datos de prueba y explicación de cualquier código/activación que necesite. Verificar pedidos, pagos, notificaciones y eliminación en ese entorno. Estas comprobaciones se posponen por indicación del titular hasta disponer del hosting; no se declaran realizadas.

## Evidencia y alcance

Los resultados finales de análisis, pruebas, compilación, versión/API, firma y alineación se guardan en `publicacion-1.0.4/`. Los servicios externos de pagos, notificaciones y hosting se simulan en las pruebas de código; no se usaron ni eliminaron cuentas reales. La alineación de 16 KB debe complementarse con ejecución en un dispositivo/emulador de 16 KB y el informe previo al lanzamiento de Play. La aprobación final depende de Google Play y de la configuración real de la ficha/servicio.
