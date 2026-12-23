import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'tema.dart';

/// Trazos de docs/logo/vertical.svg, en sus mismas unidades.
const _bolsillo =
    'M199.58 118A18 18 0 0 1 217.58 100L246.96 100A8 8 0 0 1 253.89 104L294.38 174.14A6 6 0 0 0 304.78 174.14L345.27 104A8 8 0 0 1 352.2 100L381.58 100A18 18 0 0 1 399.58 118L399.58 174A56 56 0 0 1 343.58 230L255.58 230A56 56 0 0 1 199.58 174Z';
const _letras = [
  'M42.77 282.33Q45.08 282.33 47.64 283.57Q50.2 284.81 51.52 286.79L91.61 348.5L83.36 348.17L124.45 286.79Q127.58 282.33 132.53 282.33Q136.5 282.33 139.63 285.14Q142.77 287.94 142.77 292.4V387.93Q142.77 392.22 139.96 395.11Q137.16 398 132.53 398Q127.91 398 125.03 395.11Q122.14 392.22 122.14 387.93V310.22L128.57 311.7L94.91 363.02Q93.43 364.83 91.2 366.15Q88.97 367.47 86.66 367.31Q84.52 367.47 82.29 366.15Q80.06 364.83 78.58 363.02L47.06 313.19L51.35 304.44V387.93Q51.35 392.22 48.71 395.11Q46.07 398 41.78 398Q37.66 398 35.02 395.11Q32.38 392.22 32.38 387.93V292.4Q32.38 288.27 35.43 285.3Q38.48 282.33 42.77 282.33Z',
  'M183.51 387.93Q183.51 392.22 180.71 395.11Q177.9 398 173.61 398Q169.32 398 166.52 395.11Q163.71 392.22 163.71 387.93V319.79Q163.71 315.5 166.52 312.61Q169.32 309.72 173.61 309.72Q177.9 309.72 180.71 312.61Q183.51 315.5 183.51 319.79Z',
  'M288.78 282.17Q292.9 282.17 295.95 284.89Q299.01 287.61 299.01 291.74Q299.01 293.88 298.02 296.19L257.26 391.56Q255.78 394.86 253.05 396.43Q250.33 398 247.52 398Q244.88 397.83 242.41 396.27Q239.93 394.7 238.61 391.73L197.86 296.03Q197.36 295.04 197.2 293.96Q197.03 292.89 197.03 291.9Q197.03 287.12 200.5 284.56Q203.96 282 207.1 282Q213.37 282 216.17 288.44L252.31 373.41L246.53 373.58L279.7 288.44Q282.51 282.17 288.78 282.17Z',
  'M385.96 308.07Q390.25 308.07 393.05 310.88Q395.86 313.68 395.86 318.14V387.93Q395.86 392.22 393.05 395.11Q390.25 398 385.96 398Q381.67 398 378.86 395.11Q376.06 392.22 376.06 387.93V379.85L379.69 381.33Q379.69 383.48 377.38 386.53Q375.07 389.58 371.11 392.55Q367.15 395.52 361.78 397.59Q356.42 399.65 350.15 399.65Q338.76 399.65 329.52 393.79Q320.28 387.93 314.92 377.62Q309.56 367.31 309.56 353.94Q309.56 340.41 314.92 330.1Q320.28 319.79 329.36 313.93Q338.43 308.07 349.49 308.07Q356.58 308.07 362.52 310.22Q368.47 312.36 372.84 315.66Q377.21 318.96 379.6 322.34Q382 325.73 382 328.04L376.06 330.18V318.14Q376.06 313.85 378.86 310.96Q381.67 308.07 385.96 308.07ZM352.62 381.5Q359.88 381.5 365.33 377.87Q370.78 374.24 373.83 367.97Q376.88 361.7 376.88 353.94Q376.88 346.02 373.83 339.75Q370.78 333.48 365.33 329.85Q359.88 326.22 352.62 326.22Q345.53 326.22 340.08 329.85Q334.64 333.48 331.59 339.75Q328.53 346.02 328.53 353.94Q328.53 361.7 331.59 367.97Q334.64 374.24 340.08 377.87Q345.53 381.5 352.62 381.5Z',
  'M426.21 398Q421.92 398 419.11 395.11Q416.31 392.22 416.31 387.93V319.79Q416.31 315.5 419.11 312.61Q421.92 309.72 426.21 309.72Q430.5 309.72 433.3 312.61Q436.11 315.5 436.11 319.79V335.3L434.95 324.24Q436.77 320.28 439.66 317.23Q442.54 314.18 446.17 312.11Q449.8 310.05 453.93 309.06Q458.05 308.07 462.18 308.07Q467.13 308.07 470.51 310.88Q473.89 313.68 473.89 317.48Q473.89 322.92 471.09 325.31Q468.28 327.71 464.98 327.71Q461.85 327.71 459.29 326.55Q456.73 325.4 453.43 325.4Q450.46 325.4 447.41 326.8Q444.36 328.2 441.8 331.17Q439.24 334.14 437.68 338.51Q436.11 342.89 436.11 348.83V387.93Q436.11 392.22 433.3 395.11Q430.5 398 426.21 398Z',
  'M572.56 353.94Q572.56 367.47 566.54 377.79Q560.51 388.1 550.37 393.87Q540.22 399.65 527.68 399.65Q515.14 399.65 504.99 393.87Q494.84 388.1 488.82 377.79Q482.8 367.47 482.8 353.94Q482.8 340.41 488.82 330.1Q494.84 319.79 504.99 313.93Q515.14 308.07 527.68 308.07Q540.22 308.07 550.37 313.93Q560.51 319.79 566.54 330.1Q572.56 340.41 572.56 353.94ZM552.76 353.94Q552.76 345.53 549.38 339.34Q545.99 333.15 540.3 329.69Q534.61 326.22 527.68 326.22Q520.75 326.22 515.05 329.69Q509.36 333.15 505.98 339.34Q502.6 345.53 502.6 353.94Q502.6 362.19 505.98 368.38Q509.36 374.57 515.05 378.03Q520.75 381.5 527.68 381.5Q534.61 381.5 540.3 378.03Q545.99 374.57 549.38 368.38Q552.76 362.19 552.76 353.94Z',
];
const _eje = 299.58, _base = 230.0, _reposo = 75.14, _radio = 42.0;
const _punto = Offset(248.02, 296.85), _radioPunto = 12.3;

