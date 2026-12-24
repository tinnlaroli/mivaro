import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Dibujos para el fondo de una tarjeta: el nombre que se guarda, cómo se llama en pantalla y su trazo.
/// Todos van en blanco muy tenue para que el texto se siga leyendo, y con más fuerza a la derecha.
const disenosTarjeta = <String, (String, void Function(Canvas, Size))>{
  'monedas': ('Monedas', _monedas),
  'olas': ('Olas', _olas),
  'cerros': ('Cerros', _cerros),
  'sol': ('Sol', _sol),
  'greca': ('Greca', _greca),
  'petate': ('Petate', _petate),
  'confeti': ('Confeti', _confeti),
  'liso': ('Liso', _liso),
};

Paint _tinta(double a) => Paint()..color = Colors.white.withValues(alpha: a);
Paint _trazo(double a, double ancho) => _tinta(a)
  ..style = PaintingStyle.stroke
  ..strokeWidth = ancho
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// La moneda del logo entrando por una orilla.
void _monedas(Canvas c, Size s) {
  final centro = Offset(s.width * .86, s.height * .92);
  c.drawCircle(centro, s.height * .62, _tinta(.07));
  c.drawCircle(centro, s.height * .38, _tinta(.07));
}

void _olas(Canvas c, Size s) {
  for (var i = 0; i < 4; i++) {
    final y = s.height * (.4 + i * .17), alto = s.height * .09;
    final p = Path()..moveTo(0, s.height)..lineTo(0, y);
    for (var x = 0.0; x <= s.width + 4; x += 4) {
      p.lineTo(x, y - alto * math.sin(x / s.width * math.pi * 3 + i * 1.3));
    }
    c.drawPath(p..lineTo(s.width, s.height)..close(), _tinta(.045));
  }
}

void _cerros(Canvas c, Size s) {
  c.drawCircle(Offset(s.width * .8, s.height * .42), s.height * .13, _tinta(.12));
  for (final (l, a) in const [
    ([(.18, 1.0), (.5, .5), (.62, .66), (.78, .46), (1.0, .7), (1.0, 1.0)], .06),
    ([(.42, 1.0), (.7, .66), (.8, .78), (.94, .6), (1.0, .66), (1.0, 1.0)], .08),
  ]) {
    c.drawPath(Path()..addPolygon([for (final (x, y) in l) Offset(x * s.width, y * s.height)], true), _tinta(a));
  }
}

/// Rayos que salen de la esquina de abajo.
void _sol(Canvas c, Size s) {
  final centro = Offset(s.width * .94, s.height * 1.02), lejos = s.width + s.height;
  c.drawCircle(centro, s.height * .3, _tinta(.09));
  const rayos = 9;
  final paso = math.pi * .62 / rayos;
  final p = Path();
  for (var i = 0; i < rayos; i++) {
    final a = math.pi * .98 + i * paso;
    p.addPolygon([
      centro + Offset.fromDirection(a, s.height * .38),
      centro + Offset.fromDirection(a, lejos),
      centro + Offset.fromDirection(a + paso * .5, lejos),
      centro + Offset.fromDirection(a + paso * .5, s.height * .38),
    ], true);
  }
  c.drawPath(p, _tinta(.055));
}

/// Escalones con su espiral, como en Mitla.
void _greca(Canvas c, Size s) {
  final u = s.height * .052;
  final p = Path();
  for (var x = s.width - u * 9.5; x > -u * 9; x -= u * 9) {
    for (final (i, (dx, dy)) in const [(0, 6), (1, 6), (1, 4), (2, 4), (2, 2), (3, 2), (3, 0), (8, 0), (8, 5), (5, 5), (5, 2.5), (6.5, 2.5)].indexed) {
      final o = Offset(x + dx * u, s.height * .29 + dy * u);
      i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
    }
    p..moveTo(x, s.height * .29 + 6 * u)..lineTo(x + u * 9, s.height * .29 + 6 * u);
  }
  c.drawPath(p, _trazo(.11, u * .55)..strokeJoin = StrokeJoin.miter);
}

/// Tejido de palma: pares de tiras que se cruzan.
void _petate(Canvas c, Size s) {
  final u = s.height * .13, p = Path();
  for (var f = 0; f * u < s.height + u; f++) {
    for (var k = 0; k * u < s.width + u; k++) {
      final o = Offset(k * u, f * u);
      for (final d in const [.28, .72]) {
        if ((f + k).isEven) {
          p..moveTo(o.dx + u * .1, o.dy + u * d)..lineTo(o.dx + u * .9, o.dy + u * d);
        } else {
          p..moveTo(o.dx + u * d, o.dy + u * .1)..lineTo(o.dx + u * d, o.dy + u * .9);
        }
      }
    }
  }
  c.drawPath(p, _trazo(.075, u * .16));
}

void _confeti(Canvas c, Size s) {
  final azar = math.Random(7), u = s.height * .034;
  for (var f = 0; f < 6; f++) {
    for (var k = 0; k < 10; k++) {
      final o = Offset((k + .2 + azar.nextDouble() * .6) * s.width / 10, (f + .2 + azar.nextDouble() * .6) * s.height / 6);
      final tinta = _tinta(.05 + .1 * o.dx / s.width);
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(azar.nextDouble() * math.pi);
      switch ((f + k) % 3) {
        case 0:
          c.drawCircle(Offset.zero, u, tinta);
        case 1:
          c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: u * 3.4, height: u * 1.1), Radius.circular(u)), tinta);
        default:
          c.drawPath(Path()..addPolygon([Offset(0, -u * 1.3), Offset(u * 1.2, u * .9), Offset(-u * 1.2, u * .9)], true), tinta);
      }
      c.restore();
    }
  }
}

void _liso(Canvas c, Size s) {}

/// Fondo de una tarjeta: su color, su dibujo y una orilla clara que la separa de las demás y del fondo oscuro.
class Cara extends CustomPainter {
  final Color color;
  final String diseno;
  final double radio;
  const Cara(this.color, this.diseno, {this.radio = 18});

  @override
  void paint(Canvas canvas, Size size) {
    final forma = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radio));
    canvas.save();
    canvas.clipRRect(forma);
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    // Uno de una versión más nueva se ve como el de siempre.
    (disenosTarjeta[diseno] ?? disenosTarjeta['monedas']!).$2(canvas, size);
    canvas.restore();
    canvas.drawRRect(forma.deflate(.5), _trazo(.22, 1));
  }

  @override
  bool shouldRepaint(Cara o) => o.color != color || o.diseno != diseno || o.radio != radio;
}
