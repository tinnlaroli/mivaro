import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'datos.dart';
import 'iconos.dart';
import 'tema.dart';
import 'vista.dart';

/// Qué clase de noticia es: cambia el color y el dibujo de la moneda.
enum Tono { bien, borrado, nota, falla }

/// Algo que se hizo y que quizá se pueda deshacer.
class Hecho {
  final String texto;
  final Future<void> Function()? deshacer;
  final Tono tono;
  const Hecho(this.texto, [this.deshacer, this.tono = Tono.bien]);
}

_AvisoState? _actual;

/// Cae una moneda desde arriba y se abre con la noticia. Solo hay una a la vez y se ve sobre cualquier pantalla.
void avisar(BuildContext context, Hecho h, {VoidCallback? alDeshacer}) {
  quitarAviso();
  late final OverlayEntry entrada;
  entrada = OverlayEntry(builder: (_) => _Aviso(h, alDeshacer, () => entrada.remove()));
  Navigator.of(context, rootNavigator: true).overlay!.insert(entrada);
}

/// La quita sin animar, para que no tape lo que se va a abrir.
void quitarAviso() => _actual?._quitar();

class _Aviso extends StatefulWidget {
  final Hecho h;
  final VoidCallback? alDeshacer;
  final VoidCallback alIrse;
  const _Aviso(this.h, this.alDeshacer, this.alIrse);

  @override
  State<_Aviso> createState() => _AvisoState();
}

class _AvisoState extends State<_Aviso> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 640), reverseDuration: const Duration(milliseconds: 300));
  Timer? _reloj;
  bool _ido = false;
  double _dedo = 0;

  @override
  void initState() {
    super.initState();
    _actual = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reloj != null || a.value > 0 || a.isAnimating) return;
    quieto(context) ? a.value = 1 : a.forward();
    // Con TalkBack se queda hasta cerrarla: hace falta tiempo para llegar a Deshacer.
    if (!MediaQuery.accessibleNavigationOf(context)) {
      _reloj = Timer(Duration(seconds: widget.alDeshacer != null || widget.h.tono == Tono.falla ? 6 : 4), cerrar);
    }
  }

  @override
  void dispose() {
    _reloj?.cancel();
    if (_actual == this) _actual = null;
    a.dispose();
    super.dispose();
  }

  void _quitar() {
    if (_ido) return;
    _ido = true;
    _reloj?.cancel();
    if (_actual == this) _actual = null;
    widget.alIrse();
  }

  void cerrar() {
    if (_ido || !mounted) return;
    _reloj?.cancel();
    quieto(context) ? _quitar() : a.reverse().whenComplete(_quitar);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context), h = widget.h;
    final (color, icono) = switch (h.tono) {
      Tono.bien => (t.colorScheme.primary, null),
      Tono.borrado => (tonos.gastoTexto, Iconos.borrar),
      Tono.nota => (tonos.ahorroTexto, Iconos.aviso),
      Tono.falla => (t.colorScheme.error, Iconos.falta),
    };
    final texto = Row(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(width: 10),
      Flexible(child: Text(h.texto, maxLines: 4, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyLarge!.copyWith(height: 1.25).grosor(600))),
      if (widget.alDeshacer case final f?)
        TextButton(
          onPressed: () {
            _quitar();
            f();
          },
          child: const Text('Deshacer'),
        ),
      SizedBox(width: widget.alDeshacer == null ? 20 : 6),
    ]);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 8,
      left: 12,
      right: 12,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: GestureDetector(
            onVerticalDragUpdate: (d) => setState(() => _dedo = math.min(0, _dedo + d.delta.dy)),
            onVerticalDragEnd: (d) {
              if (_dedo < -18 || (d.primaryVelocity ?? 0) < -250) return cerrar();
              setState(() => _dedo = 0);
            },
            child: Semantics(
              container: true,
              liveRegion: true,
              onDismiss: cerrar,
              child: AnimatedBuilder(
                animation: a,
                child: texto,
                builder: (context, texto) {
                  final v = a.value;
                  final cae = Curves.easeOutBack.transform(tramo(v, 0, .42));
                  final abre = Curves.easeInOutCubicEmphasized.transform(tramo(v, .3, 1));
                  return Transform.translate(
                    offset: Offset(0, -110 * (1 - cae) + _dedo),
                    child: Material(
                      color: Color.alphaBlend(color.withValues(alpha: .1), t.colorScheme.surfaceContainerHigh),
                      elevation: 8,
                      shadowColor: Colors.black54,
                      animationDuration: Duration.zero,
                      borderRadius: BorderRadius.circular(28),
                      clipBehavior: Clip.antiAlias,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.rotationY(math.pi * 2 * (1 - Curves.easeOut.transform(tramo(v, 0, .6)))),
                            child: Moneda(color: color, icono: icono, dibujo: tramo(v, .5, .95)),
                          ),
                        ),
                        Flexible(
                          child: ClipRect(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              widthFactor: abre,
                              heightFactor: 1,
                              child: Opacity(opacity: tramo(abre, .4, 1), child: texto),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Círculo de color con un icono. Sin icono lleva una palomita que se traza según [dibujo].
class Moneda extends StatelessWidget {
  final Color color;
  final IconData? icono;
  final double dibujo, lado;
  const Moneda({super.key, required this.color, this.icono, this.dibujo = 1, this.lado = 44});

  @override
  Widget build(BuildContext context) => Container(
        width: lado,
        height: lado,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: icono == null
            ? CustomPaint(painter: _Palomita(sobreDe(color), dibujo))
            : Icon(icono, size: lado * .52, color: sobreDe(color)),
      );
}

class _Palomita extends CustomPainter {
  final Color color;
  final double t;
  const _Palomita(this.color, this.t);

  @override
  void paint(Canvas canvas, Size s) {
    if (t <= 0) return;
    final trazo = Path()
      ..moveTo(s.width * .3, s.height * .52)
      ..lineTo(s.width * .44, s.height * .66)
      ..lineTo(s.width * .71, s.height * .37);
    final m = trazo.computeMetrics().first;
    canvas.drawPath(
      m.extractPath(0, m.length * t),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width * .085
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Palomita o) => o.t != t || o.color != color;
}

/// Pregunta antes de eliminar algo. Falso también si se cierra sin contestar.
Future<bool> confirmar(BuildContext context, {required String titulo, required String detalle, required String accion}) async {
  HapticFeedback.lightImpact();
  final si = await showDialog<bool>(
    context: context,
    builder: (c) {
      final color = Tonos.de(c).gastoTexto;
      return AlertDialog(
        icon: Center(child: Moneda(color: color, icono: Iconos.borrar, lado: 56)),
        title: Text(titulo, textAlign: TextAlign.center),
        content: Text(detalle, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Conservar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: sobreDe(color)),
            onPressed: () => Navigator.pop(c, true),
            child: Text(accion),
          ),
        ],
      );
    },
  );
  return si ?? false;
}

Future<bool> confirmarBorrar(BuildContext context, Mov m, {required bool conHoja}) => confirmar(
      context,
      titulo: '¿Eliminar ${m.concepto.isEmpty ? 'este movimiento' : m.concepto}?',
      detalle: '${m.ingreso ? 'Ingreso' : 'Egreso'} de ${dinero(m.centavos)}, ${diaBonito(m.fecha).toLowerCase()}.'
          '${conHoja ? ' También se quita de tu hoja.' : ''}',
      accion: 'Eliminar',
    );
