-- Base local, versión 2. Una base por libro (ver 3-base-de-datos.md).
-- Compatible con el SQLite de Android 8 (3.18): sin UPSERT, STRICT ni funciones de ventana.
-- Requiere PRAGMA foreign_keys = ON en cada conexión.
--
-- Dinero:    entero en la unidad menor de su moneda (centavos en MXN y USD, yenes en JPY).
-- Cantidad:  entero en cienmillonésimas (1 BTC = 100000000). Sirve para fracciones de acción y cripto.
-- Precios y tipos de cambio: REAL. Solo se usan para estimar, nunca para calcular un saldo.
-- Fechas: texto AAAA-MM-DD. Momentos: milisegundos.
-- sync: 0 = igual que la copia, 1 = por subir, 2 = por borrar en la copia.
-- rev:  sube con cada cambio local; evita marcar como subido algo que cambió durante el envío.
-- revisar: 1 = la creó la sincronización porque alguien escribió en la hoja un nombre desconocido.

-- ---------- Catálogos: se administran desde la app ----------

CREATE TABLE moneda (
  codigo    TEXT PRIMARY KEY NOT NULL,        -- ISO 4217
  nombre    TEXT NOT NULL,
  simbolo   TEXT NOT NULL,
  decimales INTEGER NOT NULL DEFAULT 2 CHECK (decimales BETWEEN 0 AND 4),
  activa    INTEGER NOT NULL DEFAULT 1 CHECK (activa IN (0, 1))
);

CREATE TABLE grupo (
  id      TEXT PRIMARY KEY NOT NULL,
  nombre  TEXT NOT NULL UNIQUE,               -- igual que en la hoja
  icono   TEXT NOT NULL DEFAULT '',
  orden   INTEGER NOT NULL DEFAULT 0,
  activo  INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1)),
  revisar INTEGER NOT NULL DEFAULT 0 CHECK (revisar IN (0, 1)),
  sync    INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev     INTEGER NOT NULL DEFAULT 0,
  error   TEXT NOT NULL DEFAULT ''
);

CREATE TABLE categoria (
  id       TEXT PRIMARY KEY NOT NULL,
  nombre   TEXT NOT NULL,                     -- igual que en la hoja
  ingreso  INTEGER NOT NULL CHECK (ingreso IN (0, 1)),
  icono    TEXT NOT NULL DEFAULT '',
  grupo_id TEXT REFERENCES grupo(id),         -- el que se sugiere
  orden    INTEGER NOT NULL DEFAULT 0,
  activa   INTEGER NOT NULL DEFAULT 1 CHECK (activa IN (0, 1)),
  revisar  INTEGER NOT NULL DEFAULT 0 CHECK (revisar IN (0, 1)),
  sync     INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev      INTEGER NOT NULL DEFAULT 0,
  error    TEXT NOT NULL DEFAULT '',
  UNIQUE (ingreso, nombre),
  UNIQUE (id, ingreso)                        -- permite exigir que un gasto use categoría de gasto
);

CREATE TABLE cuenta (
  id      TEXT PRIMARY KEY NOT NULL,
  nombre  TEXT NOT NULL UNIQUE,
  tipo    TEXT NOT NULL CHECK (tipo IN ('debito', 'credito', 'efectivo', 'ahorro', 'inversion', 'prestamo')),
  moneda  TEXT NOT NULL REFERENCES moneda(codigo),
  color   TEXT NOT NULL DEFAULT 'azul',
  digitos TEXT NOT NULL DEFAULT '' CHECK (length(digitos) <= 4),
  orden   INTEGER NOT NULL DEFAULT 0,
  activa  INTEGER NOT NULL DEFAULT 1 CHECK (activa IN (0, 1)),
  revisar INTEGER NOT NULL DEFAULT 0 CHECK (revisar IN (0, 1)),
  sync    INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev     INTEGER NOT NULL DEFAULT 0,
  error   TEXT NOT NULL DEFAULT '',
  UNIQUE (id, moneda)                         -- permite exigir que el monto vaya en la moneda de la cuenta
);

-- ---------- Movimientos ----------

-- Gastos e ingresos.
CREATE TABLE mov (
  id              TEXT PRIMARY KEY NOT NULL,
  fecha           TEXT NOT NULL,
  concepto        TEXT NOT NULL,
  ingreso         INTEGER NOT NULL CHECK (ingreso IN (0, 1)),
  categoria_id    TEXT NOT NULL,
  grupo_id        TEXT REFERENCES grupo(id),
  cuenta_id       TEXT,                       -- NULL = sin asignar
  moneda          TEXT NOT NULL REFERENCES moneda(codigo),
  centavos        INTEGER NOT NULL CHECK (centavos > 0),
  moneda_original TEXT REFERENCES moneda(codigo),   -- compra en otra moneda: lo que decía el precio
  monto_original  INTEGER CHECK (monto_original > 0),
  notas           TEXT NOT NULL DEFAULT '',
  sync            INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev             INTEGER NOT NULL DEFAULT 0,
  error           TEXT NOT NULL DEFAULT '',
  FOREIGN KEY (categoria_id, ingreso) REFERENCES categoria(id, ingreso),
  FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda),
  CHECK ((moneda_original IS NULL) = (monto_original IS NULL))
);

