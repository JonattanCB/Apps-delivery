# Tienda D’todo!
<!-- impeccable:product-schema 1 -->

## Platform
adaptive

## Users
Propietarios y personal de una tienda/restaurante que gestionan pedidos y catálogo desde el teléfono. Evidencia: app Ionic `../store` y solicitud de migración completa.

## Product Purpose
Migrar la app de tienda a Flutter nativo, manteniendo funciones y contratos del backend y la organización MVC de las apps `../delivery` y `../user`.

## Capabilities and Constraints
Android e iOS únicamente, confirmado por el titular. Configuración mediante `.env`. Mantener separados models, views, controllers, services y config. Sesión Bearer en almacenamiento seguro, sin persistir contraseñas, tarjetas ni claves privadas del backend. Operaciones y precios confirmados por el servidor; pruebas con datos ficticios, sin pagos ni pedidos reales.

## Brand Commitments
Reutilizar la identidad D’todo! y los recursos de las apps hermanas, identificando explícitamente el rol Tienda. Español, mensajes concretos y estados vacíos/errores recuperables.

## Evidence on Hand
Ionic `../store/src/app`, API `../../New web/admin/local/routes/store_api.php`, controladores y modelos del backend local, recursos gráficos y sistema visual de `../delivery`.
