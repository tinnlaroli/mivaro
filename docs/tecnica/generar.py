"""Mantiene al día la documentación técnica.

python docs/tecnica/generar.py             escribe el diccionario de datos y revisa los documentos
python docs/tecnica/generar.py --revisar   solo revisa; falla si algo no coincide (lo corre GitHub)
python docs/tecnica/generar.py --dibujar   además rehace diagramas.html; necesita Google Chrome e internet
"""
import base64
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parent.parent
APP = RAIZ / "android/app/src"
ESQUEMA = APP / "main/sqldelight/io/github/tinnlaroli/mivaro/datos/sql/Esquema.sq"
KOTLIN = APP / "main/kotlin/io/github/tinnlaroli/mivaro"
DICCIONARIO = AQUI / "5-diccionario-de-datos.md"
MERMAID = "https://cdn.jsdelivr.net/npm/mermaid@11.17.2/dist/mermaid.min.js"

TABLAS = {
    "moneda": "Monedas que se pueden usar. Las pantallas todavía solo usan pesos.",
    "grupo": "Agrupa categorías de egreso.",
    "categoria": "Clasifica cada movimiento. Las de ingreso y egreso van por separado.",
    "cuenta": "Tarjetas, ahorro y efectivo.",
    "mov": "Ingresos y egresos aprobados.",
    "pase": "Dinero que cambia de cuenta sin entrar ni salir.",
    "corte": "El día y el monto en que una cuenta coincidió con el banco (RF-34).",
    "limite": "Tope mensual de una categoría.",
    "fijo": "Pagos e ingresos que se repiten. **Todavía no se usa** (RF-22).",
    "fijo_vez": "Fechas de un fijo ya atendidas. **Todavía no se usa** (RF-22).",
    "meta": "Para qué se ahorra. **Todavía no se usa** (RF-40).",
    "aporte": "Dinero apartado para una meta. **Todavía no se usa** (RF-41).",
    "activo": "Lo que se tiene o se sigue: acciones, fondos, índices y cripto.",
    "operacion": "Compras, ventas y entradas de un activo.",
    "precio": "Un precio por activo y día.",
    "tipo_cambio": "Tipos de cambio de referencia. **Todavía no se usa** (RF-39).",
    "app": "Apps que avisaron y la cuenta que se propone para cada una.",
    "aviso": "Notificaciones con monto y qué se decidió.",
    "regla": "Lo aprendido al corregir un comercio.",
    "pista": "Qué categoría actual corresponde a cada nombre del catálogo inicial.",
    "antes": "Nombres anteriores de categorías y grupos, hasta que la hoja deje de usarlos.",
    "quitado": "Lo eliminado que falta avisar a la hoja.",
}
VISTAS = {
    "saldo_cuenta": "Dinero por cuenta y moneda; sin cuenta = sin asignar. No incluye el valor de las inversiones.",
    "gasto_mes": "Egresos por mes, categoría y moneda.",
    "apartado": "Cuánto lleva cada meta y en qué cuenta está.",
    "posicion": "Cuánto hay de cada activo y su último precio.",
}
# Lo que se repite en muchas tablas. "tabla.columna" gana sobre "columna", y ambas sobre el comentario del esquema.
COLUMNAS = {
    "id": "Identificador, creado en el teléfono",
    "nombre": "Nombre que se muestra",
    "sync": "0 igual que la copia, 1 por subir, 2 por borrar en la copia",
    "rev": "Sube con cada cambio local; evita dar por subido algo que cambió durante el envío",
    "error": "Por qué la hoja no lo aceptó; vacío si no hay problema",
    "revisar": "1 = se creó por un nombre desconocido escrito en la hoja",
    "orden": "Posición en las listas",
    "fecha": "Día, `AAAA-MM-DD`",
    "momento": "Milisegundos desde 1970",
    "moneda": "Moneda del monto",
    "categoria_id": "Su categoría",
    "grupo_id": "Su grupo",
    "cuenta_id": "Su cuenta",
    "activo_id": "Su activo",
    "nota": "Texto libre",
    "notas": "Texto libre",
    "origen": "Quién dio el valor",
    "activo": "0 = archivado",
    "activa": "0 = archivada",
    "concepto": "Qué fue",
    "ingreso": "1 ingreso, 0 egreso",
    "icono": "Nombre del icono en Phosphor",
    "centavos": "Monto, en la unidad menor de su moneda",
    "moneda.codigo": "Código ISO 4217",
    "moneda.simbolo": "Cómo se muestra",
    "moneda.decimales": "Dígitos después del punto",
    "categoria.grupo_id": "Grupo que se sugiere",
    "cuenta.tipo": "Clase de cuenta",
    "cuenta.moneda": "La única moneda de la cuenta",
    "cuenta.color": "Color de la tarjeta",
    "cuenta.digitos": "Últimos 4 números, opcional",
    "cuenta.diseno": "Dibujo de fondo; ver `lib/disenos.dart`",
    "mov.cuenta_id": "Con qué se pagó o a dónde llegó; vacío = sin asignar",
    "mov.monto_original": "Precio en la moneda original",
    "pase.de": "Cuenta de la que sale; vacío = sin asignar",
    "pase.a": "Cuenta a la que llega; vacío = sin asignar",
    "pase.moneda_sale": "Moneda de lo que sale",
    "pase.sale": "Cuánto sale",
    "pase.moneda_llega": "Moneda de lo que llega",
    "pase.llega": "Cuánto llega; igual a lo que sale si es la misma moneda",
    "pase.motivo": "Por qué se movió",
    "fijo.cada": "Cada cuánto se repite",
    "fijo_vez.fijo_id": "Su fijo",
    "meta.objetivo": "Cuánto se quiere juntar; vacío = sin tope",
    "aporte.meta_id": "Su meta",
    "aporte.cuenta_id": "Dónde está ese dinero",
    "activo.tipo": "Clase de inversión",
    "activo.simbolo": "Clave con la que cotiza",
    "operacion.tipo": "Entrada y salida no mueven dinero",
    "operacion.cantidad": "Unidades, en cienmillonésimas",
    "operacion.moneda": "Moneda de lo pagado o recibido",
    "precio.valor": "Precio de una unidad. Solo para estimar",
    "tipo_cambio.de": "Moneda de origen",
    "tipo_cambio.a": "Moneda de destino",
    "app.paquete": "Identificador de la app en Android",
    "app.cuenta_id": "Cuenta que se propone",
    "aviso.id": "Número consecutivo",
    "aviso.paquete": "Identificador de la app que avisó",
    "aviso.app": "Nombre de la app que avisó",
    "aviso.texto": "Lo que decía; se borra 90 días después de decidir",
    "aviso.tipo": "Qué parece ser",
    "aviso.lugar": "Comercio o persona",
    "aviso.categoria_id": "Categoría propuesta",
    "aviso.grupo_id": "Grupo propuesto",
    "aviso.cuenta_id": "Cuenta propuesta",
    "aviso.estado": "Qué se decidió",
    "aviso.motivo": "Por qué se descartó; solo en descartados",
    "aviso.decidido": "Cuándo se decidió",
    "aviso.mov_id": "Movimiento que creó",
    "aviso.pase_id": "Pase que creó",
    "regla.concepto": "Concepto que se propone",
    "regla.categoria_id": "Categoría que se propone",
    "regla.grupo_id": "Grupo que se propone",
    "pista.nombre": "Nombre en `CatalogoInicial`",
    "pista.categoria_id": "Categoría que hoy cumple ese papel",
    "antes.tipo": "Qué se renombró",
    "antes.nombre": "Nombre anterior",
    "antes.id": "Categoría o grupo que lo tenía",
    "quitado.id": "Identificador de lo eliminado",
    "quitado.tipo": "Qué era",
}
fallas = []