/// Un dp por cada _escala unidades. Igual que en ic_inicio.xml: el bolsillo que deja Android es el mismo que sigue aquí.
const _escala = .5625, _centroBolsillo = 165.0, _centroLogo = 216.0;

/// Segundos: la entrada completa, y cuándo empieza a saltar la moneda si todavía falta.
const duracionEntrada = 1.75;
const _espera = 1.95, _ciclo = 1.05;

Path _trazo(String d) {
  final p = Path();
  final partes = RegExp(r'[A-Z]|-?[\d.]+').allMatches(d).map((m) => m[0]!).toList();
  var i = 0, x = 0.0, y = 0.0;
  double n() => double.parse(partes[i++]);
  while (i < partes.length) {
    switch (partes[i++]) {
      case 'M':
        p.moveTo(x = n(), y = n());
      case 'L':
        p.lineTo(x = n(), y = n());
      case 'H':
        p.lineTo(x = n(), y);
      case 'V':
        p.lineTo(x, y = n());
      case 'Q':
        p.quadraticBezierTo(n(), n(), x = n(), y = n());
      case 'A':
        final r = Radius.elliptical(n(), n());
        i += 2; // giro y arco largo: siempre 0 en el logo
        final horario = n() == 1;
        p.arcToPoint(Offset(x = n(), y = n()), radius: r, clockwise: horario);
      case 'Z':
        p.close();
    }
  }
  return p;
}

final _pathBolsillo = _trazo(_bolsillo);
final _pathLetras = [for (final l in _letras) _trazo(l)];

/// Avance de 0 a 1 entre dos momentos.
double _tramo(double t, double de, double a) => ((t - de) / (a - de)).clamp(0.0, 1.0);

/// Salto con gravedad: 0 en los extremos y 1 a la mitad.
double _salto(double u) => 4 * u * (1 - u);

