"""Crea la plantilla y el ejemplo de la hoja: pip install openpyxl; python plantilla/crear.py

El formato lo leen la app (ArchivoExcel.kt) y apps-script/Codigo.gs: una pestaña por mes y movimientos desde la fila 7.
Los datos del ejemplo son inventados.
"""
import datetime as dt
import pathlib
import random

from openpyxl.worksheet.properties import PageSetupProperties
from openpyxl import Workbook
from openpyxl.chart import BarChart, Reference
from openpyxl.chart.shapes import GraphicalProperties
from openpyxl.drawing.line import LineProperties
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.worksheet.datavalidation import DataValidation

ANIO = 2027
MESES = ["Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio", "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"]
INGRESOS = ["Sueldo", "Ventas", "Regalos y apoyos", "Rendimientos", "Otros ingresos"]
EGRESOS = ["Comida", "Transporte y viajes", "Casa y servicios", "Saldo y recargas", "Salud", "Escuela y trámites",
           "Reparación y tecnología", "Personal y salidas", "Efectivo"]
GRUPOS = ["Casa y comida", "Salidas y transporte", "Escuela", "Salud", "Otros"]
LIBRES = 6  # renglones vacíos para categorías propias
PRIMERA, ULTIMA = 7, 299

VERDE, CREMA, TINTA, GRIS, LINEA = "2D6B4A", "FAF8F4", "1E2421", "525E58", "E3DDD2"
PESOS = '"$"#,##0.00;[Red]-"$"#,##0.00'


def letra(**k):
    return Font(name="Arial", **{"size": 11, "color": TINTA, **k})


def relleno(c):
    return PatternFill("solid", fgColor=c)


ABAJO = Border(bottom=Side(style="thin", color=LINEA))


def titulo(h, texto, nota):
    h.sheet_view.showGridLines = False
    h["A1"], h["A2"] = texto, nota
    h["A1"].font, h["A2"].font = letra(size=18, bold=True, color=VERDE), letra(color=GRIS)
    h.row_dimensions[1].height = 30


def encabezado(h, fila, textos, derecha=()):
    for i, t in enumerate(textos, 1):
        c = h.cell(fila, i, t)
        c.font, c.fill = letra(bold=True, color="FFFFFF"), relleno(VERDE)
        c.alignment = Alignment(horizontal="right" if i in derecha else "left", vertical="center")
    h.row_dimensions[fila].height = 22


def anchos(h, *a):
    for i, x in enumerate(a):
        h.column_dimensions[chr(65 + i)].width = x


