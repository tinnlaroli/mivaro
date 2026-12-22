"""Comprueba esquema.sql y la migración con una base en memoria: python docs/probar_esquema.py"""
import re
import sqlite3
from pathlib import Path

AQUI = Path(__file__).parent
ESQUEMA = (AQUI / "esquema.sql").read_text(encoding="utf-8")
PREPARAR, COPIAR = (AQUI / "migracion-1-a-2.sql").read_text(encoding="utf-8").split("\n-- PREPARAR\n")[1].split("\n-- COPIAR\n")
KOTLIN = AQUI.parent / "android/app/src/main/kotlin/io/github/tinnlaroli/mivaro/Datos.kt"
E8 = 100_000_000


def abrir():
    db = sqlite3.connect(":memory:")
    db.execute("PRAGMA foreign_keys = ON")
    return db


def falla(db, sql, *datos):
    try:
        db.execute(sql, datos)
    except sqlite3.IntegrityError:
        return True
    return False


db = abrir()
db.executescript(ESQUEMA)
MOV = "INSERT INTO mov(id,fecha,concepto,ingreso,categoria_id,cuenta_id,moneda,centavos,sync) VALUES(?,'2027-01-10','x',?,?,?,?,?,?)"
PASE = "INSERT INTO pase(id,fecha,de,a,moneda_sale,sale,moneda_llega,llega,motivo) VALUES(?,'2027-01-11',?,?,?,?,?,?,?)"
OPER = "INSERT INTO operacion(id,fecha,cuenta_id,activo_id,tipo,cantidad,moneda,centavos) VALUES(?,'2027-01-12','casa',?,?,?,'MXN',?)"
AVISO = "INSERT INTO aviso(clave,app,momento,tipo,moneda,centavos,estado,motivo,mov_id) VALUES(?,'B',1,'gasto','MXN',1,?,?,?)"
saldos = lambda: {(c, m): n for c, m, n in db.execute("SELECT * FROM saldo_cuenta")}
en = lambda moneda: sum(n for (_, m), n in saldos().items() if m == moneda)

# 1. Catálogos
db.execute("INSERT INTO categoria(id,nombre,ingreso) VALUES('comida','Comida',0),('sueldo','Sueldo',1)")
db.execute("""INSERT INTO cuenta(id,nombre,tipo,moneda) VALUES('banco','Banco','debito','MXN'),('efe','Efectivo','efectivo','MXN'),
              ('usd','Dólares','efectivo','USD'),('casa','Casa de bolsa','inversion','MXN')""")
assert falla(db, "INSERT INTO categoria(id,nombre,ingreso) VALUES('otra','Comida',0)"), "nombre repetido"
db.execute(MOV, ("a", 1, "sueldo", "banco", "MXN", 500000, 0))
db.execute(MOV, ("b", 0, "comida", "banco", "MXN", 8500, 0))
db.execute(MOV, ("c", 0, "comida", None, "MXN", 1000, 0))
db.execute(MOV, ("d", 0, "comida", "banco", "MXN", 99999, 2))
assert falla(db, MOV, "z", 0, "sueldo", "banco", "MXN", 1, 0), "un gasto no usa categoría de ingreso"
assert falla(db, MOV, "z", 0, "comida", "banco", "USD", 1, 0), "la moneda es la de la cuenta"
assert falla(db, MOV, "z", 0, "comida", "no existe", "MXN", 1, 0)
assert falla(db, MOV, "z", 0, "comida", "banco", "MXN", 0, 0), "monto en cero"
assert falla(db, "DELETE FROM categoria WHERE id='comida'"), "una categoría usada se oculta, no se borra"
db.execute("UPDATE categoria SET nombre='Alimentos', activa=0 WHERE id='comida'")
assert db.execute("SELECT COUNT(*) FROM mov m JOIN categoria c ON c.id=m.categoria_id WHERE c.nombre='Alimentos'").fetchone()[0] == 3

# 2. Saldos, pases y divisas
assert saldos()[("banco", "MXN")] == 491500 and saldos()[(None, "MXN")] == -1000
antes = en("MXN")
db.execute(PASE, ("p", "banco", "efe", "MXN", 100000, "MXN", 100000, "cambio"))
assert en("MXN") == antes == 490500, "un pase no cambia el total"
assert falla(db, PASE, "q", "banco", "banco", "MXN", 1, "MXN", 1, "entre")
assert falla(db, PASE, "q", None, None, "MXN", 1, "MXN", 1, "asignar")
assert falla(db, PASE, "q", "banco", "efe", "MXN", 2, "MXN", 1, "entre"), "en la misma moneda sale lo que llega"
db.execute(PASE, ("q", "banco", "usd", "MXN", 40000, "USD", 2000, "divisas"))
assert saldos()[("usd", "USD")] == 2000 and en("MXN") == 450500

# 3. Metas: apartar no mueve dinero
db.execute("INSERT INTO meta(id,nombre,moneda,objetivo) VALUES('m','Laptop','MXN',600000)")
APORTE = "INSERT INTO aporte(id,meta_id,cuenta_id,moneda,fecha,centavos) VALUES(?,'m',?,?,'2027-01-12',?)"
db.execute(APORTE, ("1", "banco", "MXN", 50000))
db.execute(APORTE, ("2", "banco", "MXN", -20000))
assert db.execute("SELECT centavos FROM apartado").fetchone()[0] == 30000 and en("MXN") == 450500
assert falla(db, APORTE, "3", "usd", "USD", 1), "la meta y la cuenta usan la misma moneda"