-- Dinero que cambia de lugar: retiros, cambios por efectivo, pagos de tarjeta y cambio de divisas.
CREATE TABLE pase (
  id           TEXT PRIMARY KEY NOT NULL,
  fecha        TEXT NOT NULL,
  de           TEXT,                          -- NULL = sin asignar
  a            TEXT,
  moneda_sale  TEXT NOT NULL REFERENCES moneda(codigo),
  sale         INTEGER NOT NULL CHECK (sale > 0),
  moneda_llega TEXT NOT NULL REFERENCES moneda(codigo),
  llega        INTEGER NOT NULL CHECK (llega > 0),
  motivo       TEXT NOT NULL CHECK (motivo IN ('retiro', 'cambio', 'entre', 'asignar', 'pago', 'divisas')),
  nota         TEXT NOT NULL DEFAULT '',
  sync         INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev          INTEGER NOT NULL DEFAULT 0,
  error        TEXT NOT NULL DEFAULT '',
  FOREIGN KEY (de, moneda_sale) REFERENCES cuenta(id, moneda),
  FOREIGN KEY (a, moneda_llega) REFERENCES cuenta(id, moneda),
  CHECK (de IS NOT a),
  CHECK (moneda_sale <> moneda_llega OR sale = llega)   -- en la misma moneda no se pierde nada
);

-- Conteo real de una cuenta. Sirve para ubicar desde cuándo no cuadra.
CREATE TABLE corte (
  id        TEXT PRIMARY KEY NOT NULL,
  cuenta_id TEXT NOT NULL REFERENCES cuenta(id),
  momento   INTEGER NOT NULL,
  contado   INTEGER NOT NULL,                 -- lo que hay de verdad
  esperado  INTEGER NOT NULL,                 -- lo que decía la app en ese momento
  nota      TEXT NOT NULL DEFAULT '',
  sync      INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev       INTEGER NOT NULL DEFAULT 0,
  error     TEXT NOT NULL DEFAULT ''
);

-- ---------- Planear y ahorrar ----------

CREATE TABLE limite (
  id           TEXT PRIMARY KEY NOT NULL,
  categoria_id TEXT NOT NULL REFERENCES categoria(id),
  moneda       TEXT NOT NULL REFERENCES moneda(codigo),
  centavos     INTEGER NOT NULL CHECK (centavos > 0),
  sync         INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev          INTEGER NOT NULL DEFAULT 0,
  error        TEXT NOT NULL DEFAULT '',
  UNIQUE (categoria_id, moneda)
);

CREATE TABLE fijo (
  id           TEXT PRIMARY KEY NOT NULL,
  concepto     TEXT NOT NULL,
  ingreso      INTEGER NOT NULL DEFAULT 0 CHECK (ingreso IN (0, 1)),
  categoria_id TEXT NOT NULL,
  cuenta_id    TEXT,
  moneda       TEXT NOT NULL REFERENCES moneda(codigo),
  centavos     INTEGER NOT NULL CHECK (centavos > 0),
  cada         TEXT NOT NULL DEFAULT 'mes' CHECK (cada IN ('semana', 'quincena', 'mes', 'anio')),
  desde        TEXT NOT NULL,                 -- primera fecha; de ahí salen las demás
  activo       INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1)),
  sync         INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev          INTEGER NOT NULL DEFAULT 0,
  error        TEXT NOT NULL DEFAULT '',
  FOREIGN KEY (categoria_id, ingreso) REFERENCES categoria(id, ingreso),
  FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda)
);

-- Fechas de un fijo ya registradas o saltadas.
CREATE TABLE fijo_vez (
  fijo_id TEXT NOT NULL REFERENCES fijo(id) ON DELETE CASCADE,
  fecha   TEXT NOT NULL,
  PRIMARY KEY (fijo_id, fecha)
);

CREATE TABLE meta (
  id       TEXT PRIMARY KEY NOT NULL,
  nombre   TEXT NOT NULL,
  icono    TEXT NOT NULL DEFAULT '',
  moneda   TEXT NOT NULL REFERENCES moneda(codigo),
  objetivo INTEGER CHECK (objetivo > 0),      -- NULL = ahorrar sin tope
  limite   TEXT,                              -- fecha deseada
  activa   INTEGER NOT NULL DEFAULT 1 CHECK (activa IN (0, 1)),
  sync     INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev      INTEGER NOT NULL DEFAULT 0,
  error    TEXT NOT NULL DEFAULT '',
  UNIQUE (id, moneda)
);

