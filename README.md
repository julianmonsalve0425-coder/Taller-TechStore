# Taller TechStore - Base de Datos en MySQL

Base de datos relacional diseñada en MySQL 8.0+ para gestionar las ventas, productos, clientes e inventario de la tienda TechStore.

## Archivos

- `tallerSQL_TechStore.sql`: script completo con la estructura, carga de datos y consultas solicitadas.

## Estructura del script

1. **DDL (Definición de datos):** creación de la base de datos `techstore` con codificación `utf8mb4`, creación de las tablas (`categoria`, `cliente`, `producto`, `pedido`, `detalle_pedido`), llaves primarias y foráneas, restricciones (`CHECK`, `DEFAULT`, `ENUM`), modificación con `ALTER TABLE` y creación de índices.
2. **DML (Manipulación de datos):** inserción de registros iniciales, actualización de estado de pedidos, descuento de stock mediante subconsulta y eliminación de registro de prueba.
3. **DQL (Consultas):** consultas con diferentes tipos de `JOIN`, subconsultas (`WHERE`, `IN`, `FROM`, `SELECT`, correlacionada y `HAVING`), análisis de índices con `EXPLAIN`, búsqueda de texto completo (`MATCH ... AGAINST`) y manejo de vistas (`CREATE`, `ALTER`, `SHOW`, `DROP`).

## Ejecución

1. Abrir el archivo `.sql` en MySQL Workbench o ejecutarlo desde la consola de MySQL.
2. Correr el script completo de inicio a fin. Al incluir `DROP DATABASE IF EXISTS techstore;`, puede ejecutarse varias veces sin generar conflictos.

## Requisitos

- MySQL 8.0 o superior.