/// Moneda que gira sobre su eje vertical. De lado se le ve el canto.
void _moneda(Canvas canvas, Color moneda, Offset c, double r, double giro) {
  final ancho = math.cos(giro), canto = math.sin(giro) * r * .2;
  final oscuro = Color.lerp(moneda, Colors.black, .28)!;
  final cara = Rect.fromCenter(center: c.translate(canto / 2, 0), width: 2 * r * ancho.abs(), height: 2 * r);
  if (canto.abs() > .05) {
    final atras = cara.translate(-canto, 0);
    final lado = Paint()..color = oscuro;
    canvas
      ..drawOval(atras, lado)
      ..drawRect(Rect.fromLTRB(math.min(c.dx - canto / 2, c.dx + canto / 2), c.dy - r, math.max(c.dx - canto / 2, c.dx + canto / 2), c.dy + r), lado);
  }
  canvas.drawOval(cara, Paint()..color = Color.lerp(moneda, Colors.white, .3 * (1 - ancho.abs()))!);
}

/// Cuánto se aplasta el bolsillo tras un golpe, como un resorte que se calma.
double _golpe(double t, double cuando, double fuerza) {
  final d = t - cuando;
  return d < 0 || d > .8 ? 0 : fuerza * math.exp(-7 * d) * math.cos(22 * d);
}

/// Dibuja el logo en el segundo [t] de su animación.
class PintorLogo extends CustomPainter {
  final ValueNotifier<double> t;
  final ColorScheme colores;
  final Color moneda;
  final bool conNombre;
  PintorLogo({required this.t, required this.colores, required this.moneda, this.conNombre = true}) : super(repaint: t);

  @override
  void paint(Canvas canvas, Size size) {
    final t = this.t.value;
    final k = conNombre ? math.min(_escala, (size.width - 16) / 599) : size.height / 256;
    final sube = conNombre ? Curves.easeInOutCubic.transform(_tramo(t, .5, 1.1)) : 0.0;
    final centro = conNombre ? _centroBolsillo + (_centroLogo - _centroBolsillo) * sube : 128.0;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(k)
      ..translate(-_eje, -centro);

    // Moneda grande: cae girando, rebota y se acomoda. Después salta mientras se espera.
    var y = _reposo, giro = 0.0, aplasta = 0.0;
    if (t < .44) {
      final u = _tramo(t, .06, .44);
      final arriba = centro - size.height / 2 / k - 2 * _radio;
      y = arriba + (98 - arriba) * u * u;
      giro = 3 * math.pi * (1 - u);
    } else if (t < .88) {
      final u = _tramo(t, .44, .88);
      y = 98 + (_reposo - 98) * u - 104 * _salto(u);
      giro = 2 * math.pi * Curves.easeOut.transform(u);
    } else if (t < 1.06) {
      y = _reposo - 9 * _salto(_tramo(t, .88, 1.06));
    }
    aplasta = _golpe(t, .44, .17) + _golpe(t, .88, .07);
    if (t > _espera) {
      final vuelta = (t - _espera) % _ciclo;
      final u = _tramo(vuelta, .14, .74);
      y = _reposo - 92 * _salto(u);
      giro = 2 * math.pi * Curves.easeInOut.transform(u);
      aplasta = .06 * math.sin(math.pi * _tramo(vuelta, 0, .2)) + _golpe(vuelta, .74, .1);
    }
    _moneda(canvas, moneda, Offset(_eje, y + aplasta * 60), _radio, giro);

    canvas
      ..save()
      ..translate(_eje, _base)
      ..scale(1 + aplasta * .6, 1 - aplasta)
      ..translate(-_eje, -_base)
      ..drawPath(_pathBolsillo, Paint()..color = colores.primary)
      ..restore();
    if (!conNombre) return;

    for (final (i, letra) in _pathLetras.indexed) {
      final u = _tramo(t, .66 + i * .055, 1.04 + i * .055);
      if (u == 0) continue;
      canvas
        ..save()
        ..translate(0, 46 * (1 - Curves.easeOutBack.transform(u)))
        ..drawPath(letra, Paint()..color = colores.onSurface.withValues(alpha: Curves.easeOut.transform(u)))
        ..restore();
    }

    // Moneda chica: sale del bolsillo y cae en la V como el punto de la i.
    if (t >= .9) {
      final u = _tramo(t, .9, 1.38), rebote = _tramo(t, 1.38, 1.56);
      final p = Offset(
        // Se abre hacia la izquierda para no taparse con la moneda grande.
        _eje + (_punto.dx - _eje) * u - 78 * _salto(u),
        118 + (_punto.dy - 118) * u - 150 * _salto(u) - 14 * _salto(rebote),
      );
      _moneda(canvas, moneda, p, _radioPunto * (.5 + .5 * _tramo(u, 0, .35)), 2 * math.pi * u);
    }
  }