-- Apartar dinero para una meta. No lo mueve de cuenta: solo dice para qué es.
CREATE TABLE aporte (
  id        TEXT PRIMARY KEY NOT NULL,
  meta_id   TEXT NOT NULL,
  cuenta_id TEXT NOT NULL,
  moneda    TEXT NOT NULL,
  fecha     TEXT NOT NULL,
  centavos  INTEGER NOT NULL CHECK (centavos <> 0),   -- negativo = sacarlo de la meta
  sync      INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev       INTEGER NOT NULL DEFAULT 0,
  error     TEXT NOT NULL DEFAULT '',
  FOREIGN KEY (meta_id, moneda) REFERENCES meta(id, moneda),
  FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda)
);

-- ---------- Invertir ----------

CREATE TABLE activo (
  id        TEXT PRIMARY KEY NOT NULL,
  tipo      TEXT NOT NULL CHECK (tipo IN ('accion', 'etf', 'cripto', 'nft', 'fondo', 'bono', 'otro')),
  simbolo   TEXT NOT NULL,
  nombre    TEXT NOT NULL,
  moneda    TEXT NOT NULL REFERENCES moneda(codigo),  -- en la que se cotiza
  fuente    TEXT NOT NULL DEFAULT 'manual',           -- quién da el precio
  fuente_id TEXT NOT NULL DEFAULT '',                 -- cómo lo llama esa fuente
  activo    INTEGER NOT NULL DEFAULT 1 CHECK (activo IN (0, 1)),
  sync      INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev       INTEGER NOT NULL DEFAULT 0,
  error     TEXT NOT NULL DEFAULT ''
);

CREATE TABLE operacion (
  id        TEXT PRIMARY KEY NOT NULL,
  fecha     TEXT NOT NULL,
  cuenta_id TEXT NOT NULL,
  activo_id TEXT NOT NULL REFERENCES activo(id),
  -- entrada y salida: sin dinero de por medio (división de acciones, regalo, cambio de cartera).
  tipo      TEXT NOT NULL CHECK (tipo IN ('compra', 'venta', 'dividendo', 'entrada', 'salida')),
  cantidad  INTEGER NOT NULL CHECK (cantidad >= 0),
  moneda    TEXT NOT NULL,
  centavos  INTEGER NOT NULL CHECK (centavos >= 0),   -- lo que salió o llegó, con comisión; en entrada, su costo
  comision  INTEGER NOT NULL DEFAULT 0 CHECK (comision >= 0),  -- parte de centavos, solo informativa
  nota      TEXT NOT NULL DEFAULT '',
  sync      INTEGER NOT NULL DEFAULT 1 CHECK (sync IN (0, 1, 2)),
  rev       INTEGER NOT NULL DEFAULT 0,
  error     TEXT NOT NULL DEFAULT '',
  FOREIGN KEY (cuenta_id, moneda) REFERENCES cuenta(id, moneda),
  CHECK ((tipo = 'dividendo') = (cantidad = 0)),
  CHECK (tipo IN ('entrada', 'salida') OR centavos > 0)
);

-- ---------- Solo viven en el teléfono: se pueden volver a descargar o aprender ----------

CREATE TABLE precio (
  activo_id TEXT NOT NULL REFERENCES activo(id) ON DELETE CASCADE,
  fecha     TEXT NOT NULL,
  valor     REAL NOT NULL CHECK (valor >= 0), -- una unidad, en la moneda del activo
  origen    TEXT NOT NULL,
  PRIMARY KEY (activo_id, fecha)
);

CREATE TABLE tipo_cambio (
  de     TEXT NOT NULL REFERENCES moneda(codigo),
  a      TEXT NOT NULL REFERENCES moneda(codigo),
  fecha  TEXT NOT NULL,
  valor  REAL NOT NULL CHECK (valor > 0),     -- cuántos "a" da un "de"
  origen TEXT NOT NULL,
  PRIMARY KEY (de, a, fecha),
  CHECK (de <> a)
);

-- Apps cuyos avisos se leen y la cuenta que se propone para cada una.
CREATE TABLE app (
  paquete   TEXT PRIMARY KEY NOT NULL,
  nombre    TEXT NOT NULL,
  cuenta_id TEXT REFERENCES cuenta(id) ON DELETE SET NULL
);