# 4. Inversiones
db.execute(PASE, ("r", "banco", "casa", "MXN", 200000, "MXN", 200000, "entre"))
db.execute("INSERT INTO activo(id,tipo,simbolo,nombre,moneda) VALUES('btc','cripto','BTC','Bitcoin','MXN'),('nft','nft','N','Pieza','MXN')")
db.execute(OPER, ("1", "btc", "compra", E8 // 1000, 150000))
db.execute(OPER, ("2", "btc", "venta", E8 // 4000, 50000))
db.execute(OPER, ("3", "btc", "dividendo", 0, 700))
db.execute(OPER, ("4", "nft", "entrada", E8, 0))
db.executemany("INSERT INTO precio VALUES('btc',?,?,'manual')", [("2027-01-12", 1500000), ("2027-01-13", 1600000)])
assert saldos()[("casa", "MXN")] == 200000 - 150000 + 50000 + 700
assert db.execute("SELECT cantidad,precio FROM posicion WHERE activo_id='btc'").fetchone() == (75000, 1600000)
assert db.execute("SELECT cantidad,precio FROM posicion WHERE activo_id='nft'").fetchone() == (E8, None), "sin precio no se inventa un valor"
assert db.execute("SELECT SUM(centavos) FROM gasto_mes").fetchone()[0] == 9500, "invertir no es gastar"
assert falla(db, OPER, "9", "btc", "compra", 0, 1) and falla(db, OPER, "9", "btc", "compra", 1, 0)

# 5. Avisos y fijos
assert falla(db, AVISO, "1", "descartado", None, None), "descartar exige motivo"
assert falla(db, AVISO, "1", "pendiente", None, "a"), "un pendiente no tiene movimiento"
db.execute(AVISO, ("1", "registrado", None, "b"))
assert falla(db, AVISO, "1", "pendiente", None, None), "misma notificación dos veces"
db.execute("DELETE FROM mov WHERE id='b'")
assert db.execute("SELECT estado, mov_id FROM aviso").fetchone() == ("registrado", None), "la decisión se conserva"
db.execute("INSERT INTO fijo(id,concepto,categoria_id,moneda,centavos,cada,desde) VALUES('f','Luz','comida','MXN',1,'quincena','2027-01-15')")
db.execute("INSERT INTO fijo_vez VALUES('f','2027-01-15')")
db.execute("DELETE FROM fijo WHERE id='f'")
assert db.execute("SELECT COUNT(*) FROM fijo_vez").fetchone()[0] == 0
print("Esquema: bien,", db.execute("SELECT COUNT(*) FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'").fetchone()[0], "tablas")

# 6. Migración, partiendo de las tablas que crea la app 0.1
db = abrir()
for sql in re.findall(r"(CREATE (?:TABLE|INDEX) [^\"]+)\"", KOTLIN.read_text(encoding="utf-8")):
    db.execute(sql)
if db.execute("SELECT COUNT(*) FROM sqlite_master WHERE name='det'").fetchone()[0]:
    db.executemany("INSERT INTO mov(id,fecha,concepto,categoria,grupo,ingreso,centavos,sync,rev) VALUES(?,'2027-01-01','x',?,?,?,700,1,3)",
                   [("a", "Envío", "", 1), ("b", "Comida", "Casa", 0), ("c", "Comida", "", 0)])
    for i, (e, tipo, cat) in enumerate([("pendiente", "GASTO", "Comida"), ("sin_leer", "GASTO", ""), ("aprobado", "INGRESO", "Envío"), ("ignorado", "RETIRO", "")]):
        db.execute("INSERT INTO det(clave,app,texto,momento,tipo,centavos,lugar,categoria,grupo,dolares,estado) VALUES(?,'B','t',5,?,?,'',?,'',?,?)",
                   (str(i), tipo, 0 if e == "sin_leer" else 100, cat, int(i == 0), e))
    db.execute("INSERT INTO regla VALUES('didi','Didi','Transporte',NULL),('pan',NULL,'Comida','Casa')")
    db.executescript(PREPARAR + ESQUEMA + COPIAR)
    assert db.execute("SELECT m.id,c.nombre,g.nombre,m.moneda,m.centavos,m.sync,m.rev FROM mov m JOIN categoria c ON c.id=m.categoria_id LEFT JOIN grupo g ON g.id=m.grupo_id ORDER BY m.id").fetchall() == [
        ("a", "Envío", None, "MXN", 700, 1, 3), ("b", "Comida", "Casa", "MXN", 700, 1, 3), ("c", "Comida", None, "MXN", 700, 1, 3)]
    assert db.execute("SELECT estado,motivo,moneda FROM aviso ORDER BY id").fetchall() == [
        ("pendiente", None, "USD"), ("no_entendido", None, "MXN"), ("registrado", None, "MXN"), ("descartado", "sin_motivo", "MXN")]
    assert db.execute("SELECT r.concepto,c.nombre,g.nombre FROM regla r JOIN categoria c ON c.id=r.categoria_id LEFT JOIN grupo g ON g.id=r.grupo_id ORDER BY lugar").fetchall() == [
        ("Didi", "Transporte", None), ("pan", "Comida", "Casa")]
    assert db.execute("SELECT COUNT(*) FROM categoria").fetchone()[0] == 3
    assert not db.execute("PRAGMA foreign_key_check").fetchall()
    print("Migración: bien")
else:
    print("Migración: no se probó, la app ya no crea la versión 1")