  @override
  bool shouldRepaint(PintorLogo o) => o.colores != colores || o.moneda != moneda;
}

/// Logo animado. Con [conNombre] hace la entrada completa; sin él es el indicador de carga de las pantallas.
class LogoAnimado extends StatefulWidget {
  final bool conNombre;

  /// Se llama una vez, cuando termina la entrada.
  final VoidCallback? alEntrar;
  const LogoAnimado({super.key, this.conNombre = false, this.alEntrar});

  @override
  State<LogoAnimado> createState() => _LogoAnimadoState();
}

class _LogoAnimadoState extends State<LogoAnimado> with SingleTickerProviderStateMixin {
  late final t = ValueNotifier(widget.conNombre ? 0.0 : _espera);
  late final Ticker reloj = createTicker(avanzar);
  bool entro = false;

  void avanzar(Duration d) {
    t.value = (widget.conNombre ? 0 : _espera) + d.inMicroseconds / 1e6;
    if (t.value >= duracionEntrada) avisar();
  }

  void avisar() {
    if (entro) return;
    entro = true;
    widget.alEntrar?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Con "Quitar animaciones" el logo aparece completo y quieto.
    if (MediaQuery.disableAnimationsOf(context)) {
      reloj.stop();
      t.value = duracionEntrada;
      WidgetsBinding.instance.addPostFrameCallback((_) => avisar());
    } else if (!reloj.isActive) {
      reloj.start();
    }
  }

  @override
  void dispose() {
    reloj.dispose();
    t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dibujo = CustomPaint(
      size: widget.conNombre ? Size.infinite : const Size.square(96),
      painter: PintorLogo(
        t: t,
        colores: Theme.of(context).colorScheme,
        moneda: Tonos.de(context).ahorro,
        conNombre: widget.conNombre,
      ),
    );
    return Semantics(label: 'Cargando', child: RepaintBoundary(child: dibujo));
  }
}

/// El logo horizontal como título. Sus monedas saltan al verse por primera vez, al tocarlo y cuando cambia [pulso].
class LogoTitulo extends StatefulWidget {
  final Color color;
  final Object? pulso;
  const LogoTitulo({super.key, required this.color, this.pulso});

  @override
  State<LogoTitulo> createState() => _LogoTituloState();
}

class _LogoTituloState extends State<LogoTitulo> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500), value: 1);
  bool visto = false;

  void saltar() {
    if (!MediaQuery.disableAnimationsOf(context)) a.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (visto || !TickerMode.valuesOf(context).enabled) return;
    visto = true;
    saltar();
  }

  @override
  void didUpdateWidget(LogoTitulo o) {
    super.didUpdateWidget(o);
    if (o.pulso != widget.pulso) saltar();
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'MiVaro',
        header: true,
        child: GestureDetector(
          excludeFromSemantics: true,
          onTap: saltar,
          child: RepaintBoundary(child: CustomPaint(size: _PintorTitulo.tamano, painter: _PintorTitulo(a, widget.color, const Color(0xFFE3B341)))),
        ),
      );
}

class _PintorTitulo extends CustomPainter {
  /// El nombre se corre a la derecha del bolsillo, sin cambiar su escala.
  static const _orilla = 199.58, _arriba = 33.14, _alto = 196.86, _corre = Offset(410, -176);
  static const tamano = Size((572.56 + 410 - _orilla) * 34 / _alto, 34);
  final Animation<double> a;
  final Color color, moneda;
  const _PintorTitulo(this.a, this.color, this.moneda) : super(repaint: a);

