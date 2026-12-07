# Auditoría inicial de Cliente, Tienda y Repartidor

> Correcciones posteriores y preparación de la versión 1.0.4 (5): [PUBLICACION_PLAY_STORE.md](PUBLICACION_PLAY_STORE.md). Los hallazgos de este documento reflejan el estado inicial; consultar el informe de publicación para su resolución y las verificaciones actuales.

Fecha: 14 de noviembre de 2026, zona America/Lima. Proyectos revisados: `user`, `store` y `delivery`. Flutter 3.47.9 / Dart 3.13.7.

**Resultado: las tres apps requieren correcciones y configuración de producción antes de enviarse a Google Play.** El bloqueo vertical y las comprobaciones de interfaz están implementados. Las pruebas locales no equivalen a aprobación de Google Play ni certifican el servidor, los servicios externos o los formularios de Play Console.

## Cambios realizados

- En las tres apps: orientación `portraitUp` antes de iniciar Flutter, `screenOrientation="portrait"` en Android y únicamente orientación vertical para iPhone e iPad en `Info.plist`.
- Se mantiene `TARGETED_DEVICE_FAMILY = "1,2"` en Xcode: aplicaciones universales para iPhone e iPad. No se restringe la instalación solo a teléfonos.
- Android conserva `resizeableActivity="true"`. Se añade el opt-out temporal `PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY` para respetar el bloqueo en tablets al apuntar a Android 16. GPS y cámara son características opcionales; no se excluyen tablets por carecer de ellos.
- iOS: `UIRequiresFullScreen` para el modo compatible de versiones anteriores y un `PortraitFlutterViewController` que solicita el bloqueo con `prefersInterfaceOrientationLocked` en iPadOS 26 o posterior. El storyboard usa ese controlador. También declara orientación vertical y desactiva la autorrotación del controlador Flutter.
- Cliente: contenido centrado con ancho máximo de 840 puntos en pantallas grandes y `MediaQuery` ajustado al ancho real disponible. La altura de las tarjetas de tendencias considera el tamaño de letra; se corrigió un desbordamiento detectado en tablet.
- Tienda y Repartidor: se conservan sus formularios con ancho limitado y sus distribuciones adaptables existentes, comprobadas con las nuevas pruebas.
- Las tres apps declaran explícitamente `targetSdk = 36`. Cliente ya lo declaraba; Tienda y Repartidor dependían del valor del SDK de Flutter.
- Repartidor: se elimina la firma de depuración de `release`. Las publicaciones requieren `android/key.properties` y una clave propia. No se ha creado ni sustituido la identidad o clave de una app publicada.
- Cliente: se elimina el permiso general de HTTP sin cifrar. La política de red solo admite HTTP para los hosts configurados de API/sitio durante desarrollo y exige TLS para los demás destinos.

## Rotación y compatibilidad: límites de los sistemas

El bloqueo queda solicitado en todas las capas que controla la app. No se puede garantizar que todos los sistemas, modos de ventana o ajustes del usuario respeten una orientación fija.

