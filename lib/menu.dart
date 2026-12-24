import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'animar.dart';
import 'iconos.dart';
import 'tema.dart';

const secciones = [
  ('Inicio', Iconos.inicio),
  ('Movimientos', Iconos.movimientos),
  ('Tarjetas', Iconos.tarjetas),
  ('Mes', Iconos.mes),
];

/// Barra de abajo, flotando sobre el contenido. Al centro, la moneda de Anotar descansa en su hueco,
/// como en el bolsillo del logo. La marca se estira hasta la sección elegida y cada icono tiene su gesto al llegar.
class Menu extends StatefulWidget {
  final int actual;

  /// Nulo mientras cargan los datos.
  final ValueChanged<int>? alElegir;

  /// Recibe el botón, para que el formulario crezca desde él.
  final ValueChanged<BuildContext>? alAnotar;

  /// Avance de la moneda hacia el formulario: 0 en su hueco, 1 con Anotar abierto.
  final Animation<double> viaje;
  const Menu({super.key, required this.actual, this.alElegir, this.alAnotar, this.viaje = kAlwaysDismissedAnimation});

  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> with TickerProviderStateMixin {
  /// Altura de la barra, espacio libre al centro y lo que la moneda sobresale.
  static const _alto = 66.0, _centro = 76.0, _asoma = 24.0;

  /// El golpe de la moneda al caer en su hueco.
  late final golpe = AnimationController(vsync: this, duration: const Duration(milliseconds: 480), value: 1);
  late final _mueve = Listenable.merge([widget.viaje, golpe]);
  bool _fuera = false;

  /// Veces que se tocó la sección actual, para que su icono repita el gesto.
  int _toques = 0;
  final _moneda = GlobalKey();
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), value: 1);

  /// Orillas de la marca al empezar a moverse, en secciones.
  late double izq = widget.actual.toDouble(), der = izq;

  /// La orilla que va adelante corre más: por eso la marca se estira y luego se encoge.
  (double, double) get _orillas {
    final va = widget.actual.toDouble();
    final adelante = Curves.easeOutCubic.transform(a.value), atras = Curves.easeInOutCubic.transform(a.value);
    final derecha = va >= izq;
    return (izq + (va - izq) * (derecha ? atras : adelante), der + (va - der) * (derecha ? adelante : atras));
  }

  /// De 1 a -1 y se apaga: hunde, rebota y se queda quieta.
  double get _rebote => math.sin(golpe.value * math.pi * 3) * math.pow(1 - golpe.value, 2);

  /// Centro de la moneda, medido desde el borde de arriba de la barra.
  double get _alturaHueco => ladoMoneda / 2 - _asoma - 1.25 * saltoMoneda(widget.viaje.value) + 5 * _rebote;

  @override
  void initState() {
    super.initState();
    widget.viaje.addStatusListener(_alViajar);
  }

  void _tocar(int i) {
    if (i == widget.actual) setState(() => _toques++);
    widget.alElegir!(i);
  }

  void _alViajar(AnimationStatus s) {
    if (s != AnimationStatus.dismissed) {
      _fuera = true;
    } else if (_fuera) {
      _fuera = false;
      if (!quieto(context)) golpe.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(Menu o) {
    super.didUpdateWidget(o);
    if (o.actual == widget.actual) return;
    // Desde donde se veía, por si todavía iba en camino.
    final va = o.actual.toDouble(), derecha = va >= izq;
    final adelante = Curves.easeOutCubic.transform(a.value), atras = Curves.easeInOutCubic.transform(a.value);
    izq += (va - izq) * (derecha ? atras : adelante);
    der += (va - der) * (derecha ? adelante : atras);
    quieto(context) ? a.value = 1 : a.forward(from: 0);
  }

  @override
  void dispose() {
    widget.viaje.removeStatusListener(_alViajar);
    golpe.dispose();
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    return DecoratedBox(
      // Lo que pasa por debajo se desvanece antes de la orilla de la pantalla.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.surface.withValues(alpha: 0), c.surface],
          stops: const [.12, .65],
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Stack(alignment: Alignment.topCenter, children: [
                Padding(padding: const EdgeInsets.only(top: _asoma), child: _barra(t, c)),
                AnimatedBuilder(
                  animation: _mueve,
                  builder: (_, moneda) => Visibility.maintain(
                    // Mientras viaja, la dibuja la pantalla que se abre.
                    visible: widget.viaje.value == 0,
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.translationValues(0, 5 * _rebote, 0)..scaleByDouble(1 + .12 * _rebote, 1 - .12 * _rebote, 1, 1),
                      child: moneda,
                    ),
                  ),
                  child: _BotonAnotar(widget.alAnotar, key: _moneda),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _barra(ThemeData t, ColorScheme c) => SizedBox(
        height: _alto,
        child: CustomPaint(
          painter: _Fondo(() => _alturaHueco, c.surfaceContainerHigh, c.outlineVariant, _mueve),
          child: LayoutBuilder(builder: (context, m) {
            final ancho = (m.maxWidth - _centro) / secciones.length, marca = math.min(56.0, ancho);
            // La marca salta el hueco del centro.
            double x(double i) => (i + .5) * ancho + _centro * (i - 1).clamp(0, 1);
            return Stack(children: [
              Positioned.fill(
                child: ClipPath(
                  clipper: _Recorte(() => _alturaHueco, _mueve),
                  child: AnimatedBuilder(
                    animation: a,
                    builder: (_, _) {
                      final (i, d) = _orillas;
                      return Stack(children: [
                        Positioned(
                          key: const ValueKey('marca'),
                          left: x(i) - marca / 2,
                          top: 8,
                          width: x(d) - x(i) + marca,
                          height: 32,
                          child: DecoratedBox(decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(16))),
                        ),
                      ]);
                    },
                  ),
                ),
              ),
              Row(children: [
                for (final (i, (nombre, icono)) in secciones.indexed) ...[
                  if (i == secciones.length ~/ 2)
                    SizedBox(
                      width: _centro,
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.alAnotar == null ? null : () => widget.alAnotar!(_moneda.currentContext!),
                          child: Column(children: [const SizedBox(height: 43), _nombre(t, 'Anotar', c.onSurfaceVariant, false)]),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == widget.actual,
                      label: nombre,
                      excludeSemantics: true,
                      onTap: widget.alElegir == null ? null : () => _tocar(i),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.alElegir == null ? null : () => _tocar(i),
                        child: Column(children: [
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 32,
                            child: Center(child: _Icono(i, icono, toques: _toques, elegido: i == widget.actual, color: c.onSurfaceVariant, encima: c.onPrimary)),
                          ),
                          const SizedBox(height: 3),
                          _nombre(t, nombre, i == widget.actual ? c.primary : c.onSurfaceVariant, i == widget.actual),
                        ]),
                      ),
                    ),
                  ),
                ],
              ]),
            ]);
          }),
        ),
      );

  Widget _nombre(ThemeData t, String s, Color color, bool elegido) => Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topCenter,
            child: AnimatedDefaultTextStyle(
              duration: dura(context, corta),
              style: t.textTheme.labelMedium!.copyWith(fontSize: 11.5, height: 1.2, letterSpacing: 0, color: color).grosor(elegido ? 800 : 500),
              child: Text(s, maxLines: 1),
            ),
          ),
        ),
      );
}

