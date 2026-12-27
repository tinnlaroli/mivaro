"""Dibuja los pasos de las guías. Las pantallas de MiVaro salen de docs/capturas; las de otros sitios son dibujos.

    python docs/guias/ilustrar.py

Necesita Google Chrome y Pillow.
"""
import pathlib, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parent.parent
sys.path.insert(0, str(RAIZ / 'docs' / 'portada'))
from portada import CHROME, ESTILO, telefono  # noqa: E402

ANCHO, ALTO = 1200, 600
MAS = '''
.l{width:1200px;height:600px;background:#F1EDE4;position:relative;overflow:hidden;font:500 22px/1.4 M}
.v{position:absolute;background:#fff;border-radius:20px;box-shadow:0 16px 40px #1e24212b;overflow:hidden}
.v>header{height:52px;background:#E4DFD3;display:flex;align-items:center;gap:9px;padding:0 20px;font:700 20px M;color:#525E58}
.v>header u{width:13px;height:13px;border-radius:50%;background:#B9B4A7}
.v>header span{margin-left:10px}
.barra{display:flex;gap:34px;padding:14px 26px;border-bottom:2px solid #E9E5DB;color:#525E58;font-size:21px}
.barra b{color:#1F5A3C;background:#DBE8DF;border-radius:8px;padding:3px 12px;margin:-3px -12px}
table{border-collapse:collapse;width:100%;font-size:20px}td,th{border:1px solid #E2DDD1;padding:9px 14px;text-align:left}th{background:#2D6B4A;color:#fff}
td.n{text-align:right}
.b{background:#2D6B4A;color:#fff;border-radius:12px;padding:10px 24px;font:700 22px M;display:inline-block}
.b.s{background:#DBE8DF;color:#1F5A3C}
.c{border:2px solid #CFC9BB;border-radius:12px;padding:12px 18px;margin:6px 0 18px;display:flex;justify-content:space-between}
.c.si{border-color:#2D6B4A;background:#EFF6F1;font-weight:700}
.et{color:#525E58;font-size:19px}
pre{margin:0;font:500 20px/1.6 Consolas,monospace;color:#3B4A42}pre i{color:#8A5A00;font-style:normal}pre b{color:#1F5A3C}
.m{position:absolute;width:50px;height:50px;border-radius:50%;background:#E3C467;border:4px solid #fff;color:#1E2421;font:700 27px/50px Q;text-align:center;box-shadow:0 5px 14px #1e242140}
.p{font-family:P;font-style:normal;font-weight:400}
.t{position:absolute;font:700 25px/1.35 Q;color:#1F5A3C}
.tapa{letter-spacing:3px;color:#8A8F89}
'''
FLECHA = '<svg style="position:absolute;left:{0}px;top:{1}px" width="90" height="50"><path d="M4 25H78M58 6l22 19-22 19" fill="none" stroke="#2D6B4A" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/></svg>'

def ventana(x, y, ancho, alto, titulo, cuerpo):
    return f'<div class=v style="left:{x}px;top:{y}px;width:{ancho}px;height:{alto}px"><header><u></u><u></u><u></u><span>{titulo}</span></header>{cuerpo}</div>'

def marca(n, x, y):
    return f'<div class=m style="left:{x}px;top:{y}px">{n}</div>'

def texto(x, y, ancho, s):
    return f'<div class=t style="left:{x}px;top:{y}px;width:{ancho}px">{s}</div>'

def flecha(x, y):
    return FLECHA.format(x, y)

FILAS = [('02/01', 'Sueldo', 'Sueldo', '$5,200', ''), ('03/01', 'Despensa', 'Comida', '', '$640'), ('04/01', 'Taxi', 'Transporte', '', '$85'),
         ('05/01', 'Farmacia', 'Salud', '', '$210'), ('06/01', 'Cine', 'Salidas', '', '$180')]