def crear(nombre, movimientos):
    w = Workbook()
    w.calculation.fullCalcOnLoad = True
    r = w.active
    r.title = "Resumen"
    r.sheet_properties.tabColor = VERDE
    listas = w.create_sheet("Categorías")
    pestanas = [f"{m} {ANIO}" for m in MESES]

    titulo(listas, "Categorías y grupos", "Cámbialas o agrega las tuyas en los renglones vacíos. Aparecen en las listas de cada mes.")
    encabezado(listas, 4, ["Ingresos", "Gastos", "Grupos"])
    anchos(listas, 28, 28, 28)
    n = len(EGRESOS) + LIBRES
    for col, l in enumerate([INGRESOS, EGRESOS, GRUPOS], 1):
        for i in range(n):
            c = listas.cell(5 + i, col, l[i] if i < len(l) else None)
            c.font, c.border = letra(), ABAJO
    fin = 4 + n

    for i, p in enumerate(pestanas):
        h = w.create_sheet(p)
        titulo(h, p, "Anota desde la fila 7. Escribe el monto en Entró o en Salió, nunca en los dos.")
        anchos(h, 13, 34, 26, 14, 14, 15, 34, 24, 4, 4)
        for col, t in zip("BDEF", ["Saldo inicial", "Entró", "Salió", "Queda"]):
            h[f"{col}3"] = t
            h[f"{col}3"].font = letra(color=GRIS, size=10)
        h["B4"] = 0 if i == 0 else f"='{pestanas[i - 1]}'!F4"
        h["D4"], h["E4"], h["F4"] = f"=SUM(D{PRIMERA}:D{ULTIMA})", f"=SUM(E{PRIMERA}:E{ULTIMA})", "=B4+D4-E4"
        for col in "BDEF":
            c = h[f"{col}4"]
            c.font, c.number_format, c.fill = letra(size=14, bold=True), PESOS, relleno(CREMA)
            c.alignment = h[f"{col}3"].alignment = Alignment(horizontal="right")
        encabezado(h, 6, ["Fecha", "Concepto", "Categoría", "Entró", "Salió", "Queda", "Notas", "Grupo"], derecha=(4, 5, 6))
        h.freeze_panes = "A7"
        for f in range(PRIMERA, ULTIMA + 1):
            h[f"F{f}"] = f'=IF(AND(D{f}="",E{f}=""),"",$B$4+SUM(D$7:D{f})-SUM(E$7:E{f}))'
            for col in "ABCDEFGH":
                h[f"{col}{f}"].font = letra(color=GRIS if col in "FG" else TINTA)
                h[f"{col}{f}"].border = ABAJO
            h[f"A{f}"].number_format = "dd/mm/yyyy"
            h[f"A{f}"].alignment = Alignment(horizontal="left")
            for col in "DEF":
                h[f"{col}{f}"].number_format = PESOS
        rango = lambda c: f"'Categorías'!${c}$5:${c}${fin}"
        # Una sola lista con todas: el script busca aquí cómo se escribe cada categoría.
        for col, formula in [("C", f"='Categorías'!$E$5:$E${4 + 2 * n}"), ("H", "=" + rango("C"))]:
            v = DataValidation(type="list", formula1=formula, allow_blank=True, showErrorMessage=False)
            v.add(f"{col}{PRIMERA}:{col}{ULTIMA}")
            h.add_data_validation(v)
        v = DataValidation(type="decimal", operator="greaterThan", formula1="0", allow_blank=True, showErrorMessage=True,
                           errorTitle="Monto", error="Escribe un número mayor que cero, sin signo.")
        v.add(f"D{PRIMERA}:E{ULTIMA}")
        h.add_data_validation(v)
        for j, (fecha, concepto, categoria, entro, monto, grupo) in enumerate(m for m in movimientos if m[0].month == i + 1):
            f = PRIMERA + j
            h[f"A{f}"], h[f"B{f}"], h[f"C{f}"], h[f"H{f}"] = fecha, concepto, categoria, grupo or None
            h[f"{'D' if entro else 'E'}{f}"] = monto

    # Columna de apoyo: gastos y luego ingresos en una sola lista.
    listas["E4"] = "Todas"
    for i in range(2 * n):
        origen = f"B{5 + i}" if i < n else f"A{5 + i - n}"
        listas[f"E{5 + i}"] = f'=IF({origen}="","",{origen})'
    listas.column_dimensions["E"].hidden = True

    titulo(r, f"Resumen {ANIO}", "Se calcula solo con lo que anotes en cada mes.")
    encabezado(r, 4, ["Mes", "Empezó con", "Entró", "Salió", "Quedó"], derecha=(2, 3, 4, 5))
    for i, p in enumerate(pestanas):
        f = 5 + i
        r[f"A{f}"] = MESES[i]
        for col, de in zip("BCDE", "BDEF"):
            r[f"{col}{f}"] = f"='{p}'!{de}4"
    r["A17"], r["C17"], r["D17"] = "Total", "=SUM(C5:C16)", "=SUM(D5:D16)"
    for f in range(5, 18):
        for col in "ABCDE":
            c = r[f"{col}{f}"]
            c.font, c.border = letra(bold=f == 17), ABAJO
            if col != "A":
                c.number_format = PESOS
    r["A36"] = "Gastos por categoría"
    r["A36"].font = letra(size=14, bold=True, color=VERDE)
    encabezado(r, 37, ["Categoría"] + [m[:3] for m in MESES] + ["Total"], derecha=range(2, 15))
    for i in range(n):
        f = 38 + i
        r[f"A{f}"] = f"=IF('Categorías'!B{5 + i}=\"\",\"\",'Categorías'!B{5 + i})"
        for j, p in enumerate(pestanas):
            col = chr(66 + j)
            r[f"{col}{f}"] = f"=IF($A{f}=\"\",\"\",SUMIFS('{p}'!$E$7:$E$299,'{p}'!$C$7:$C$299,$A{f}))"
        r[f"N{f}"] = f'=IF($A{f}="","",SUM(B{f}:M{f}))'
        for col in "ABCDEFGHIJKLMN":
            c = r[f"{col}{f}"]
            c.font, c.border = letra(bold=col == "N"), ABAJO
            if col != "A":
                c.number_format = '"$"#,##0;[Red]-"$"#,##0;"-"'
                c.alignment = Alignment(horizontal="right")
    anchos(r, 28, *[14] * 13)
    g = BarChart()
    g.type, g.height, g.width, g.gapWidth = "col", 7.6, 24, 60
    g.add_data(Reference(r, min_col=3, max_col=4, min_row=4, max_row=16), titles_from_data=True)
    g.set_categories(Reference(r, min_col=1, min_row=5, max_row=16))
    for s, c in zip(g.series, [VERDE, "C98268"]):
        s.graphicalProperties.solidFill = c
    g.legend.position, g.legend.overlay = "t", False
    g.y_axis.majorGridlines.spPr = GraphicalProperties(ln=LineProperties(solidFill=LINEA))
    g.x_axis.delete = g.y_axis.delete = False
    g.y_axis.number_format = '"$"#,##0'
    r["A19"] = "Entró y salió cada mes"
    r["A19"].font = letra(size=14, bold=True, color=VERDE)
    r.add_chart(g, "A20")

    # Orden: resumen, meses y al final las categorías.
    w.move_sheet("Categorías", offset=12)
    w.properties.creator = "MiVaro"
    for hoja in w.worksheets:  # al imprimir, cada pestaña cabe a lo ancho
        hoja.sheet_properties.pageSetUpPr = PageSetupProperties(fitToPage=True)
        hoja.page_setup.orientation = 'landscape' if hoja.title == 'Resumen' else 'portrait'
        hoja.page_setup.fitToWidth = 1
        hoja.page_setup.fitToHeight = 1 if hoja.title == 'Resumen' else 0
    w.save(pathlib.Path(__file__).parent / nombre)