def partes(cuerpo):
    """Separa por comas que no estén entre paréntesis, conservando el comentario de cada renglón."""
    salida, actual, nivel = [], "", 0
    for linea in cuerpo.split("\n"):
        codigo, _, nota = linea.partition("--")
        if not codigo.strip():
            continue
        for c in codigo:
            nivel += (c == "(") - (c == ")")
            if c == "," and nivel == 0:
                salida.append([actual.strip(), ""])
                actual = ""
            else:
                actual += c
        if nota:
            if actual.strip():
                actual += f" /*{nota.strip()}*/"
            elif salida:
                salida[-1][1] = nota.strip()
    if actual.strip():
        nota = re.search(r"/\*(.*?)\*/", actual)
        salida.append([re.sub(r"\s*/\*.*?\*/", "", actual).strip(), nota[1] if nota else ""])
    return [(re.sub(r"\s+", " ", re.sub(r"/\*.*?\*/", "", a)).strip(), n) for a, n in salida]


def leer_esquema():
    texto = ESQUEMA.read_text(encoding="utf-8")
    tablas = {n: partes(c) for n, c in re.findall(r"^CREATE TABLE (\w+) \(\n(.*?)^\);", texto, re.S | re.M)}
    indices = re.findall(r"^CREATE INDEX (\w+)\s+ON (\w+)\(([^)]*)\)( WHERE [^;]+)?;", texto, re.M)
    vistas = re.findall(r"^CREATE VIEW (\w+)", texto, re.M)
    return tablas, indices, vistas