TABLA = ('<table><tr><th>Fecha<th>Concepto<th>Categoría<th>Entró<th>Salió</tr>'
         + ''.join(f'<tr><td>{a}<td>{b}<td>{c}<td class=n>{d}<td class=n>{e}</tr>' for a, b, c, d, e in FILAS) + '</table>')
MENU = '<div class=barra><span>Archivo</span><span>Editar</span><span>Ver</span><span>Insertar</span><span>Datos</span>{}</div>'

IMAGENES = {
    'traer': (ventana(40, 84, 690, 432, 'Tus cuentas en Excel', TABLA + '<div style="padding:22px 24px" class=et>Enero &nbsp; Febrero &nbsp; Marzo &nbsp; Resumen</div>')
              + flecha(744, 275) + telefono('importar', 846, -92, 320)),
    'hoja-1': ventana(100, 60, 1000, 480, 'Tu hoja en Google Sheets', MENU.format('<b>Extensiones</b>') + TABLA)
              + f'<div class=v style="left:640px;top:168px;width:330px;height:158px;padding:14px 0"><div style="padding:12px 26px">Complementos</div><div style="padding:12px 26px">Macros</div><div style="padding:12px 26px;background:#DBE8DF;color:#1F5A3C;font-weight:700">Apps Script</div></div>'
              + marca(1, 722, 92) + marca(2, 900, 286),
    'hoja-2': ventana(100, 60, 1000, 480, 'Apps Script', '<div class=barra><b><i class=p>&#xe248;</i> Guardar</b><span style="margin-left:58px">Ejecutar</span><span>Depurar</span></div>'
              '<div style="display:flex"><div style="width:220px;padding:22px 24px;border-right:2px solid #E9E5DB" class=et>Archivos<br><br><b style="color:#1F5A3C">Codigo.gs</b></div>'
              '<pre style="padding:20px 26px"><i>/** El script de MiVaro */</i>\n<b>function</b> doPost(e) {\n  ...\n}\n\n<b>function</b> mostrarCodigo() {\n  ...\n}</pre></div>')
              + marca(1, 730, 232) + texto(730, 296, 340, 'Borra lo que haya y pega el script completo') + marca(2, 262, 104),
    'hoja-3': ventana(56, 60, 400, 300, 'Apps Script', '<div style="padding:22px 26px"><div style="text-align:right"><span class=b>Implementar</span></div><div class="c si" style="margin-top:20px">Nueva implementación</div><div class=c>Gestionar implementaciones</div></div>')
              + flecha(478, 190)
              + ventana(590, 34, 554, 532, 'Nueva implementación', '<div style="padding:18px 30px"><span class=et>Tipo</span><div class="c si">Aplicación web</div>'
                '<span class=et>Ejecutar como</span><div class="c si">Yo</div><span class=et>Quién tiene acceso</span><div class="c si">Cualquier usuario</div>'
                '<div style="text-align:right"><span class=b>Implementar</span></div></div>')
              + marca(1, 184, 128) + marca(2, 408, 200) + marca(3, 1070, 140) + marca(4, 1070, 256) + marca(5, 1070, 372) + marca(6, 868, 446),
    'hoja-4': ventana(100, 60, 1000, 480, 'Apps Script', '<div class=barra><span>Guardar</span><b><i class=p>&#xe3d0;</i> Ejecutar</b><span style="margin-left:44px;visibility:hidden"></span><span style="border:2px solid #CFC9BB;border-radius:8px;padding:1px 14px;margin:-3px 0">mostrarCodigo</span></div>'
              '<pre style="padding:20px 26px"><b>function</b> mostrarCodigo() {\n  ...\n}</pre>'
              '<div style="background:#F7F5EF;border-top:2px solid #E9E5DB;padding:18px 26px;height:200px"><span class=et>Registro de ejecución</span><pre style="margin-top:8px">Código para la app:\nhttps://script.google.com/.../exec#<span class=tapa>••••••••••••</span></pre></div>')
              + marca(1, 640, 104) + marca(2, 374, 104) + marca(3, 760, 396) + texto(826, 400, 250, 'Cópialo completo, con el #'),
    'hoja-5': texto(56, 210, 310, 'Pega el código en Ajustes &gt; Hoja de Google y toca Conectar') + telefono('hoja', 396, 40, 320) + flecha(744, 275) + telefono('hoja-lista', 846, 40, 320),
    'hoja-nueva-version': ventana(56, 60, 400, 320, 'Apps Script', '<div style="padding:22px 26px"><div style="text-align:right"><span class=b>Implementar</span></div><div class=c style="margin-top:20px">Nueva implementación</div><div class="c si" style="font-size:20px;white-space:nowrap">Gestionar implementaciones</div></div>')
              + flecha(478, 190)
              + ventana(590, 84, 554, 400, 'Gestionar implementaciones', '<div style="padding:20px 30px"><div style="display:flex;justify-content:space-between"><b>La que ya tienes</b><span class="b s"><i class=p>&#xe3b4;</i> Editar</span></div>'
                '<div style="height:16px"></div><span class=et>Versión</span><div class="c si">Nueva versión</div><div style="text-align:right;margin-top:26px"><span class=b>Implementar</span></div></div>')
              + marca(1, 184, 128) + marca(2, 408, 272) + marca(3, 914, 152) + marca(4, 1070, 262) + marca(5, 868, 342),
    'acciones-1': ventana(60, 74, 500, 440, 'databursatil.com', '<div style="padding:26px 34px"><b style="font:700 28px Q">Crea tu cuenta</b><div style="height:14px"></div><span class=et>Correo</span><div class=c>tu correo</div><span class=et>Contraseña</span><div class=c><span class=tapa>••••••••</span></div><span class=b>Registrarme</span></div>')
              + flecha(582, 275)
              + ventana(690, 114, 450, 340, 'Dashboard', '<div style="padding:30px 34px"><span class=et>Tu token</span><div class="c si"><span class=tapa>••••••••••••••</span></div><span class="b s"><i class=p>&#xe1ca;</i> Copiar</span></div>')
              + marca(1, 290, 430) + marca(2, 880, 296),
    'acciones-2': texto(56, 210, 310, 'Pégalo en Ajustes &gt; Precios de acciones y toca Conectar') + telefono('bolsa', 396, 40, 320) + flecha(744, 275) + telefono('bolsa-lista', 846, 40, 320),
    'acciones-3': texto(56, 170, 320, 'En Cartera &gt; Inversiones, toca la lupa y busca.<br><br>Toca un resultado para ver su precio y su historial.') + telefono('buscar', 420, 40, 320) + telefono('accion', 826, 40, 320),
}

def dibujar(par):
    nombre, cuerpo = par
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        t = pathlib.Path(t)
        html, foto = t / 'p.html', t / 'p.png'
        html.write_text(f'<!doctype html><meta charset=utf-8><style>{ESTILO}{MAS}</style><div class=l>{cuerpo}</div>'.replace('RAIZ', RAIZ.resolve().as_uri()), encoding='utf-8')
        subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', f'--user-data-dir={t / "perfil"}', '--force-device-scale-factor=1',
                        f'--window-size={ANCHO},{ALTO + 200}', f'--screenshot={foto}', html.as_uri()], check=True, capture_output=True, timeout=60)
        salida = AQUI / f'{nombre}.png'
        Image.open(foto).convert('RGB').crop((0, 0, ANCHO, ALTO)).quantize(128).save(salida, optimize=True)
        return f'{salida.name} {salida.stat().st_size // 1024} KB'

if __name__ == '__main__':
    if not CHROME:
        raise SystemExit('Falta Google Chrome')
    with ThreadPoolExecutor(3) as h:
        print(*h.map(dibujar, IMAGENES.items()), sep='\n')
