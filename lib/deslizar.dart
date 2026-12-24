import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'tema.dart';

/// Lo que pasa al deslizar un renglón hacia un lado.
class Gesto {
  final IconData icono;
  final String nombre;
  final Color color;

  /// Se pregunta antes de [hacer]; mientras, el renglón espera abierto. Si acepta, sale de la pantalla.
  final Future<bool> Function()? confirma;

  /// Recibe el renglón, para abrir la siguiente pantalla desde él.
  final Future<void> Function(BuildContext) hacer;
  const Gesto(this.icono, this.nombre, this.color, {this.confirma, required this.hacer});
}

/// Renglón que se desliza. Detrás crece un círculo, como la moneda, y al llenarse ya se puede soltar.
/// Con TalkBack las mismas acciones salen en su menú.
class Deslizable extends StatefulWidget {
  final Gesto? derecha, izquierda;
  final Widget child;
  const Deslizable({super.key, this.derecha, this.izquierda, required this.child});

  @override
  State<Deslizable> createState() => _DeslizableState();
}

class _DeslizableState extends State<Deslizable> with SingleTickerProviderStateMixin {
  late final x = AnimationController.unbounded(vsync: this);
  double _dedo = 0, _ancho = 300;
  bool _ocupado = false, _pasado = false;

  double get _meta => math.min(112, _ancho * .3);
  Gesto? get _gesto => x.value > 0 ? widget.derecha : x.value < 0 ? widget.izquierda : null;

  @override
  void didUpdateWidget(Deslizable o) {
    super.didUpdateWidget(o);
    // Se deshizo mientras el renglón se iba.
    if (!_ocupado && x.value.abs() >= _ancho && !Pliegue.saliendo(context)) _ir(0);
  }

  @override
  void dispose() {
    x.dispose();
    super.dispose();
  }

  Future<void> _ir(double a) async {
    if (quieto(context)) {
      x.value = a;
    } else {
      await x.animateTo(a, duration: media, curve: Curves.easeOutCubic);
    }
  }

  void _mover(DragUpdateDetails d) {
    if (_ocupado) return;
    _dedo += d.delta.dx;
    final hay = (_dedo > 0 ? widget.derecha : widget.izquierda) != null, n = _dedo.abs(), tope = _meta * 1.5;
    // Donde no hay nada que hacer apenas cede; pasada la meta, se pone duro.
    x.value = _dedo.sign * (!hay ? n * .12 : n < tope ? n : tope + (n - tope) * .35);
    final pasado = hay && x.value.abs() >= _meta;
    if (pasado != _pasado) {
      setState(() => _pasado = pasado);
      if (pasado) HapticFeedback.selectionClick();
    }
  }

  void _soltar(DragEndDetails d) {
    if (_ocupado) return;
    final v = d.primaryVelocity ?? 0, g = _gesto;
    final rapido = v.abs() > 900 && v.sign == x.value.sign && x.value.abs() > 36;
    _dedo = 0;
    if (g != null && (_pasado || rapido)) {
      _correr(g, x.value.sign);
    } else {
      _regresar();
    }
  }

  void _regresar() {
    _dedo = 0;
    if (_ocupado) return;
    setState(() => _pasado = false);
    _ir(0);
  }

  Future<void> _correr(Gesto g, double lado) async {
    if (_ocupado) return;
    _ocupado = true;
    if (g.confirma case final pregunta?) {
      setState(() => _pasado = true);
      _ir(lado * _meta);
      final si = await pregunta();
      if (!mounted) return;
      if (!si) {
        _ocupado = false;
        return _regresar();
      }
      HapticFeedback.mediumImpact();
      await _ir(lado * _ancho);
      if (!mounted) return;
    } else {
      _ir(0);
    }
    await g.hacer(context);
    if (!mounted) return;
    // La lista nueva se dibuja en el siguiente cuadro. Si el renglón sigue en ella, regresa a su lugar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ocupado = false;
      if (!Pliegue.saliendo(context)) _regresar();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        _ancho = c.maxWidth;
        return Semantics(
          customSemanticsActions: {
            if (widget.izquierda case final g?) CustomSemanticsAction(label: g.nombre): () => _correr(g, -1),
            if (widget.derecha case final g?) CustomSemanticsAction(label: g.nombre): () => _correr(g, 1),
          },
          child: GestureDetector(
            onHorizontalDragUpdate: _mover,
            onHorizontalDragEnd: _soltar,
            onHorizontalDragCancel: () {
              if (_dedo != 0) _regresar();
            },
            child: AnimatedBuilder(
              animation: x,
              child: widget.child,
              builder: (context, child) {
                final g = _gesto, d = x.value, n = d.abs();
                return ClipRect(
                  clipBehavior: n == 0 ? Clip.none : Clip.hardEdge,
                  child: Stack(children: [
                    if (g != null)
                      Positioned(
                        key: const ValueKey('detras'),
                        top: 0,
                        bottom: 0,
                        left: d > 0 ? 0 : null,
                        right: d < 0 ? 0 : null,
                        width: n,
                        child: ExcludeSemantics(child: _Detras(g, alInicio: d > 0, avance: n / _meta, lleno: _pasado, ancho: _meta)),
                      ),
                    Transform.translate(key: const ValueKey('renglon'), offset: Offset(d, 0), child: child),
                  ]),
                );
              },
            ),
          ),
        );
      });
}

class _Detras extends StatelessWidget {
  final Gesto g;
  final bool alInicio, lleno;
  final double avance, ancho;
  const _Detras(this.g, {required this.alInicio, required this.avance, required this.lleno, required this.ancho});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween(end: lleno ? 1.0 : 0.0),
        duration: dura(context, const Duration(milliseconds: 260)),
        curve: Curves.easeOutCubic,
        builder: (context, u, _) {
          final tinta = Color.lerp(Theme.of(context).colorScheme.onSurfaceVariant, sobreDe(g.color), u)!;
          return ClipRect(
            child: CustomPaint(
              painter: _Llena(g.color, alInicio ? ancho / 2 : -ancho / 2, avance.clamp(0, 1), u),
              child: OverflowBox(
                alignment: alInicio ? Alignment.centerLeft : Alignment.centerRight,
                minWidth: ancho,
                maxWidth: ancho,
                child: Opacity(
                  opacity: tramo(avance, .25, .7),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Transform.scale(scale: .75 + .25 * avance.clamp(0, 1) + .12 * u, child: Icon(g.icono, size: 24, color: tinta)),
                    const SizedBox(height: 3),
                    Text(
                      g.nombre,
                      maxLines: 1,
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                      style: Theme.of(context).textTheme.labelMedium!.copyWith(color: tinta).grosor(700),
                    ),
                  ]),
                ),
              ),
            ),
          );
        },
      );
}

/// Fondo claro y, al llegar a la meta, un círculo que lo llena desde el icono.
class _Llena extends CustomPainter {
  final Color color;

  /// Negativo si se mide desde la derecha.
  final double centro;
  final double avance, u;
  const _Llena(this.color, this.centro, this.avance, this.u);

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = color.withValues(alpha: .16 * avance));
    final c = Offset(centro > 0 ? centro : s.width + centro, s.height / 2);
    final todo = Offset(math.max(c.dx, s.width - c.dx), c.dy).distance;
    if (u > 0) canvas.drawCircle(c, todo * u, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Llena o) => o.color != color || o.avance != avance || o.u != u || o.centro != centro;
}
