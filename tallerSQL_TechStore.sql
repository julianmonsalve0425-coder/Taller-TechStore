-- Parte A: DDL Definicion de la estructura

-- A1. Creación de la base de datos garantizando idempotencia (re-ejecución limpia)
DROP DATABASE IF EXISTS techstore;
CREATE DATABASE techstore 
    CHARACTER SET utf8mb4 
    COLLATE utf8mb4_unicode_ci;

USE techstore;

-- A2. Creación de las tablas respetando el orden de integridad referencial

-- Tabla categoria: almacena las líneas de productos sin duplicados
CREATE TABLE categoria (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL UNIQUE
);

-- Tabla cliente: almacena los datos de compradores (telefono se agregará en A3)
CREATE TABLE cliente (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    ciudad VARCHAR(100) NOT NULL,
    fecha_registro DATE DEFAULT (CURRENT_DATE)
);

-- Tabla producto: catalogo con validación de precio positivo y FK opcional a categoria
CREATE TABLE producto (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(150) NOT NULL,
    descripcion TEXT,
    precio DECIMAL(10, 2) NOT NULL CHECK (precio > 0),
    stock INT NOT NULL DEFAULT 0,
    id_categoria INT NULL,
    CONSTRAINT fk_producto_categoria 
        FOREIGN KEY (id_categoria) REFERENCES categoria(id)
        ON DELETE SET NULL
);

-- Tabla pedido: cabecera de cada compra vinculada obligatoriamente a un cliente
CREATE TABLE pedido (
    id INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    fecha DATE NOT NULL,
    estado ENUM('PENDIENTE', 'ENVIADO', 'ENTREGADO', 'CANCELADO') NOT NULL DEFAULT 'PENDIENTE',
    CONSTRAINT fk_pedido_cliente 
        FOREIGN KEY (id_cliente) REFERENCES cliente(id)
);

-- Tabla detalle_pedido: tabla intermedia (N:M) con PK compuesta y borrado en cascada
CREATE TABLE detalle_pedido (
    id_pedido INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL CHECK (cantidad > 0),
    precio_unitario DECIMAL(10, 2) NOT NULL,
    PRIMARY KEY (id_pedido, id_producto),
    CONSTRAINT fk_detalle_pedido 
        FOREIGN KEY (id_pedido) REFERENCES pedido(id)
        ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto 
        FOREIGN KEY (id_producto) REFERENCES producto(id)
);

-- A3. Modificación estructural: agregar columna telefono después de email
ALTER TABLE cliente 
    ADD COLUMN telefono VARCHAR(20) NULL AFTER email;

-- A4. Creación de índices y justificación de uso

-- Índice simple: acelera los filtros WHERE y agrupaciones por ciudad en clientes
CREATE INDEX idx_cliente_ciudad ON cliente(ciudad);

-- Índice único: garantiza a nivel de índice que no existan correos duplicados y agiliza búsquedas por email
CREATE UNIQUE INDEX idx_cliente_email ON cliente(email);

-- Índice compuesto: optimiza consultas que filtran primero por rango de fechas y luego por estado
CREATE INDEX idx_pedido_fecha_estado ON pedido(fecha, estado);

-- Índice de texto completo: permite búsquedas rápidas por palabras clave dentro de descripciones largas
CREATE FULLTEXT INDEX idx_producto_descripcion ON producto(descripcion);

-- A5. Pregunta teórica: ¿Por qué no conviene crear un índice solo sobre pedido.estado?
/*
RESPUESTA A5:
No conviene indexar únicamente la columna 'estado' porque tiene muy baja cardinalidad 
(solo admite 4 valores posibles: PENDIENTE, ENVIADO, ENTREGADO, CANCELADO). 
Cuando un índice tiene pocos valores distintos que se repiten en gran porcentaje de las filas, 
el optimizador de MySQL suele descartarlo y hacer un escaneo completo de la tabla (Full Table Scan), 
ya que resulta más costoso leer el índice y luego ir a buscar cada fila en disco que leer 
la tabla directamente. Además, el índice ocuparía espacio innecesario y ralentizaría los INSERT y UPDATE.
*/