CREATE TABLE aviso (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  clave        TEXT NOT NULL UNIQUE,          -- notificación y momento: no se guarda dos veces
  paquete      TEXT NOT NULL DEFAULT '',
  app          TEXT NOT NULL,
  texto        TEXT,                          -- NULL a los 90 días de decidido
  momento      INTEGER NOT NULL,
  tipo         TEXT NOT NULL CHECK (tipo IN ('gasto', 'ingreso', 'retiro')),
  moneda       TEXT NOT NULL REFERENCES moneda(codigo),
  centavos     INTEGER NOT NULL CHECK (centavos >= 0),  -- 0 = no se entendió
  lugar        TEXT NOT NULL DEFAULT '',
  categoria_id TEXT REFERENCES categoria(id) ON DELETE SET NULL,
  grupo_id     TEXT REFERENCES grupo(id) ON DELETE SET NULL,
  cuenta_id    TEXT REFERENCES cuenta(id) ON DELETE SET NULL,
  duda         TEXT NOT NULL DEFAULT '',      -- advertencia que se muestra
  estado       TEXT NOT NULL CHECK (estado IN ('pendiente', 'no_entendido', 'registrado', 'movido', 'descartado')),
  motivo       TEXT CHECK (motivo IN ('ajeno', 'repetido', 'sin_motivo')),
  decidido     INTEGER,
  mov_id       TEXT REFERENCES mov(id)  ON DELETE SET NULL,
  pase_id      TEXT REFERENCES pase(id) ON DELETE SET NULL,
  CHECK ((estado = 'descartado') = (motivo IS NOT NULL)),
  CHECK (mov_id IS NULL OR estado = 'registrado'),
  CHECK (pase_id IS NULL OR estado = 'movido')
);

-- Lo aprendido al corregir un comercio.
CREATE TABLE regla (
  lugar        TEXT PRIMARY KEY NOT NULL,     -- en minúsculas
  concepto     TEXT NOT NULL,
  categoria_id TEXT NOT NULL REFERENCES categoria(id) ON DELETE CASCADE,
  grupo_id     TEXT REFERENCES grupo(id) ON DELETE SET NULL
);

-- ---------- Índices ----------

CREATE INDEX mov_fecha      ON mov(fecha);
CREATE INDEX mov_categoria  ON mov(categoria_id);
CREATE INDEX mov_cuenta     ON mov(cuenta_id);
CREATE INDEX mov_por_subir  ON mov(sync) WHERE sync <> 0;
CREATE INDEX pase_de        ON pase(de);
CREATE INDEX pase_a         ON pase(a);
CREATE INDEX aporte_meta    ON aporte(meta_id);
CREATE INDEX corte_cuenta   ON corte(cuenta_id, momento);
CREATE INDEX operacion_por  ON operacion(cuenta_id, activo_id, fecha);
CREATE INDEX aviso_estado   ON aviso(estado, momento);
CREATE INDEX aviso_repetido ON aviso(centavos, momento);
CREATE INDEX aviso_mov      ON aviso(mov_id);
CREATE INDEX aviso_pase     ON aviso(pase_id);

-- ---------- Consultas con nombre ----------

-- Dinero por cuenta y moneda. cuenta_id NULL = sin asignar. No incluye lo que valen las inversiones.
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

CREATE VIEW gasto_mes AS
SELECT substr(fecha, 1, 7) AS mes, categoria_id, moneda, SUM(centavos) AS centavos, COUNT(*) AS cuantos
FROM mov WHERE ingreso = 0 AND sync <> 2
GROUP BY substr(fecha, 1, 7), categoria_id, moneda;

-- Cuánto lleva cada meta y en qué cuenta está.
CREATE VIEW apartado AS
SELECT meta_id, cuenta_id, moneda, SUM(centavos) AS centavos
FROM aporte WHERE sync <> 2
GROUP BY meta_id, cuenta_id, moneda;

-- Cuánto hay de cada activo y su último precio conocido.
CREATE VIEW posicion AS
SELECT o.cuenta_id, o.activo_id, a.moneda,
  SUM(CASE WHEN o.tipo IN ('compra', 'entrada') THEN o.cantidad WHEN o.tipo IN ('venta', 'salida') THEN -o.cantidad ELSE 0 END) AS cantidad,
  (SELECT valor FROM precio p WHERE p.activo_id = o.activo_id ORDER BY fecha DESC LIMIT 1) AS precio,
  (SELECT MAX(fecha) FROM precio p WHERE p.activo_id = o.activo_id) AS fecha_precio
FROM operacion o JOIN activo a ON a.id = o.activo_id
WHERE o.sync <> 2
GROUP BY o.cuenta_id, o.activo_id, a.moneda;

-- ---------- Datos de inicio. Las categorías de ejemplo se eligen en los primeros pasos ----------

INSERT INTO moneda (codigo, nombre, simbolo, decimales) VALUES
  ('MXN', 'Peso mexicano', '$', 2), ('USD', 'Dólar', 'US$', 2), ('EUR', 'Euro', '€', 2);