def diccionario():
    tablas, indices, vistas = leer_esquema()
    for faltan, donde in ((set(tablas) ^ set(TABLAS), "TABLAS"), (set(vistas) ^ set(VISTAS), "VISTAS")):
        if faltan:
            fallas.append(f"generar.py: {donde} no coincide con el esquema: {', '.join(sorted(faltan))}")
    usadas = set()
    l = [
        "# 5. Diccionario de datos", "",
        "Se genera con `python docs/tecnica/generar.py` a partir de "
        "[Esquema.sq](../../android/app/src/main/sqldelight/io/github/tinnlaroli/mivaro/datos/sql/Esquema.sq). **No lo edites a mano.**", "",
        f"{len(tablas)} tablas, {len(vistas)} vistas y {len(indices)} índices. Por qué son así: [Base de datos](4-base-de-datos.md).", "",
        "- **Dinero:** entero en la unidad menor de su moneda. **Cantidad:** entero en cienmillonésimas.",
        "- **PK** llave primaria, **FK** llave foránea, **UK** no se repite.", "",
        "| Tabla | Para qué |", "|---|---|",
    ]
    l += [f"| [{t}](#{t}) | {TABLAS.get(t, '')} |" for t in tablas]
    for tabla, filas in tablas.items():
        columnas, reglas, llaves, foraneas = [], [], [], {}
        for definicion, nota in filas:
            if re.match(r"(PRIMARY KEY|FOREIGN KEY|UNIQUE|CHECK)\b", definicion):
                reglas.append(definicion)
                if m := re.match(r"PRIMARY KEY \(([^)]*)\)", definicion):
                    llaves = m[1].split(", ")
                if m := re.match(r"FOREIGN KEY \((\w+), \w+\) REFERENCES (\w+)", definicion):
                    foraneas[m[1]] = m[2]
            else:
                columnas.append((definicion, nota))
        l += ["", f"## {tabla}", "", TABLAS.get(tabla, ""), "", "| Columna | Tipo | Llave | ¿Vacía? | De inicio | Significado |", "|---|---|---|---|---|---|"]
        for definicion, nota in columnas:
            nombre, tipo, resto = (definicion.split(" ", 2) + [""])[:3]
            pk = "PRIMARY KEY" in resto or nombre in llaves
            fk = re.search(r"REFERENCES (\w+)", resto)
            destino = fk[1] if fk else foraneas.get(nombre)
            llave = ", ".join(filter(None, ["PK" if pk else "", f"FK [{destino}](#{destino})" if destino else "", "UK" if "UNIQUE" in resto else ""]))
            inicio = re.search(r"DEFAULT ('[^']*'|\S+)", resto)
            clave = f"{tabla}.{nombre}" if f"{tabla}.{nombre}" in COLUMNAS else nombre
            usadas.add(clave)
            texto = COLUMNAS.get(clave) if "." in clave or not nota else nota[0].upper() + nota[1:]
            if not texto:
                fallas.append(f"generar.py: falta el significado de {tabla}.{nombre}")
            valores = re.search(r"CHECK \(\w+ IN \(('[^)]*)\)\)", resto)
            if valores:
                texto = f"{texto}: {valores[1].replace(chr(39), '`')}"
            elif limite := re.search(r"CHECK \((.*)\)", resto):
                if "IN (0, 1" not in limite[1]:
                    texto = f"{texto}. Regla: `{limite[1]}`"
            vacia = "No" if pk or "NOT NULL" in resto else "Sí"
            l.append(f"| `{nombre}` | {tipo} | {llave} | {vacia} | {'`' + inicio[1] + '`' if inicio else ''} | {texto} |")
        if reglas:
            l += ["", "**Reglas**", ""] + [f"- `{r}`" for r in reglas]
        suyos = [i for i in indices if i[1] == tabla]
        if suyos:
            l += ["", "**Índices:** " + ", ".join(f"`{n}` ({c}{', solo ' + w.replace(' WHERE ', '') if w else ''})" for n, _, c, w in suyos)]
    l += ["", "## Vistas", "", "| Vista | Qué da |", "|---|---|"] + [f"| `{v}` | {VISTAS.get(v, '')} |" for v in vistas]
    if sobran := set(COLUMNAS) - usadas:
        fallas.append(f"generar.py: COLUMNAS describe lo que no existe: {', '.join(sorted(sobran))}")
    return "\n".join(l) + "\n"


