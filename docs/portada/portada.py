"""Arma la portada del README, los tres pasos y la imagen para compartir, con las capturas de docs/capturas.

    python docs/portada/portada.py

Necesita Google Chrome y Pillow.
"""
import pathlib, shutil, subprocess, tempfile
from PIL import Image

AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parent.parent
CHROME = next(filter(None, [
    shutil.which('google-chrome'), shutil.which('chrome'),
    next((r for r in [r'C:\Program Files\Google\Chrome\Application\chrome.exe',
                      '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'] if pathlib.Path(r).exists()), None),
]), None)

ESTILO = '''
@font-face{font-family:Q;src:url(RAIZ/assets/fuentes/Quicksand.ttf);font-weight:300 700}
@font-face{font-family:M;src:url(RAIZ/assets/fuentes/Manrope.ttf);font-weight:200 800}
@font-face{font-family:P;src:url(RAIZ/assets/fuentes/Phosphor-Fill.ttf)}
body{margin:0;font-family:M;color:#1E2421;overflow:hidden}
.portada{width:1600px;height:800px;background:#2D6B4A;color:#fff;position:relative;overflow:hidden}
.portada .moneda{position:absolute;left:760px;top:-150px;width:1040px;height:1040px;border-radius:50%;background:#377A56}
.portada .marca{position:absolute;left:62px;top:70px;width:350px}
.portada h1{position:absolute;left:84px;top:236px;margin:0;font:700 82px/1.1 Q;letter-spacing:-1.5px}
.portada h1 b{color:#E3C467}
.portada p{position:absolute;left:88px;top:640px;margin:0;font:600 31px/1.4 M;color:#DBE8DF}
.tel{position:absolute;border-radius:42px;border:9px solid #14241B;background:#14241B;box-shadow:0 26px 54px #0c241866;overflow:hidden}
.tel img{width:100%;display:block;border-radius:33px}
.paso{width:640px;height:400px;background:#F1EDE4;position:relative;overflow:hidden}
.recorte{position:absolute;left:18px;right:18px;overflow:hidden;border-radius:26px;box-shadow:0 14px 34px #1e24212e}
.recorte img{position:absolute;left:0;width:604px}
.aviso{position:absolute;left:18px;right:18px;top:92px;box-sizing:border-box;background:#fff;border-radius:30px;padding:32px;box-shadow:0 14px 34px #1e24212e;display:flex;gap:24px}
.aviso i{flex:none;width:76px;height:76px;border-radius:50%;background:#274F7A;color:#fff;font:normal 42px/76px P;text-align:center}
.aviso b{font:700 38px/1.3 M;display:block;margin-bottom:6px}
.aviso span{font:500 34px/1.4 M;color:#525E58}
'''

def telefono(captura, izq, arriba, ancho, giro=0):
    return f'<div class=tel style="left:{izq}px;top:{arriba}px;width:{ancho}px;transform:rotate({giro}deg)"><img src="RAIZ/docs/capturas/{captura}.png"></div>'

def portada(titulo, pie):
    return ('<div class=portada><div class=moneda></div>'
            '<img class=marca src="RAIZ/docs/logo/horizontal-noche.svg">'
            f'<h1>{titulo}</h1><p>{pie}</p>'
            + telefono('tarjetas', 846, 214, 270, -5) + telefono('mes-oscuro', 1280, 214, 270, 5) + telefono('inicio', 1046, 74, 312) + '</div>')

def recorte(captura, y, alto, arriba):
    """[y] y [alto] van en puntos de la captura, que mide 400 de ancho."""
    e = 604 / 400
    return f'<div class=paso><div class=recorte style="top:{arriba}px;height:{alto * e:.0f}px"><img style="top:{-y * e:.0f}px" src="RAIZ/docs/capturas/{captura}.png"></div></div>'

ES = portada('Tu banco<br>te avisa.<br><b>MiVaro<br>lo anota.</b>', 'Solo si tú dices que sí.')
EN = portada('Your bank<br>alerts you.<br><b>MiVaro<br>logs it.</b>', 'Only if you say yes.')
IMAGENES = {
    'docs/portada/portada.png': (1600, 800, ES),
    'docs/portada/portada-en.png': (1600, 800, EN),
    'docs/portada/paso-1.png': (640, 400, '<div class=paso><div class=aviso><i>&#xe0b4;</i><div><b>Tu banco</b><span>Compraste con tu tarjeta $85.00 en DIDI</span></div></div></div>'),
    'docs/portada/paso-2.png': (640, 400, recorte('inicio', 414, 196, 52)),
    'docs/portada/paso-3.png': (640, 400, recorte('inicio', 50, 140, 94)),
    'docs/logo/png/social.png': (1280, 640, f'<div style="zoom:.8">{ES}</div>'),
}

if __name__ == '__main__':
    if not CHROME:
        raise SystemExit('Falta Google Chrome')
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        t = pathlib.Path(t)
        for salida, (ancho, alto, cuerpo) in IMAGENES.items():
            html = t / 'p.html'
            html.write_text(f'<!doctype html><meta charset=utf-8><style>{ESTILO}</style>{cuerpo}'.replace('RAIZ', RAIZ.resolve().as_uri()), encoding='utf-8')
            foto = t / 'p.png'
            foto.unlink(missing_ok=True)
            subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', f'--user-data-dir={t / "perfil"}',
                            '--force-device-scale-factor=1', f'--window-size={ancho},{alto + 200}', f'--screenshot={foto}', html.as_uri()],
                           check=True, capture_output=True, timeout=60)
            Image.open(foto).convert('RGB').crop((0, 0, ancho, alto)).save(RAIZ / salida, optimize=True)
            print(salida, (RAIZ / salida).stat().st_size // 1024, 'KB')
