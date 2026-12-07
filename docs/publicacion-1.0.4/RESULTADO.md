# Resultado de verificación · 1.0.4 (5)

Comprobaciones realizadas sobre las tres apps y el backend actualizado el 14/11/2026.

| Comprobación | Cliente | Tienda | Repartidor |
|---|---|---|---|
| Analizador Flutter | Sin incidencias | Sin incidencias | Sin incidencias |
| Pruebas Flutter | 124 aprobadas | 46 aprobadas | 104 aprobadas |
| Compilación AAB release con firma propia | Correcta | Correcta | Correcta |
| Compilación iOS Simulator | Correcta | Correcta | Correcta |
| Manifiesto del AAB | 1.0.4 / 5, API 36 | 1.0.4 / 5, API 36 | 1.0.4 / 5, API 36 |
| Orientación de la actividad principal | Vertical | Vertical | Vertical |
| Validación estructural con bundletool | Correcta | Correcta | Correcta |
| Firma criptográfica completa del AAB | Correcta | Correcta | Correcta |
| ELF64 a 16 KB | 8 bibliotecas correctas | 8 bibliotecas correctas | 8 bibliotecas correctas |
| Configuración del empaquetado | PAGE_ALIGNMENT_16K | PAGE_ALIGNMENT_16K | PAGE_ALIGNMENT_16K |

Total: **274 pruebas Flutter**, además de **79 pruebas del backend con 721 aserciones**. Backend: SQLite en memoria, sin ejecutar eliminaciones ni migraciones sobre cuentas reales. El SDK de notificaciones se prueba con canales simulados y el HTTP externo con respuestas falsas, incluidos rechazo, reintento y eliminación idempotente.

Las pruebas nuevas cubren contraseña/confirmación, errores que conservan la sesión, eliminación aceptada que limpia la sesión, migración de tokens, reinstalación con Keychain antiguo, separación de roles/cuentas, borrado de datos asociados, solicitudes con pedidos activos, CSRF, rechazo del borrado por GET y reintento ante fallo del proveedor.

Los manifiestos compilados no contienen permisos de ubicación en segundo plano, acceso masivo a imágenes/vídeos, administración de almacenamiento ni ID de publicidad. Se verificó la configuración vertical. El soporte tablet se prueba con tamaños de pantalla Android/iOS, texto ampliado y teclado; la verificación previa de iPad se conserva en la auditoría inicial. La rotación en todos los dispositivos/modos de ventana y una ejecución nativa en páginas de 16 KB no se declaran certificadas por estas comprobaciones de compilación.

Las desconexiones de Atlas interrumpieron intentos anteriores. Los resultados finales proceden de copias temporales de las fuentes en el almacenamiento del equipo y se comprobó que los archivos Dart de esas copias coinciden con el proyecto de Atlas. Las compilaciones se validaron con bundletool oficial 1.18.3. El aviso de integración SPM del plugin de mapas no impidió las compilaciones iOS.

Los AAB guardados en `dist/validation/` contienen el `.env` de desarrollo y no deben enviarse a producción. Tras configurar el HTTPS público, el correo real y los servicios del hosting, usar `python3 tool/release.py build --online` para generar y revisar los definitivos. No se afirma que se hayan completado formularios, pruebas cerradas o revisión de Google Play, ni probado pagos/entregas de notificaciones con cuentas reales aún no creadas.