def ancla(titulo):
    """Como las arma GitHub."""
    t = re.sub(r"[`*]|\[([^\]]*)\]\([^)]*\)", lambda m: m[1] or "", titulo).strip().lower()
    return re.sub(r"[^\w\- ]", "", t).replace(" ", "-")


def documentos():
    salida = subprocess.run(["git", "ls-files", "-co", "--exclude-standard", "*.md"], cwd=RAIZ, capture_output=True, check=True)
    return [p for n in salida.stdout.decode().split("\n") if n and (p := RAIZ / n).exists()]


def sin_codigo(texto):
    return re.sub(r"^```.*?^```", "", texto, flags=re.S | re.M)


def revisar_enlaces():
    anclas = {}

    def de(p):
        if p not in anclas:
            anclas[p] = {ancla(t) for t in re.findall(r"^#+ (.+)$", sin_codigo(p.read_text(encoding="utf-8")), re.M)}
        return anclas[p]

    for p in documentos():
        for destino in re.findall(r"\]\(([^)\s]+)\)", re.sub(r"`[^`\n]*`", "", sin_codigo(p.read_text(encoding="utf-8")))):
            if re.match(r"[a-z]+:", destino):
                continue
            ruta, _, seccion = destino.partition("#")
            f = (p.parent / ruta).resolve() if ruta else p
            nombre = p.relative_to(RAIZ).as_posix()
            if not f.exists():
                fallas.append(f"{nombre}: no existe {destino}")
            elif seccion and f.suffix == ".md" and seccion not in de(f):
                fallas.append(f"{nombre}: no hay sección {destino}")