-- PARTE B: DML (MANIPULACIÓN DE DATOS)
-- B1. Inserción de datos iniciales respetando el orden de llaves foráneas

-- 1. Categorías (id 1 a 4)
INSERT INTO categoria (nombre) VALUES 
    ('Portátiles'),
    ('Celulares'),
    ('Accesorios'),
    ('Drones');

-- 2. Clientes (id 1 a 5; se usa NULL donde no hay teléfono registrado)
INSERT INTO cliente (nombre, email, telefono, ciudad, fecha_registro) VALUES 
    ('Ana Gómez', 'ana@mail.com', '3001112233', 'Bucaramanga', '2026-01-10'),
    ('Luis Pérez', 'luis@mail.com', '3104445566', 'Bogotá', '2026-02-05'),
    ('María Rojas', 'maria@mail.com', NULL, 'Bucaramanga', '2026-03-12'),
    ('Carlos Díaz', 'carlos@mail.com', '3157778899', 'Medellín', '2026-04-20'),
    ('Sofía Torres', 'sofia@mail.com', NULL, 'Bogotá', '2026-05-02');

-- 3. Productos (id 1 a 7; el Cable HDMI queda sin categoría asignada -> NULL)
INSERT INTO producto (nombre, descripcion, precio, stock, id_categoria) VALUES 
    ('Laptop Lenovo IdeaPad', 'Portátil liviano para estudiantes con 16GB RAM', 2800000.00, 10, 1),
    ('MacBook Air M3', 'Portátil Apple ultradelgado con gran batería', 5900000.00, 5, 1),
    ('Samsung Galaxy A55', 'Celular gama media con cámara de 50MP', 1600000.00, 20, 2),
    ('iPhone 15', 'Celular Apple con cámara avanzada', 4200000.00, 8, 2),
    ('Mouse inalámbrico', 'Mouse ergonómico inalámbrico recargable', 85000.00, 50, 3),
    ('Teclado mecánico', 'Teclado mecánico RGB para programadores', 320000.00, 15, 3),
    ('Cable HDMI 2m', 'Cable HDMI de alta velocidad 4K', 25000.00, 100, NULL);

-- 4. Pedidos (id 1 a 6)
INSERT INTO pedido (id_cliente, fecha, estado) VALUES 
    (1, '2026-06-01', 'ENTREGADO'),
    (2, '2026-06-03', 'ENTREGADO'),
    (1, '2026-07-15', 'ENVIADO'),
    (3, '2026-08-20', 'PENDIENTE'),
    (4, '2026-09-10', 'CANCELADO'),
    (2, '2026-10-05', 'PENDIENTE');

-- 5. Detalle de pedidos (relaciona cada pedido con los productos y cantidades compradas)
INSERT INTO detalle_pedido (id_pedido, id_producto, cantidad, precio_unitario) VALUES 
    -- Pedido 1 (Ana): Laptop Lenovo x1 + Mouse x2
    (1, 1, 1, 2800000.00),
    (1, 5, 2, 85000.00),
    -- Pedido 2 (Luis): Samsung A55 x1 + Cable HDMI x3
    (2, 3, 1, 1600000.00),
    (2, 7, 3, 25000.00),
    -- Pedido 3 (Ana): iPhone 15 x1
    (3, 4, 1, 4200000.00),
    -- Pedido 4 (María): Mouse x1 + Cable HDMI x1
    (4, 5, 1, 85000.00),
    (4, 7, 1, 25000.00),
    -- Pedido 5 (Carlos - CANCELADO): MacBook Air M3 x1
    (5, 2, 1, 5900000.00),
    -- Pedido 6 (Luis): Samsung A55 x2 + Mouse x1
    (6, 3, 2, 1600000.00),
    (6, 5, 1, 85000.00);