def ejemplo():
    azar = random.Random(7)
    habituales = [
        ("Tortillas y verdura", 0, 90, 260, 0), ("Pollo", 0, 95, 210, 0), ("Tacos", 0, 120, 320, 0), ("Pasajes", 1, 40, 120, 1),
        ("Taxi", 1, 60, 140, 1), ("Recarga", 3, 50, 100, 4), ("Farmacia", 4, 80, 420, 3), ("Cine", 7, 160, 380, 1),
        ("Copias y libros", 5, 60, 450, 2), ("Despensa", 0, 450, 900, 0),
    ]
    todos = []
    for mes in range(1, 7):
        d = lambda dia: dt.date(ANIO, mes, dia)
        todos += [(d(1), "Sueldo", "Sueldo", True, 6500, ""), (d(15), "Sueldo", "Sueldo", True, 6500, ""),
                  (d(3), "Renta", EGRESOS[2], False, 3200, GRUPOS[0]), (d(18), "Luz", EGRESOS[2], False, azar.randint(28, 46) * 10, GRUPOS[0])]
        if mes in (2, 5):
            todos.append((d(20), "Venta de ropa", "Ventas", True, azar.randint(4, 11) * 100, ""))
        if mes == 4:
            todos.append((d(9), "Viaje a la playa", EGRESOS[1], False, 3850, GRUPOS[1]))
        for _ in range(azar.randint(15, 21)):
            c, cat, a, b, g = azar.choice(habituales)
            todos.append((d(azar.randint(2, 28)), c, EGRESOS[cat], False, azar.randrange(a, b, 5), GRUPOS[g]))
    return sorted(todos, key=lambda m: (m[0], not m[3]))


crear("MiVaro-plantilla.xlsx", [])
crear("MiVaro-ejemplo.xlsx", ejemplo())