def revisar_ids():
    texto = {n: (AQUI / n).read_text(encoding="utf-8") for n in ("1-requerimientos.md", "2-casos-de-uso.md", "8-pruebas.md")}
    filas = re.findall(r"^\| (R(?:N)?F-\d+) \|(.*)$", texto["1-requerimientos.md"], re.M)
    ids = [i for i, _ in filas]
    if repetidos := {i for i in ids if ids.count(i) > 1}:
        fallas.append(f"Requerimientos repetidos: {repetidos}")
    for p in AQUI.glob("*.md"):
        for i in set(re.findall(r"\bRN?F-\d+\b", p.read_text(encoding="utf-8"))) - set(ids):
            fallas.append(f"{p.name}: {i} no está en los requerimientos")
    con_algo = {i for i, r in filas if i.startswith("RNF") or not re.match(r"Falta$", r.split("|")[2].strip())}
    trazados = set(re.findall(r"^\| (RN?F-\d+) \|", texto["8-pruebas.md"], re.M))
    for i in sorted(con_algo ^ trazados):
        fallas.append(f"8-pruebas.md: {i} {'falta en la trazabilidad' if i in con_algo else 'está, pero no se ha construido'}")


def revisar_pruebas():
    codigo = "".join(p.read_text(encoding="utf-8") for p in (APP / "test/kotlin").rglob("*.kt"))
    nombres = set(re.findall(r"@Test\s+fun (\w+)", codigo))
    for p in (RAIZ / "test").glob("*.dart"):
        nombres |= {n for _, n in re.findall(r"test(?:Widgets)?\(\s*(['\"])(.+?)\1", p.read_text(encoding="utf-8"))}
    archivos = {p.name for d in ("lib", "android/app/src/main/kotlin", "apps-script") for p in (RAIZ / d).rglob("*") if p.is_file()}
    for fila in re.findall(r"^\| .*$", (AQUI / "8-pruebas.md").read_text(encoding="utf-8"), re.M):
        for cita in re.findall(r"`([^`]+)`", fila):
            if re.fullmatch(r"\w+\.(dart|kt|gs)", cita):
                bien = cita in archivos
            elif "/" in cita or cita.startswith(("python", "node", "flutter")):
                bien = True
            else:
                bien = cita in nombres or cita in ("Respuesta", "Escucha")
            if not bien:
                fallas.append(f"8-pruebas.md: no existe `{cita}`")


def revisar_puente():
    puente = (KOTLIN / "Puente.kt").read_text(encoding="utf-8")
    principal = (KOTLIN / "MainActivity.kt").read_text(encoding="utf-8")
    codigo = set(re.findall(r'^        "(\w+)" ->', puente, re.M)) | set(re.findall(r'c\.method == "(\w+)"', principal))
    codigo |= set(re.findall(r'"(\w+)"', re.search(r"DE_RED = setOf\((.*?)\)", principal, re.S)[1]))
    texto = (AQUI / "7-interfaces.md").read_text(encoding="utf-8")
    seccion = texto.split("## Puente entre Flutter y Kotlin")[1].split("### De Kotlin a Flutter")[0]
    citadas = {c for fila in re.findall(r"^\| (`.+?) \|", seccion, re.M) for c in re.findall(r"`(\w+)`", fila)}
    for c in sorted(codigo ^ citadas):
        fallas.append(f"7-interfaces.md: `{c}` {'falta' if c in codigo else 'no existe en el puente'}")


def chrome():
    for c in (os.environ.get("CHROME"), shutil.which("google-chrome"), shutil.which("chrome"), "C:/Program Files/Google/Chrome/Application/chrome.exe"):
        if c and Path(c).exists():
            return c
    sys.exit("No encontré Google Chrome. Pon su ruta en la variable CHROME.")