/// Silueta de la barra. El hueco sigue a la moneda: si ella sube, se cierra solo.
Path _silueta(Size s, double altura) => Path.combine(
      PathOperation.intersect,
      const CircularNotchedRectangle().getOuterPath(
        Offset.zero & s,
        Rect.fromCircle(center: Offset(s.width / 2, altura), radius: ladoMoneda / 2 + 7),
      ),
      Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(24))),
    );

class _Fondo extends CustomPainter {
  final double Function() altura;
  final Color fondo, orilla;
  _Fondo(this.altura, this.fondo, this.orilla, Listenable mueve) : super(repaint: mueve);

  @override
  void paint(Canvas canvas, Size size) {
    final p = _silueta(size, altura());
    canvas
      ..drawPath(
        p.shift(const Offset(0, 6)),
        Paint()
          ..color = const Color(0x1F000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..drawPath(p, Paint()..color = fondo)
      ..drawPath(
        p,
        Paint()
          ..color = orilla
          ..style = PaintingStyle.stroke,
      );
  }

  @override
  bool shouldRepaint(_Fondo o) => o.fondo != fondo || o.orilla != orilla;
}

/// La marca pasa por detrás de la moneda, sin salirse de la barra.
class _Recorte extends CustomClipper<Path> {
  final double Function() altura;
  _Recorte(this.altura, Listenable mueve) : super(reclip: mueve);

  @override
  Path getClip(Size size) => _silueta(size, altura());

  @override
  bool shouldReclip(_Recorte o) => false;
}

/// Al ser elegido, la casa brinca, el recibo sale, la cartera se mece y las barras crecen.
class _Icono extends StatefulWidget {
  final int cual, toques;
  final IconData icono;
  final bool elegido;
  final Color color, encima;
  const _Icono(this.cual, this.icono, {required this.toques, required this.elegido, required this.color, required this.encima});

  @override
  State<_Icono> createState() => _IconoState();
}

class _IconoState extends State<_Icono> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 560), value: 1);

  @override
  void didUpdateWidget(_Icono o) {
    super.didUpdateWidget(o);
    if (widget.elegido && (!o.elegido || o.toques != widget.toques) && !quieto(context)) a.forward(from: 0);
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  Matrix4 _gesto(double t) {
    final m = Matrix4.identity(), calma = (1 - t) * (1 - t);
    switch (widget.cual) {
      case 0:
        final sube = t < .6 ? math.sin(math.pi * t / .6) : 0.0, cae = t < .6 ? 0.0 : math.sin(math.pi * (t - .6) / .4);
        m
          ..translateByDouble(0, -7 * sube, 0, 1)
          ..scaleByDouble(1 + .12 * cae, 1 - .16 * cae, 1, 1);
      case 1:
        m
          ..translateByDouble(0, -9 * calma, 0, 1)
          ..scaleByDouble(1, .55 + .45 * Curves.easeOutBack.transform(t), 1, 1);
      case 2:
        m.rotateZ(math.sin(t * math.pi * 3) * .32 * calma);
      default:
        m.scaleByDouble(1, .25 + .75 * Curves.easeOutBack.transform(t), 1, 1);
    }
    return m;
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (_, hijo) => Transform(alignment: Alignment.bottomCenter, transform: _gesto(a.value), child: hijo),
        child: TweenAnimationBuilder(
          tween: ColorTween(end: widget.elegido ? widget.encima : widget.color),
          duration: dura(context, corta),
          builder: (_, c, _) => Icon(widget.icono, size: 24, color: c),
        ),
      );
}

/// La moneda que abre Anotar. Se hunde al tocarla.
class _BotonAnotar extends StatefulWidget {
  final ValueChanged<BuildContext>? alTocar;
  const _BotonAnotar(this.alTocar, {super.key});

  @override
  State<_BotonAnotar> createState() => _BotonAnotarState();
}

class _BotonAnotarState extends State<_BotonAnotar> {
  bool hundido = false;

  @override
  Widget build(BuildContext context) => AnimatedScale(
        scale: hundido ? .9 : 1,
        duration: dura(context, corta),
        curve: Curves.easeOutBack,
        child: Tooltip(
          message: 'Anotar',
          child: Material(
            color: Theme.of(context).colorScheme.primary,
            shape: const CircleBorder(),
            elevation: 3,
            child: InkWell(
              customBorder: const CircleBorder(),
              onHighlightChanged: (h) => setState(() => hundido = h),
              onTap: widget.alTocar == null ? null : () => widget.alTocar!(context),
              child: CustomPaint(size: const Size.square(ladoMoneda), painter: PintorMas(Theme.of(context).colorScheme.onPrimary)),
            ),
          ),
        ),
      );
}
