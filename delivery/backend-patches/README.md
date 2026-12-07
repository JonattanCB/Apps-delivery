# Corrección aplicada al backend local

Estos parches ya se aplicaron en `New web/admin/local`: primero `accept-order.patch` y después `accept-credit-recovery.patch`. No se modificaron registros reales para probarlos.

La prueba `DeliveryAcceptanceTest.php` también está instalada en `tests/Feature/DeliveryAcceptanceTest.php` del backend y usa SQLite en memoria. Ejecutar allí `php vendor/bin/phpunit --filter DeliveryAcceptanceTest`.

`order-vehicle.patch` añade `dboy_vehicle` a la respuesta de detalle del cliente, usando el `v_type` real del repartidor. Está aplicado en el backend local.

`DeliveryProfileUploadTest.php` prueba el endpoint de foto con un PNG real y una sesión de repartidor, SQLite en memoria y una carpeta temporal aislada. Ejecutar desde `New apps flutter` con la configuración PHPUnit del backend; no usa cuentas ni archivos de producción.

`otp-progress.patch` separa la notificación de la confirmación del código, para que un fallo de notificaciones no convierta un recojo/entrega guardado en una respuesta de error. También impide validar el recojo de pedidos cancelados o entregados. Aplicado en el backend local. `DeliveryOtpProgressTest.php` cubre esos casos con SQLite en memoria y notificaciones simuladas.