def dibujar():
    lista = []
    for n in ("2-casos-de-uso.md", "3-arquitectura.md", "4-base-de-datos.md", "6-diagramas.md"):
        titulo, propuesto = "", False
        texto = (AQUI / n).read_text(encoding="utf-8")
        documento = re.search(r"^# \d+\. (.+)$", texto, re.M)[1]
        for m in re.finditer(r"^(?P<n>#{2,3}) (?P<t>[^\n]+)$|^```mermaid\n(?P<d>.*?)^```", texto, re.S | re.M):
            if m["t"]:
                propuesto = m["t"] == "Propuestos" or propuesto and m["n"] == "###"
                titulo = f"Propuesto, {m['t'][0].lower()}{m['t'][1:]}" if propuesto else m["t"]
            else:
                lista.append((documento, titulo, m["d"]))
    pagina = f"""<!DOCTYPE html><meta charset="utf-8"><pre id="salida"></pre><script src="{MERMAID}"></script><script>
const l = {json.dumps([d for *_, d in lista]).replace("</", "<\\/")};
(async () => {{
  mermaid.initialize({{startOnLoad: false, theme: 'neutral', securityLevel: 'strict', fontFamily: 'Arial, sans-serif'}});
  const r = [];
  for (let i = 0; i < l.length; i++) {{
    try {{ r.push({{svg: (await mermaid.render('d' + i, l[i])).svg}}); }} catch (e) {{ r.push({{error: String(e.message || e)}}); }}
  }}
  document.getElementById('salida').textContent = 'LISTO' + btoa(unescape(encodeURIComponent(JSON.stringify(r)))) + 'FIN';
}})();
</script>"""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        f = Path(t) / "d.html"
        f.write_text(pagina, encoding="utf-8")
        r = subprocess.run([chrome(), "--headless=new", "--disable-gpu", f"--user-data-dir={t}/perfil", "--virtual-time-budget=60000",
                            "--dump-dom", f.as_uri()], capture_output=True, timeout=180)
    m = re.search(r"LISTO([A-Za-z0-9+/=]+)FIN", r.stdout.decode("utf-8", "replace"))
    if not m:
        sys.exit("Chrome no pudo dibujar los diagramas. Revisa la conexión a internet.")
    hechos = json.loads(base64.b64decode(m[1]))
    indice, cuerpo, antes = "", "", ""
    for i, ((documento, titulo, _), h) in enumerate(zip(lista, hechos)):
        if "error" in h:
            fallas.append(f"{documento}, {titulo}: {h['error'][:300]}")
            continue
        if documento != antes:
            indice += f"<h2>{html.escape(documento)}</h2>"
            antes = documento
        indice += f'<a href="#d-{i}">{html.escape(titulo)}</a>'
        cuerpo += f'<section id="d-{i}"><h3>{html.escape(documento)}: {html.escape(titulo)}</h3><div class="d">{h["svg"]}</div></section>\n'
    estilo = ("body{font-family:Arial,sans-serif;color:#1e2421;background:#faf8f4;margin:0 auto;padding:32px;max-width:1280px}h1{margin:0}"
              "nav{display:flex;flex-wrap:wrap;gap:4px 20px;margin:12px 0 28px}nav h2{width:100%;margin:12px 0 0;font-size:16px}a{color:#2d6b4a;padding:6px 0}"
              "h3{margin:36px 0 10px;font-size:20px}.d{background:#fff;border-radius:12px;padding:20px;overflow-x:auto}.d>svg{display:block;margin:auto;height:auto}")
    (AQUI / "diagramas.html").write_text(
        f'<!DOCTYPE html>\n<html lang="es-MX"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
        f"<title>Diagramas de MiVaro</title><style>{estilo}</style></head><body>\n<h1>Diagramas de MiVaro</h1>\n"
        f"<p>Copia dibujada de los documentos. Se genera con generar.py --dibujar.</p>\n<nav>{indice}</nav>\n{cuerpo}</body></html>\n",
        encoding="utf-8", newline="\n")
    print(f"{len(lista)} diagramas dibujados")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    nuevo = diccionario()
    if "--revisar" in sys.argv:
        if not DICCIONARIO.exists() or DICCIONARIO.read_text(encoding="utf-8") != nuevo:
            fallas.append("5-diccionario-de-datos.md no está al día: corre python docs/tecnica/generar.py")
    else:
        DICCIONARIO.write_text(nuevo, encoding="utf-8", newline="\n")
    revisar_enlaces()
    revisar_ids()
    revisar_pruebas()
    revisar_puente()
    if "--dibujar" in sys.argv:
        dibujar()
    print("\n".join(fallas) if fallas else "Documentación técnica: todo bien")
    sys.exit(bool(fallas))
