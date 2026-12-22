-- Pasa la base 0.1 (versión 1) a la versión 2 sin perder datos.
-- Orden, dentro de una sola transacción: PREPARAR, esquema.sql y luego COPIAR.
-- La versión 1 solo manejaba pesos. Los nombres de categorías y grupos pasan a los catálogos.

-- PREPARAR
DROP INDEX mov_fecha;
ALTER TABLE mov RENAME TO mov_v1;
ALTER TABLE det RENAME TO det_v1;
ALTER TABLE regla RENAME TO regla_v1;

-- COPIAR
INSERT INTO grupo (id, nombre)
SELECT 'g:' || grupo, grupo FROM (
  SELECT grupo FROM mov_v1 UNION SELECT grupo FROM det_v1 UNION SELECT grupo FROM regla_v1
) WHERE grupo <> '';

INSERT INTO categoria (id, nombre, ingreso)
SELECT 'c' || ingreso || ':' || categoria, categoria, ingreso FROM (
  SELECT categoria, ingreso FROM mov_v1
  UNION SELECT categoria, tipo = 'INGRESO' FROM det_v1 WHERE categoria <> ''
);
-- Una regla cuya categoría nunca se usó se toma como gasto.
INSERT INTO categoria (id, nombre, ingreso)
SELECT DISTINCT 'c0:' || categoria, categoria, 0 FROM regla_v1
WHERE categoria <> '' AND categoria NOT IN (SELECT nombre FROM categoria);

INSERT INTO mov (id, fecha, concepto, ingreso, categoria_id, grupo_id, moneda, centavos, notas, sync, rev, error)
SELECT id, fecha, concepto, ingreso, 'c' || ingreso || ':' || categoria, CASE WHEN grupo <> '' THEN 'g:' || grupo END,
  'MXN', centavos, notas, sync, rev, error
FROM mov_v1 ORDER BY rowid;

-- La versión 1 no guardaba el motivo ni el movimiento creado: quedan sin motivo y sin enlace.
INSERT INTO aviso (id, clave, app, texto, momento, tipo, moneda, centavos, lugar, categoria_id, grupo_id, duda, estado, motivo, decidido)
SELECT id, COALESCE(clave, 'v1:' || id), app, texto, momento, lower(tipo), CASE dolares WHEN 1 THEN 'USD' ELSE 'MXN' END, centavos, lugar,
  CASE WHEN categoria <> '' THEN 'c' || (tipo = 'INGRESO') || ':' || categoria END,
  CASE WHEN grupo <> '' THEN 'g:' || grupo END, aviso,
  CASE estado WHEN 'aprobado' THEN 'registrado' WHEN 'ignorado' THEN 'descartado' WHEN 'sin_leer' THEN 'no_entendido' ELSE 'pendiente' END,
  CASE estado WHEN 'ignorado' THEN 'sin_motivo' END,
  CASE WHEN estado IN ('aprobado', 'ignorado') THEN momento END
FROM det_v1;

INSERT INTO regla (lugar, concepto, categoria_id, grupo_id)
SELECT lugar, COALESCE(concepto, lugar),
  (SELECT id FROM categoria WHERE nombre = r.categoria ORDER BY ingreso LIMIT 1),
  CASE WHEN grupo <> '' THEN 'g:' || grupo END
FROM regla_v1 r WHERE lugar IS NOT NULL AND categoria <> '';

DROP TABLE mov_v1;
DROP TABLE det_v1;
DROP TABLE regla_v1;
