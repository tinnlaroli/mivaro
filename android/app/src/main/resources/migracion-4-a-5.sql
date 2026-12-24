-- La versión 5 deja administrar categorías y grupos, y elegir el dibujo de cada tarjeta.
ALTER TABLE cuenta ADD COLUMN diseno TEXT NOT NULL DEFAULT 'monedas';
CREATE TABLE pista (
  nombre       TEXT PRIMARY KEY NOT NULL,
  categoria_id TEXT NOT NULL REFERENCES categoria(id) ON DELETE CASCADE
);
ALTER TABLE quitado RENAME TO quitado_4;
CREATE TABLE quitado (
  id   TEXT PRIMARY KEY NOT NULL,
  tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase', 'limite', 'categoria', 'grupo'))
);
INSERT INTO quitado (id, tipo) SELECT id, tipo FROM quitado_4;
DROP TABLE quitado_4;
