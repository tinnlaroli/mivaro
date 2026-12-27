-- La versión 7 copia los cortes a la hoja: también hay que poder avisarle que se quitaron.
ALTER TABLE quitado RENAME TO quitado_6;
CREATE TABLE quitado (
  id   TEXT PRIMARY KEY NOT NULL,
  tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase', 'corte', 'limite', 'categoria', 'grupo', 'activo', 'operacion'))
);
INSERT INTO quitado (id, tipo) SELECT id, tipo FROM quitado_6;
DROP TABLE quitado_6;
