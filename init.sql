-- ============================================================
-- init.sql - tienda_perritos
-- Se ejecuta automáticamente la PRIMERA vez que el contenedor
-- arranca con un volumen /var/lib/mysql vacío.
-- ============================================================

-- La base de datos ya fue creada por la imagen oficial mysql
-- usando la env var MYSQL_DATABASE. No se redefine aquí.

USE tienda_perritos;

-- ---------------------------------------------------------------
-- Tabla principal
-- ---------------------------------------------------------------
CREATE TABLE IF NOT EXISTS productos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    descripcion VARCHAR(255),
    precio DECIMAL(10,2) NOT NULL,
    stock INT NOT NULL
);

-- ---------------------------------------------------------------
-- Datos de prueba
-- ---------------------------------------------------------------
INSERT INTO productos (nombre, descripcion, precio, stock) VALUES
('Alimento Cachorro Premium', 'Sabor a pollo, razas pequenas', 19990, 15),
('Alimento Adulto Light',     'Control de peso, razas medianas', 17990, 8),
('Snacks Dentales',           'Ayuda a la limpieza dental', 5990, 30),
('Alimento Adulto Pedigree',  'Sabor carne', 15990, 40),
('Bravery pollo Adulto raza pequena', 'Sabor a pollo', 25990, 20);

-- ---------------------------------------------------------------
-- Usuario de aplicación con privilegios limitados sobre tienda_perritos.
-- El usuario MYSQL_USER definido en docker run se crea automáticamente
-- por la imagen oficial, pero le otorgamos explícitamente los grants
-- que necesita el backend (CRUD sobre la tabla productos).
-- El backend NO debe conectarse como root.
-- ---------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE ON tienda_perritos.* TO 'alumno'@'%';
FLUSH PRIVILEGES;
