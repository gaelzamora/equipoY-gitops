-- AcaSneakers · esquema y datos de ejemplo.
-- PostgreSQL lo ejecuta UNA sola vez: cuando el volumen de datos está vacío
-- (/docker-entrypoint-initdb.d). Al borrar el pod los datos siguen en el PVC y
-- este script no se vuelve a correr.
--
-- Una sola base con tablas por dominio:
--   svc-catalogo   -> productos
--   svc-inventario -> inventario (stock por talla)
--   svc-carrito    -> carritos, carrito_items, pedidos, pedido_items

CREATE TABLE productos (
    id          serial PRIMARY KEY,
    sku         text UNIQUE NOT NULL,
    nombre      text NOT NULL,
    marca       text NOT NULL,
    color       text NOT NULL,
    color_hex   text NOT NULL,
    precio      numeric(10, 2) NOT NULL CHECK (precio > 0),
    descripcion text NOT NULL DEFAULT ''
);

CREATE TABLE inventario (
    producto_id int  NOT NULL REFERENCES productos (id),
    talla       text NOT NULL,
    stock       int  NOT NULL CHECK (stock >= 0),
    PRIMARY KEY (producto_id, talla)
);

CREATE TABLE carritos (
    id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    estado         text NOT NULL DEFAULT 'abierto' CHECK (estado IN ('abierto', 'convertido', 'abandonado')),
    creado_en      timestamptz NOT NULL DEFAULT now(),
    actualizado_en timestamptz NOT NULL DEFAULT now(),
    cerrado_en     timestamptz
);
CREATE INDEX carritos_abiertos_idx ON carritos (estado, actualizado_en);
CREATE INDEX carritos_cerrados_idx ON carritos (cerrado_en);

CREATE TABLE carrito_items (
    id              serial PRIMARY KEY,
    carrito_id      uuid NOT NULL REFERENCES carritos (id) ON DELETE CASCADE,
    producto_id     int  NOT NULL REFERENCES productos (id),
    nombre          text NOT NULL,
    talla           text NOT NULL,
    cantidad        int  NOT NULL CHECK (cantidad BETWEEN 1 AND 10),
    precio_unitario numeric(10, 2) NOT NULL,
    UNIQUE (carrito_id, producto_id, talla)
);

CREATE TABLE pedidos (
    id             serial PRIMARY KEY,
    carrito_id     uuid UNIQUE NOT NULL REFERENCES carritos (id),
    cliente_nombre text NOT NULL,
    cliente_email  text NOT NULL,
    total          numeric(10, 2) NOT NULL,
    creado_en      timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE pedido_items (
    id              serial PRIMARY KEY,
    pedido_id       int  NOT NULL REFERENCES pedidos (id) ON DELETE CASCADE,
    producto_id     int  NOT NULL REFERENCES productos (id),
    nombre          text NOT NULL,
    talla           text NOT NULL,
    cantidad        int  NOT NULL,
    precio_unitario numeric(10, 2) NOT NULL
);

-- 22 modelos de ejemplo (precios en MXN)
INSERT INTO productos (sku, nombre, marca, color, color_hex, precio, descripcion) VALUES
('AS-NIK-AF1',  'Air Force 1 ''07',         'Nike',        'Blanco',           '#f5f5f5', 2299, 'El clásico de cancha de 1982, en piel blanca.'),
('AS-NIK-AM90', 'Air Max 90',               'Nike',        'Gris lobo',        '#9ca3af', 3299, 'Cámara de aire visible y suela waffle.'),
('AS-NIK-DNK',  'Dunk Low Panda',           'Nike',        'Negro / blanco',   '#1f2937', 2599, 'El bicolor más pedido de la temporada.'),
('AS-NIK-PEG',  'Pegasus 41',               'Nike',        'Azul',             '#2563eb', 2899, 'Tenis de running para entrenar diario.'),
('AS-JOR-AJ1',  'Air Jordan 1 Mid',         'Jordan',      'Rojo Chicago',     '#dc2626', 3599, 'Silueta de bota media con el Wings logo.'),
('AS-JOR-AJ4',  'Air Jordan 4 Retro',       'Jordan',      'Military Black',   '#d1d5db', 4999, 'Mallas laterales y soporte de talón icónico.'),
('AS-ADI-SAM',  'Samba OG',                 'Adidas',      'Blanco / verde',   '#e8e4da', 2199, 'Nació para fútbol de salón; hoy es básico urbano.'),
('AS-ADI-GAZ',  'Gazelle',                  'Adidas',      'Azul rey',         '#1d4ed8', 2099, 'Gamuza suave y tres franjas en contraste.'),
('AS-ADI-SST',  'Superstar',                'Adidas',      'Blanco / negro',   '#fafafa', 1999, 'Puntera de concha desde 1969.'),
('AS-ADI-UBL',  'Ultraboost Light',         'Adidas',      'Negro',            '#111827', 3999, 'Amortiguación Boost más ligera.'),
('AS-NB-550',   '550',                      'New Balance', 'Blanco / verde',   '#d1fae5', 2799, 'Básquetbol retro de los noventa.'),
('AS-NB-574',   '574',                      'New Balance', 'Gris',             '#9ca3af', 2299, 'El más versátil de la marca.'),
('AS-NB-9060',  '9060',                     'New Balance', 'Beige',            '#d6c7a1', 3899, 'Suela robusta inspirada en la serie 99X.'),
('AS-PUM-SUE',  'Suede Classic',            'Puma',        'Rojo',             '#b91c1c', 1599, 'Gamuza clásica desde 1968.'),
('AS-PUM-PAL',  'Palermo',                  'Puma',        'Verde',            '#15803d', 1899, 'Terrace style de los ochenta.'),
('AS-VAN-OSK',  'Old Skool',                'Vans',        'Negro',            '#111111', 1499, 'La raya lateral original de skate.'),
('AS-VAN-SK8',  'Sk8-Hi',                   'Vans',        'Blanco / negro',   '#f3f4f6', 1699, 'Bota alta con tobillo acolchado.'),
('AS-CON-CHK',  'Chuck Taylor All Star Hi', 'Converse',    'Negro',            '#1f2937', 1299, 'Lona y goma, sin fecha de caducidad.'),
('AS-ASI-K14',  'Gel-Kayano 14',            'Asics',       'Plata',            '#cbd5e1', 3499, 'Running dosmilero con gel en talón.'),
('AS-ASI-1130', 'Gel-1130',                 'Asics',       'Blanco / azul',    '#e2e8f0', 2499, 'Diseño 2008 con malla transpirable.'),
('AS-ON-CL5',   'Cloud 5',                  'On',          'Gris',             '#6b7280', 3299, 'Suela CloudTec para el día a día.'),
('AS-REE-CLC',  'Club C 85',                'Reebok',      'Crema',            '#f5f0dc', 1799, 'Tenis de cancha minimalista.');

-- Stock por talla MX. Determinista (no aleatorio) para que la demo sea repetible;
-- algunas tallas quedan en 0 y aparecen como agotadas.
INSERT INTO inventario (producto_id, talla, stock)
SELECT p.id, t.talla, abs(hashtext(p.sku || t.talla)) % 9
FROM productos p
CROSS JOIN (VALUES ('24'), ('25'), ('26'), ('26.5'), ('27'), ('28'), ('29')) AS t (talla);
