-- La versión 8 usa metas y pagos fijos, y los copia a la hoja.
ALTER TABLE meta ADD COLUMN color TEXT NOT NULL DEFAULT 'mostaza';
CREATE INDEX aporte_cuenta ON aporte(cuenta_id);
ALTER TABLE quitado RENAME TO quitado_7;
CREATE TABLE quitado (
  id   TEXT PRIMARY KEY NOT NULL,
  tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase', 'corte', 'limite', 'categoria', 'grupo', 'activo', 'operacion',
    'meta', 'aporte', 'fijo'))
);
INSERT INTO quitado (id, tipo) SELECT id, tipo FROM quitado_7;
DROP TABLE quitado_7;