-- B2. UPDATE: actualizar el estado del pedido 4 a ENVIADO
UPDATE pedido 
SET estado = 'ENVIADO' 
WHERE id = 4;

-- B3. UPDATE con subconsulta: descontar del stock las unidades vendidas en pedidos no cancelados
-- Se usa COALESCE(..., 0) para que los productos sin ventas válidas resten 0 y no queden en NULL
-- Se agrega WHERE p.id > 0 para cumplir con el modo seguro (SQL_SAFE_UPDATES) de MySQL Workbench
UPDATE producto p
SET p.stock = p.stock - COALESCE((
    SELECT SUM(dp.cantidad)
    FROM detalle_pedido dp
    INNER JOIN pedido pe ON dp.id_pedido = pe.id
    WHERE dp.id_producto = p.id 
      AND pe.estado <> 'CANCELADO'
), 0)
WHERE p.id > 0;

-- B4. DELETE seguro: insertar cliente de prueba y eliminarlo filtrando por su email único
INSERT INTO cliente (nombre, email, ciudad) 
VALUES ('Cliente Prueba', 'test@mail.com', 'Cali');

DELETE FROM cliente 
WHERE email = 'test@mail.com';


-- PARTE C: DQL (CONSULTAS, ÍNDICES Y VISTAS)
-- SECCIÓN 1: JOINS (C1 - C6)

-- C1. INNER JOIN: Productos con el nombre de su categoría y precio
-- Se usa INNER JOIN para traer únicamente productos que tengan una categoría asignada.
/*
RESPUESTA C1:
El Cable HDMI 2m no aparece porque su columna id_categoria es NULL. 
El INNER JOIN exige que exista una coincidencia exacta entre la llave foránea 
(producto.id_categoria) y la llave primaria (categoria.id); al ser NULL, 
no hay coincidencia y se excluye del resultado (devolviendo 6 filas).
*/
SELECT 
    p.nombre AS producto,
    c.nombre AS categoria,
    p.precio
FROM producto p
INNER JOIN categoria c ON p.id_categoria = c.id;

-- C2. LEFT JOIN: Todos los clientes con sus pedidos (incluso los que nunca han comprado)
-- Se usa LEFT JOIN poniendo a 'cliente' a la izquierda para conservar el 100% de los clientes
-- aunque no tengan registros asociados en la tabla 'pedido' (devuelve 7 filas).
SELECT 
    c.id AS id_cliente,
    c.nombre AS cliente,
    pe.id AS id_pedido,
    pe.fecha AS fecha_pedido
FROM cliente c
LEFT JOIN pedido pe ON c.id = pe.id_cliente;

-- C3. LEFT JOIN + IS NULL: Clientes que nunca han hecho un pedido
-- Se usa LEFT JOIN combinado con WHERE pe.id IS NULL (anti-join) para aislar
-- únicamente a los clientes sin coincidencias en la tabla de pedidos (Sofía Torres).
SELECT 
    c.id,
    c.nombre,
    c.email,
    c.ciudad
FROM cliente c
LEFT JOIN pedido pe ON c.id = pe.id_cliente
WHERE pe.id IS NULL;

-- C4. RIGHT JOIN: Todas las categorías con sus productos (incluso categorías vacías)
-- Se usa RIGHT JOIN poniendo a 'categoria' a la derecha para garantizar que salgan 
-- todas las categorías registradas, incluso 'Drones' que aún no tiene productos (7 filas).
SELECT 
    c.nombre AS categoria,
    p.nombre AS producto,
    p.precio
FROM producto p
RIGHT JOIN categoria c ON p.id_categoria = c.id;

