-- Tablas que creaba la app 0.1. Sirven para probar la migración; no cambiar.
CREATE TABLE mov(id TEXT PRIMARY KEY, fecha TEXT NOT NULL, concepto TEXT NOT NULL,
  categoria TEXT NOT NULL, ingreso INTEGER NOT NULL, centavos INTEGER NOT NULL,
  notas TEXT NOT NULL DEFAULT '', grupo TEXT NOT NULL DEFAULT '',
  sync INTEGER NOT NULL DEFAULT 0, rev INTEGER NOT NULL DEFAULT 0, error TEXT NOT NULL DEFAULT '');
CREATE INDEX mov_fecha ON mov(fecha);
CREATE TABLE det(id INTEGER PRIMARY KEY AUTOINCREMENT, clave TEXT UNIQUE, app TEXT NOT NULL,
  texto TEXT NOT NULL, momento INTEGER NOT NULL, tipo TEXT NOT NULL, centavos INTEGER NOT NULL,
  lugar TEXT NOT NULL, categoria TEXT NOT NULL, grupo TEXT NOT NULL, dolares INTEGER NOT NULL,
  aviso TEXT NOT NULL DEFAULT '', estado TEXT NOT NULL);
CREATE TABLE regla(lugar TEXT PRIMARY KEY, concepto TEXT, categoria TEXT, grupo TEXT);
