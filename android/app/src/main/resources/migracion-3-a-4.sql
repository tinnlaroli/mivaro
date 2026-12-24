-- La versión 4 copia a la hoja las tarjetas, los pases y los límites.
CREATE TABLE IF NOT EXISTS quitado (
  id   TEXT PRIMARY KEY NOT NULL,
  tipo TEXT NOT NULL CHECK (tipo IN ('cuenta', 'pase', 'limite'))
);
-- La hoja todavía no sabe con qué tarjeta se pagó cada movimiento.
UPDATE mov SET sync = 1, rev = rev + 1 WHERE cuenta_id IS NOT NULL AND sync = 0;
-- El mismo límite debe llamarse igual en todos los teléfonos.
UPDATE limite SET id = 'limite:' || moneda || ':' || (SELECT nombre FROM categoria WHERE id = limite.categoria_id);