-- C5. FULL OUTER JOIN (simulado con UNION): Todos los productos y todas las categorías
-- Como MySQL no tiene sintaxis FULL OUTER JOIN nativa, se simula uniendo un LEFT JOIN 
-- (para incluir productos sin categoría como Cable HDMI) con un RIGHT JOIN 
-- (para incluir categorías sin productos como Drones) mediante UNION (8 filas).
SELECT 
    p.nombre AS producto,
    c.nombre AS categoria
FROM producto p
LEFT JOIN categoria c ON p.id_categoria = c.id
UNION
SELECT 
    p.nombre AS producto,
    c.nombre AS categoria
FROM producto p
RIGHT JOIN categoria c ON p.id_categoria = c.id;

-- C6. JOIN de 4 tablas: Detalle completo de cada pedido con cliente, producto y subtotal
-- Se encadenan tres INNER JOIN para consolidar la información transaccional completa
-- de cada línea de venta junto con el comprador y el artículo adquirido.
SELECT 
    pe.id AS id_pedido,
    pe.fecha,
    pe.estado,
    c.nombre AS cliente,
    p.nombre AS producto,
    dp.cantidad,
    dp.precio_unitario,
    (dp.cantidad * dp.precio_unitario) AS subtotal
FROM pedido pe
INNER JOIN cliente c ON pe.id_cliente = c.id
INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
INNER JOIN producto p ON dp.id_producto = p.id
ORDER BY pe.id, p.nombre;


-- SECCIÓN 2: SUBCONSULTAS (C7 - C13)

-- C7. Subconsulta en WHERE: Productos con precio superior al promedio general del catálogo
-- Se usa una subconsulta escalar en el WHERE porque el promedio global de precios 
-- es un valor único de referencia contra el cual se compara cada producto.
SELECT 
    nombre,
    precio
FROM producto
WHERE precio > (
    SELECT AVG(precio) 
    FROM producto
);

-- C8. Subconsulta con IN: Clientes que han comprado al menos un producto de 'Celulares'
-- Se usa IN para verificar pertenencia dentro de la lista de IDs de clientes 
-- que tienen detalles de pedido asociados a la categoría 'Celulares'.
SELECT 
    id,
    nombre,
    email,
    ciudad
FROM cliente
WHERE id IN (
    SELECT DISTINCT pe.id_cliente
    FROM pedido pe
    INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
    INNER JOIN producto p ON dp.id_producto = p.id
    INNER JOIN categoria c ON p.id_categoria = c.id
    WHERE c.nombre = 'Celulares'
);

-- C9. Subconsulta en FROM (tabla derivada): Valor promedio de un pedido
-- Se usa una tabla derivada en el FROM porque primero es necesario agrupar por pedido 
-- para sumar el valor total de cada uno, y sobre ese resultado agregado aplicar AVG().
SELECT 
    ROUND(AVG(totales.total_pedido), 2) AS promedio_valor_pedido
FROM (
    SELECT 
        id_pedido,
        SUM(cantidad * precio_unitario) AS total_pedido
    FROM detalle_pedido
    GROUP BY id_pedido
) AS totales;

-- C10. Subconsulta en SELECT: Nombre de cada cliente y su cantidad total de pedidos
-- Se usa una subconsulta correlacionada en el SELECT para contar los pedidos 
-- de cada cliente sin necesidad de agrupar la consulta externa (devuelve 0 si no tiene).
SELECT 
    c.nombre AS cliente,
    (
        SELECT COUNT(*) 
        FROM pedido pe 
        WHERE pe.id_cliente = c.id
    ) AS total_pedidos
FROM cliente c;

-- C11. Subconsulta correlacionada: Productos más caros que el promedio de su propia categoría
-- Se usa una subconsulta correlacionada en el WHERE porque el promedio cambia dinámicamente 
-- según el id_categoria de cada fila evaluada en la consulta externa.
SELECT 
    p1.nombre AS producto,
    p1.precio,
    c.nombre AS categoria