Android 16 ignora normalmente las restricciones en pantallas de al menos 600 dp. Se usa su excepción temporal. Al apuntar a API 37, Android elimina esta excepción en pantallas grandes. Por eso las pruebas incluyen ventanas horizontales y redimensionadas, aunque la orientación solicitada sea vertical. [Android 16](https://developer.android.com/about/versions/16/behavior-changes-16), [Android 17](https://developer.android.com/about/versions/17/changes/ff-restrictions-ignored).

Apple ha deprecado `UIRequiresFullScreen`; en iPadOS moderno no impide todos los cambios de tamaño. El bloqueo mediante `prefersInterfaceOrientationLocked` es una preferencia: el sistema puede desactivarlo, por ejemplo en ventanas que no ocupen la pantalla completa. [Migración de iPad](https://developer.apple.com/documentation/technotes/tn3192-migrating-your-app-from-the-deprecated-uirequiresfullscreen-key), [Bloqueo de interfaz](https://developer.apple.com/documentation/uikit/uiviewcontroller/prefersinterfaceorientationlocked).

## Verificación local

| Comprobación | Cliente | Tienda | Repartidor |
|---|---|---|---|
| `flutter analyze --no-pub`, después de los cambios | Sin incidencias | Sin incidencias | Sin incidencias |
| Suite completa `flutter test --no-pub` | 121 aprobadas | 45 aprobadas | 103 aprobadas |
| Nuevos escenarios tablet incluidos en la suite | 10 aprobados | 10 aprobados | 10 aprobados |
| Compilación Android debug | Correcta | Correcta | Correcta |
| Compilación iOS Simulator debug | Correcta | Correcta | Correcta |
| ELF64 y empaquetado ZIP a 16 KB, APK debug | Correctos, 7 bibliotecas | Correctos, 7 bibliotecas | Correctos, 7 bibliotecas |

Total: **269 pruebas aprobadas**. Las 30 pruebas nuevas recorren 260 combinaciones de pantalla/ruta: variantes Android e iOS; tamaños lógicos 600×960, 768×1024, 1024×1366, 1366×1024 y 500×700; escala de texto 1,3 y comprobación adicional del teclado en acceso. Se inspeccionaron visualmente las tres capturas de inicio a 768×1024 con datos simulados. No son capturas de pedidos reales.

Se instalaron y abrieron las tres compilaciones en un simulador iPad (A16) con iPadOS 27.2, sin fallos de arranque observados. Se guardaron capturas nativas de bienvenida/acceso; no se completaron pedidos contra el servidor de desarrollo. La rotación física y todos los modos de ventanas siguen requiriendo pruebas en dispositivos.

Se validaron el XML de Android, los plist y la configuración de orientación. Se inspeccionaron los APK compilados con `aapt2`: API objetivo 36 y soporte de pantallas grandes. No aparecen permisos de ubicación en segundo plano ni lectura masiva de fotos/vídeos en los manifiestos finales inspeccionados.

La revisión de 16 KB comprueba las alineaciones de segmentos ELF64 y la posición ZIP de bibliotecas sin comprimir. **No sustituye probar en un dispositivo con páginas de 16 KB ni verificar cada AAB release final.** [Requisito y pruebas de 16 KB](https://developer.android.com/guide/practices/page-sizes).

Durante la primera ejecución se desconectó Atlas; esas pruebas fallaron por errores de E/S y se descartaron. Tras reconectar se comprobó la persistencia de los cambios y se repitieron las verificaciones. En Tienda se detectó además una caché SPM con la antigua ruta `store_new_flutter`; se actualizó a `store` conservando copia temporal del estado anterior.

## Hallazgos que bloquean o condicionan la publicación

### P0 — Servidor de desarrollo mediante HTTP: las tres apps

Los `.env` activos apuntan a HTTP; Tienda y Repartidor también declaran `SITE_URL` HTTP. Los hosts configurados son de desarrollo local. Login, pedidos y demás datos personales no deben distribuirse con esta configuración. Cliente antes permitía HTTP globalmente; la reducción de permisos no cifra las excepciones de desarrollo.

Acción: configurar API, sitio, recursos y scripts de pago en dominios públicos HTTPS, retirar las excepciones HTTP del paquete de producción y comprobar el certificado y todos los flujos desde una red externa. No basta con cambiar una cadena a `https` si el servidor no ofrece TLS válido. [Datos de usuario y transmisión segura](https://support.google.com/googleplay/android-developer/answer/10144311).

### P0 — Eliminación de cuenta y datos: Cliente y Tienda; revisar Repartidor

No se encontró una acción de eliminación de cuenta en las pantallas ni una implementación correspondiente en los clientes revisados. Cliente y Tienda permiten registro. Sus políticas mencionan una opción de eliminación que no aparece implementada. Repartidor debe revisar también cómo se crean y administran sus cuentas, incluida cualquier alta externa vinculada desde la app.

Acción: implementar una solicitud real desde la app conectada al backend, revocar la sesión y tratar los datos asociados; publicar además una página web accesible para solicitar la eliminación fuera de la app. Documentar qué datos se conservan por obligaciones aplicables y durante cuánto tiempo. No simular la eliminación borrando solo las preferencias locales. El endpoint y la ejecución del borrado en servidor no se han auditado. [Requisitos de eliminación](https://support.google.com/googleplay/android-developer/answer/13327111).

### P0 — Política de privacidad desactualizada: las tres apps

`user/assets/legal/privacy.txt` contiene enlaces `dtodo.local` y referencias a servicios no comprobados. Los documentos de Tienda y Repartidor todavía identifican Jálate, dominios mexicanos y otros servicios/SDK. Incluyen afirmaciones de recogida de contactos o ubicación con la app cerrada que no corresponden a los permisos y flujo de primer plano revisados. Los enlaces de eliminación declarados no acreditan una vía operativa de D’todo!.

Acción: sustituirlos por políticas propias y veraces, con responsable/contacto reales, datos tratados, finalidades, terceros (mapas, push, pagos), conservación, seguridad y eliminación. Publicar la URL pública requerida en Play Console y hacerla accesible en la app. La identidad legal y los plazos deben ser definidos por el titular; no se han inventado. [Política de datos de usuario](https://support.google.com/googleplay/android-developer/answer/10144311).

### P0 — Firma release ausente: Tienda y Repartidor

No existe `android/key.properties` local en esos proyectos. Repartidor anteriormente firmaba release con la clave debug; se corrigió para exigir configuración propia. Cliente sí dispone de configuración de firma, sin validar en esta auditoría su correspondencia con la clave de subida registrada en Google Play.

Acción: usar las claves de subida correctas de cada ficha, configurar Play App Signing y generar sus AAB finales. No generar claves sustitutivas para apps existentes sin comprobar su identidad en Console. Revisar `versionCode`: los proyectos declaran `1.0.3+4`; debe superar el código ya publicado en cada ficha.

### P1 — Identidad de Repartidor de ejemplo

Android usa `com.example.delivery_flutter_new` y iOS `com.example.deliveryFlutterNew`. No se cambiaron automáticamente porque la identidad debe coincidir con las fichas, certificados, mapas y notificaciones existentes.

Acción: confirmar si se publicará como app nueva o actualización y establecer/verificar los identificadores definitivos antes de registrar servicios externos.

### P1 — Data safety y acceso del revisor: sin acceso a Play Console

No se han visto las declaraciones enviadas de Seguridad de los datos, público objetivo, anuncios, clasificación de contenido, ficha, países o credenciales de revisión. No se puede declararlas correctas desde el código.

Inventario para contrastar, no formulario definitivo: identidad y contacto, ubicación/direcciones, fotografías subidas, pedidos y compras, identificadores de sesión/dispositivo y notificaciones. Cliente y Repartidor incluyen pagos/Openpay; Tienda gestiona el negocio y planes. Determinar por separado qué datos salen del dispositivo, son obligatorios/opcionales, se comparten con terceros y sus finalidades. Comprobarlo con backend y proveedores. Proporcionar cuentas de prueba funcionales por rol y acceso a pedidos de prueba sin depender de la red local. [Datos de usuario](https://support.google.com/googleplay/android-developer/answer/10144311), [Acceso y pruebas](https://support.google.com/googleplay/android-developer/answer/14151465).

### P1 — Notificaciones y pagos: integración operativa pendiente

Los App ID de OneSignal están vacíos en la configuración local revisada. Las pruebas cubren la integración con servicios simulados; no certifican entrega real FCM/APNs. Configurar IDs por rol y probar permisos, recepción, apertura y cierre de sesión en dispositivos reales.

Las compras de comida y servicios físicos pueden usar una pasarela externa. Hay que probar Openpay y la configuración de producción del backend, incluidos errores, pagos pendientes, duplicados y conciliación. La pantalla de planes de Tienda solicita revisión de transferencias/efectivo y enlaza al portal: **si esos planes venden acceso a funciones digitales**, debe revisarse la obligación de Play Billing o una excepción aplicable antes de distribuir. El modelo comercial no queda determinado por el código. [Política de pagos](https://support.google.com/googleplay/android-developer/answer/9858738).

### P2 — Almacenamiento de sesión de Cliente

Cliente guarda el `access_token` usando `SharedPreferences`; Tienda y Repartidor usan un almacén seguro para el token. Se recomienda migrar Cliente a Keychain/Keystore con migración de sesiones, pruebas de cierre de sesión y control de datos persistidos. No se ha cambiado en este trabajo para evitar alterar la autenticación mientras se audita.

### P2 — Validación nativa y mantenimiento

Comprobar rotación física, arranque, teclado, mapas y selección de fotos en tablets Android e iPad reales. Probar el AAB release en Android con páginas de 16 KB y usar el informe previo al lanzamiento de Play. La compilación iOS advierte que el plugin de mapas todavía usa integración sin SPM; hoy compila, pero requiere seguimiento al actualizar Flutter.

## Cierre antes del envío

1. HTTPS público y backend operativo; repetición de flujos reales por rol.
2. Eliminación real de cuenta/datos y página externa, según el alcance aplicable a cada app.
3. Políticas propias y URLs públicas coherentes con los datos tratados.
4. Identidad, firma, códigos de versión y AAB definitivos por ficha.
5. Confirmar pagos/planes, OneSignal y restricciones de las claves públicas de mapas por paquete/certificado o bundle ID.
6. Completar y contrastar Data safety, acceso del revisor, clasificación y ficha en Play Console.
7. Verificar el paquete release y el informe de pruebas de Play; realizar pruebas reales de tablet/iPad y servicios externos.
8. Si corresponde a una cuenta personal nueva, cumplir la prueba cerrada exigida antes de solicitar producción. [Requisito de pruebas](https://support.google.com/googleplay/android-developer/answer/14151465).

API 36 es el nivel requerido para nuevas apps y actualizaciones desde el 31 de agosto de 2026, según la documentación consultada. Las tres compilaciones Android inspeccionadas lo cumplen. [Requisito vigente de API objetivo](https://support.google.com/googleplay/android-developer/answer/11926878).

Evidencias: carpeta [auditoria-2026-11-14](auditoria-2026-11-14/), con registros de pruebas/compilaciones, capturas tablet y detalle de alineación de bibliotecas. Los APK debug no son paquetes de publicación. Los `Runner.app` generados son para simulador; no son archivos IPA firmados para distribución.
