-- La versión 6 trae las inversiones a las pantallas y sube un solo cambio al renombrar una categoría.
CREATE TABLE antes (
  tipo   TEXT NOT NULL CHECK (tipo IN ('ingreso', 'egreso', 'grupo')),
  nombre TEXT NOT NULL,
  id     TEXT NOT NULL,
  PRIMARY KEY (tipo, nombre)
);
ALTER TABLE quitado RENAME TO quitado_5;
CREATE TABLE quitado (
  id   TEXT PRIMARY KEY NOT NULL,
  tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase', 'limite', 'categoria', 'grupo', 'activo', 'operacion'))
);
INSERT INTO quitado (id, tipo) SELECT id, tipo FROM quitado_5;
DROP TABLE quitado_5;
-- Una operación ya puede ir sin cuenta. Las vistas que la usan se quitan antes y se vuelven a crear.
DROP VIEW saldo_cuenta;
DROP VIEW posicion;
CREATE TABLE operacion_6 (
  id        TEXT PRIMARY KEY NOT NULL,
  fecha     TEXT NOT NULL,
  cuenta_id TEXT,
  activo_id TEXT NOT NULL REFERENCES activo(id),
  tipo      TEXT NOT NULL CHECK (tipo IN ('compra', 'venta', 'dividendo', 'entrada', 'salida')),
  cantidad  INTEGER NOT NULL CHECK (cantidad >= 0),
  moneda    TEXT NOT NULL,
  centavos  INTEGER NOT NULL CHECK (centavos >= 0),
  comision  INTEGER NOT NULL DEFAULT 0 CHECK (comision >= 0),
  nota      TEXT NOT NULL DEFAULT '',
  sync      INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev       INTEGER NOT NULL DEFAULT 0,
  error     TEXT NOT NULL DEFAULT '',
  FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda),
  CHECK ((tipo = 'dividendo') = (cantidad = 0)),
  CHECK (tipo IN ('entrada', 'salida') OR centavos > 0)
);
INSERT INTO operacion_6 (id, fecha, cuenta_id, activo_id, tipo, cantidad, moneda, centavos, comision, nota, sync, rev, error)
  SELECT id, fecha, cuenta_id, activo_id, tipo, cantidad, moneda, centavos, comision, nota, sync, rev, error FROM operacion;
DROP TABLE operacion;
ALTER TABLE operacion_6 RENAME TO operacion;
CREATE INDEX operacion_por ON operacion(cuenta_id, activo_id, fecha);
CREATE VIEW saldo_cuenta AS
SELECT cuenta_id, moneda, SUM(centavos) AS centavos
FROM (
  SELECT cuenta_id, moneda, CASE ingreso WHEN 1 THEN centavos ELSE -centavos END AS centavos FROM mov WHERE sync <> 2
  UNION ALL SELECT de, moneda_sale, -sale FROM pase WHERE sync <> 2
  UNION ALL SELECT a, moneda_llega, llega FROM pase WHERE sync <> 2
  UNION ALL SELECT cuenta_id, moneda, CASE tipo WHEN 'compra' THEN -centavos ELSE centavos END
            FROM operacion WHERE sync <> 2 AND tipo IN ('compra', 'venta', 'dividendo')
  UNION ALL SELECT id, moneda, 0 FROM cuenta WHERE sync <> 2
)
GROUP BY cuenta_id, moneda;
CREATE VIEW posicion AS
SELECT o.cuenta_id, o.activo_id, a.moneda,
  SUM(CASE WHEN o.tipo IN ('compra', 'entrada') THEN o.cantidad WHEN o.tipo IN ('venta', 'salida') THEN -o.cantidad ELSE 0 END) AS cantidad,
  (SELECT valor FROM precio p WHERE p.activo_id = o.activo_id ORDER BY fecha DESC LIMIT 1) AS precio,
  (SELECT MAX(fecha) FROM precio p WHERE p.activo_id = o.activo_id) AS fecha_precio
FROM operacion o JOIN activo a ON a.id = o.activo_id
WHERE o.sync <> 2
GROUP BY o.cuenta_id, o.activo_id, a.moneda;