FROM producto p1
INNER JOIN categoria c ON p1.id_categoria = c.id
WHERE p1.precio > (
    SELECT AVG(p2.precio)
    FROM producto p2
    WHERE p2.id_categoria = p1.id_categoria
);

-- C12. Subconsulta en HAVING: Clientes cuyo total comprado supera el promedio de compra por cliente
-- Se usa HAVING porque el filtro aplica sobre una función de agregación (SUM) agrupada por cliente,
-- comparándola contra el promedio general de gasto de todos los clientes registrados.
SELECT 
    c.nombre AS cliente,
    COALESCE(SUM(dp.cantidad * dp.precio_unitario), 0) AS total_comprado
FROM cliente c
LEFT JOIN pedido pe ON c.id = pe.id_cliente
LEFT JOIN detalle_pedido dp ON pe.id = dp.id_pedido
GROUP BY c.id, c.nombre
HAVING total_comprado > (
    SELECT AVG(gasto_cliente)
    FROM (
        SELECT COALESCE(SUM(dp2.cantidad * dp2.precio_unitario), 0) AS gasto_cliente
        FROM cliente c2
        LEFT JOIN pedido pe2 ON c2.id = pe2.id_cliente
        LEFT JOIN detalle_pedido dp2 ON pe2.id = dp2.id_pedido
        GROUP BY c2.id
    ) AS resumen_clientes
);

-- C13. JOIN + subconsulta: Clientes que compraron el producto más barato del catálogo
-- Se combinan INNER JOIN para navegar desde cliente hasta producto y una subconsulta escalar 
-- con MIN(precio) en el WHERE para identificar dinámicamente el artículo de menor valor.
SELECT DISTINCT 
    c.nombre AS cliente,
    p.nombre AS producto_comprado,
    p.precio
FROM cliente c
INNER JOIN pedido pe ON c.id = pe.id_cliente
INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
INNER JOIN producto p ON dp.id_producto = p.id
WHERE p.precio = (
    SELECT MIN(precio) 
    FROM producto
);


-- SECCIÓN 3: ANÁLISIS DE ÍNDICES (C14 - C16)

-- C14. EXPLAIN en búsqueda de clientes de Bucaramanga
/*
RESPUESTA C14:
En la columna 'key' del plan de ejecución aparece el índice: idx_cliente_ciudad.
Esto confirma que el optimizador de MySQL utiliza el índice simple creado sobre 
la columna 'ciudad' para localizar directamente los registros de 'Bucaramanga' 
sin necesidad de recorrer toda la tabla.
*/
EXPLAIN 
SELECT * 
FROM cliente 
WHERE ciudad = 'Bucaramanga';

-- C15. EXPLAIN en consulta de pedidos por rango de fechas
/*
RESPUESTA C15:
¿Usa el índice compuesto? SÍ, en la columna 'key' aparece idx_pedido_fecha_estado (con type: range).
¿Por qué? Porque los índices compuestos en MySQL siguen la regla del prefijo más a la izquierda 
(leftmost prefix rule). Como el índice fue definido como (fecha, estado) y la consulta filtra 
por 'fecha' (la primera columna del índice), el motor puede aprovecharlo para hacer un escaneo 
por rango de fechas (2026-06-01 a 2026-07-31) aunque no se incluya 'estado' en el WHERE.
*/
EXPLAIN 
SELECT * 
FROM pedido 
WHERE fecha BETWEEN '2026-06-01' AND '2026-07-31';

-- C16. Búsqueda de texto completo con MATCH ... AGAINST
-- Se utiliza el índice FULLTEXT (idx_producto_descripcion) en modo lenguaje natural
-- para encontrar productos cuya descripción mencione la palabra 'portátil'.
SELECT 
    id,
    nombre,
    descripcion,
    precio
FROM producto
WHERE MATCH(descripcion) AGAINST('portátil' IN NATURAL LANGUAGE MODE);


-- SECCIÓN 4: VISTAS (C17 - C21)

