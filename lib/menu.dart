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

/// Barra de abajo, flotando sobre el contenido. La marca se estira hasta la sección elegida
/// y cada icono tiene su propio gesto al llegar.
class Menu extends StatefulWidget {
  final int actual;

  /// Nulo mientras cargan los datos.
  final ValueChanged<int>? alElegir;

  /// Recibe el botón, para que el formulario crezca desde él.
  final ValueChanged<BuildContext>? alAnotar;
  const Menu({super.key, required this.actual, this.alElegir, this.alAnotar});

  @override
  State<Menu> createState() => _MenuState();
}

class _MenuState extends State<Menu> with SingleTickerProviderStateMixin {
  static const _marca = 56.0;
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
          stops: const [0, .6],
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
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: Row(children: [
                Expanded(child: _barra(t, c)),
                const SizedBox(width: 8),
                _BotonAnotar(widget.alAnotar),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _barra(ThemeData t, ColorScheme c) => Container(
        height: 66,
        decoration: BoxDecoration(
          color: c.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.outlineVariant),
          boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: LayoutBuilder(builder: (context, m) {
          final ancho = m.maxWidth / secciones.length;
          return Stack(children: [
            AnimatedBuilder(
              animation: a,
              builder: (_, _) {
                final (i, d) = _orillas;
                final lado = (ancho - _marca) / 2;
                return Positioned(
                  left: i * ancho + lado,
                  top: 8,
                  width: (d - i) * ancho + _marca,
                  height: 32,
                  child: DecoratedBox(decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(16))),
                );
              },
            ),
            Row(children: [
              for (final (i, (nombre, icono)) in secciones.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == widget.actual,
                    label: nombre,
                    excludeSemantics: true,
                    onTap: widget.alElegir == null ? null : () => widget.alElegir!(i),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.alElegir == null ? null : () => widget.alElegir!(i),
                      child: Column(children: [
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 32,
                          child: Center(child: _Icono(i, icono, elegido: i == widget.actual, color: c.onSurfaceVariant, encima: c.onPrimary)),
                        ),
                        const SizedBox(height: 3),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(2, 0, 2, 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topCenter,
                              child: AnimatedDefaultTextStyle(
                                duration: dura(context, corta),
                                style: t.textTheme.labelMedium!
                                    .copyWith(fontSize: 11.5, height: 1.2, letterSpacing: 0, color: i == widget.actual ? c.primary : c.onSurfaceVariant)
                                    .grosor(i == widget.actual ? 800 : 500),
                                child: Text(nombre, maxLines: 1),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ]);
        }),
      );
}

/// Al ser elegido, la casa brinca, el recibo sale, la cartera se mece y las barras crecen.
class _Icono extends StatefulWidget {
  final int cual;
  final IconData icono;
  final bool elegido;
  final Color color, encima;
  const _Icono(this.cual, this.icono, {required this.elegido, required this.color, required this.encima});

  @override
  State<_Icono> createState() => _IconoState();
}

class _IconoState extends State<_Icono> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 560), value: 1);

  @override
  void didUpdateWidget(_Icono o) {
    super.didUpdateWidget(o);
    if (widget.elegido && !o.elegido && !quieto(context)) a.forward(from: 0);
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

/// Se hunde al tocarlo y su signo gira.
class _BotonAnotar extends StatefulWidget {
  final ValueChanged<BuildContext>? alTocar;
  const _BotonAnotar(this.alTocar);

  @override
  State<_BotonAnotar> createState() => _BotonAnotarState();
}

class _BotonAnotarState extends State<_BotonAnotar> {
  bool hundido = false;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(24));
    return AnimatedScale(
      scale: hundido ? .9 : 1,
      duration: dura(context, corta),
      curve: Curves.easeOutBack,
      child: Tooltip(
        message: 'Anotar',
        child: Material(
          color: c.primary,
          shape: forma,
          elevation: 3,
          child: InkWell(
            customBorder: forma,
            onHighlightChanged: (h) => setState(() => hundido = h),
            onTap: widget.alTocar == null ? null : () => widget.alTocar!(context),
            child: SizedBox.square(
              dimension: 66,
              child: AnimatedRotation(
                turns: hundido ? .25 : 0,
                duration: dura(context, media),
                curve: Curves.easeOutBack,
                child: Icon(Iconos.agregar, size: 28, color: c.onPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