  @override
  void paint(Canvas canvas, Size s) {
    // Segundos; al terminar todo queda en su lugar.
    final t = a.value * 1.5, k = s.height / _alto;
    final grande = _tramo(t, .1, .6), chica = _tramo(t, .4, .95), rebote = _tramo(t, .95, 1.12);
    final aplasta = _golpe(t, .6, .1) + .05 * math.sin(math.pi * _tramo(t, 0, .14));
    canvas
      ..scale(k)
      ..translate(-_orilla, -_arriba);
    _moneda(canvas, moneda, Offset(_eje, _reposo - 62 * _salto(grande) + aplasta * 60), _radio, 2 * math.pi * Curves.easeInOut.transform(grande));
    canvas
      ..save()
      ..translate(_eje, _base)
      ..scale(1 + aplasta * .6, 1 - aplasta)
      ..translate(-_eje, -_base)
      ..drawPath(_pathBolsillo, Paint()..color = color)
      ..restore()
      ..translate(_corre.dx, _corre.dy);
    for (final l in _pathLetras) {
      canvas.drawPath(l, Paint()..color = color);
    }
    _moneda(canvas, moneda, _punto - Offset(0, 70 * _salto(chica) + 14 * _salto(rebote)), _radioPunto * 1.25, 2 * math.pi * chica);
  }

  @override
  bool shouldRepaint(_PintorTitulo o) => o.color != color || o.moneda != moneda;
}

/// Muestra el logo mientras [hijo] se prepara y luego lo abre desde la moneda.
/// [hijo] recibe la función con la que avisa que está listo; con `true` se salta la entrada.
class Arranque extends StatefulWidget {
  final Widget Function(void Function({bool yaMismo}) listo) hijo;
  const Arranque({super.key, required this.hijo});

  @override
  State<Arranque> createState() => _ArranqueState();
}

class _ArranqueState extends State<Arranque> with SingleTickerProviderStateMixin {
  late final abrir = AnimationController(vsync: this, duration: const Duration(milliseconds: 480));
  late final Widget hijo = widget.hijo(listo);
  bool datos = false, entrada = false;
  Timer? _paciencia;

  void listo({bool yaMismo = false}) {
    if (!mounted) return;
    datos = true;
    if (yaMismo) {
      abrir.value = 1;
    } else {
      seguir();
    }
  }

  void seguir() {
    if (!entrada || abrir.status != AnimationStatus.dismissed) return;
    if (!datos) {
      // Si los datos tardan más que un salto de la moneda, se abre al esqueleto.
      _paciencia ??= Timer(const Duration(milliseconds: 1300), () {
        if (mounted) abrir.forward();
      });
      return;
    }
    _paciencia?.cancel();
    MediaQuery.disableAnimationsOf(context) ? abrir.value = 1 : abrir.forward();
  }

  @override
  void dispose() {
    _paciencia?.cancel();
    abrir.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: abrir,
        builder: (context, _) {
          final abierto = abrir.isCompleted;
          return Stack(fit: StackFit.expand, children: [
            if (!abierto)
              // Un toque adelanta la entrada si los datos ya están.
              GestureDetector(
                key: const ValueKey('logo'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  entrada = true;
                  seguir();
                },
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: LogoAnimado(
                    conNombre: true,
                    alEntrar: () {
                      entrada = true;
                      seguir();
                    },
                  ),
                ),
              ),
            IgnorePointer(
              key: const ValueKey('hijo'),
              ignoring: !abierto,
              child: ExcludeSemantics(
                excluding: !abierto,
                child: ClipPath(
                  clipBehavior: abierto ? Clip.none : Clip.antiAlias,
                  clipper: _Circulo(Curves.easeInCubic.transform(abrir.value)),
                  // Lo de atrás espera a verse para animarse.
                  child: TickerMode(enabled: abrir.value > 0, child: hijo),
                ),
              ),
            ),
          ]);
        },
      );
}

class _Circulo extends CustomClipper<Path> {
  final double avance;
  const _Circulo(this.avance);

  @override
  Path getClip(Size s) {
    final centro = Offset(s.width / 2, s.height / 2 - (_centroLogo - _reposo) * _escala);
    final lejos = (Offset(s.width, s.height) - centro).distance;
    return Path()..addOval(Rect.fromCircle(center: centro, radius: lejos * avance));
  }

  @override
  bool shouldReclip(_Circulo o) => o.avance != avance;
}