-- C17. Vista vista_detalle_ventas: consolida pedidos, clientes, productos y categorías
-- Se usa LEFT JOIN en categoria junto con COALESCE para reemplazar los valores NULL por 'Sin categoría'.
CREATE VIEW vista_detalle_ventas AS
SELECT 
    pe.id AS id_pedido,
    pe.fecha,
    pe.estado,
    c.id AS id_cliente,
    c.nombre AS cliente,
    c.ciudad,
    p.nombre AS producto,
    COALESCE(cat.nombre, 'Sin categoría') AS categoria,
    dp.cantidad,
    (dp.cantidad * dp.precio_unitario) AS subtotal
FROM pedido pe
INNER JOIN cliente c ON pe.id_cliente = c.id
INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
INNER JOIN producto p ON dp.id_producto = p.id
LEFT JOIN categoria cat ON p.id_categoria = cat.id;

-- C18. Vista vista_clientes_publicos: expone únicamente datos no sensibles del cliente
/*
RESPUESTA C18 (Ventaja de seguridad):
Esta vista implementa el principio de mínimo privilegio y ocultamiento de datos sensibles (PII). 
Permite otorgar permisos de lectura (SELECT) sobre esta vista a reportes, analistas o aplicaciones 
externas para que consulten nombres y ubicaciones geográficas sin exponer datos privados de contacto 
como el correo electrónico o el número de teléfono, reduciendo el riesgo de filtración o spam.
*/
CREATE VIEW vista_clientes_publicos AS
SELECT 
    id,
    nombre,
    ciudad
FROM cliente;

-- C19. Vista vista_ventas_por_categoria: resumen de unidades e ingresos válidos por categoría
-- Construida sobre vista_detalle_ventas excluyendo los pedidos con estado 'CANCELADO'.
CREATE VIEW vista_ventas_por_categoria AS
SELECT 
    categoria,
    SUM(cantidad) AS unidades_vendidas,
    SUM(subtotal) AS total_vendido
FROM vista_detalle_ventas
WHERE estado <> 'CANCELADO'
GROUP BY categoria
ORDER BY total_vendido DESC;

-- C20. Consulta de las tres vistas y cruce entre vista_clientes_publicos y vista_detalle_ventas
SELECT * FROM vista_detalle_ventas;
SELECT * FROM vista_clientes_publicos;
SELECT * FROM vista_ventas_por_categoria;

-- Total vendido a cada cliente (0 si no tiene compras válidas)
-- La condición de estado <> 'CANCELADO' va en el ON del LEFT JOIN para conservar a clientes 
-- cuyas únicas compras fueron canceladas (Carlos Díaz) o que nunca compraron (Sofía Torres).
SELECT 
    vcp.id AS id_cliente,
    vcp.nombre AS cliente,
    vcp.ciudad,
    COALESCE(SUM(vdv.subtotal), 0) AS total_vendido
FROM vista_clientes_publicos vcp
LEFT JOIN vista_detalle_ventas vdv 
    ON vcp.id = vdv.id_cliente 
    AND vdv.estado <> 'CANCELADO'
GROUP BY vcp.id, vcp.nombre, vcp.ciudad
ORDER BY total_vendido DESC;

-- C21. Modificación de vista (ALTER VIEW), listado de vistas y limpieza final de objetos
ALTER VIEW vista_clientes_publicos AS
SELECT 
    id,
    nombre,
    COALESCE(telefono, 'No registra') AS telefono,
    ciudad
FROM cliente;

-- Verificación de la vista modificada y listado de vistas existentes en la base de datos
SELECT * FROM vista_clientes_publicos;
SHOW FULL TABLES WHERE Table_type = 'VIEW';

-- Eliminación de la vista vista_clientes_publicos y del índice idx_cliente_ciudad
DROP VIEW IF EXISTS vista_clientes_publicos;
DROP INDEX idx_cliente_ciudad ON cliente;