import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'vista.dart';

/// Movimiento de toda la app. Cada pieza explica un cambio y se queda quieta con "Quitar animaciones".
const entrada = Cubic(.05, .7, .1, 1), salida = Curves.easeInOutCubic;
const corta = Duration(milliseconds: 180), media = Duration(milliseconds: 300), larga = Duration(milliseconds: 520);

bool quieto(BuildContext c) => MediaQuery.disableAnimationsOf(c);
Duration dura(BuildContext c, Duration d) => quieto(c) ? Duration.zero : d;

double _tramo(double t, double de, double a) => ((t - de) / (a - de)).clamp(0.0, 1.0);

// ---------------------------------------------------------------- pantallas

/// Abre [pagina] creciendo desde el elemento que se tocó, y al volver regresa a él.
Future<T?> abrirDesde<T>(BuildContext context, BuildContext? desde, Widget pagina, {Color? color, double radio = 16}) =>
    Navigator.of(context).push<T>(
      desde == null
          ? MaterialPageRoute(builder: (_) => pagina)
          : _Crece(pagina, desde, color ?? Theme.of(context).colorScheme.surface, radio, quieto(context)),
    );

class _Crece<T> extends PageRoute<T> {
  final Widget pagina;
  final BuildContext desde;
  final Color color;
  final double radio;
  final bool sinMover;
  late Rect _origen;

  /// Dónde iba la pantalla cuando el dedo la soltó para volver.
  double _soltada = 1;
  _Crece(this.pagina, this.desde, this.color, this.radio, this.sinMover) {
    _origen = _medir() ?? Rect.zero;
  }

  /// Nulo si el elemento ya no está en pantalla.
  Rect? _medir() {
    if (!desde.mounted) return null;
    final caja = desde.findRenderObject();
    return caja is RenderBox && caja.attached && caja.hasSize ? caja.localToGlobal(Offset.zero) & caja.size : null;
  }

  @override
  bool didPop(T? result) {
    // La lista pudo moverse mientras estaba abierta.
    _origen = _medir() ?? _origen;
    return super.didPop(result);
  }

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => sinMover ? Duration.zero : const Duration(milliseconds: 460);
  @override
  Duration get reverseTransitionDuration => sinMover ? Duration.zero : const Duration(milliseconds: 320);

  @override
  Widget buildPage(BuildContext context, Animation<double> a, Animation<double> b) =>
      Semantics(scopesRoute: true, explicitChildNodes: true, child: pagina);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> a, Animation<double> b, Widget child) => _GestoVolver(
    ruta: this,
    child: LayoutBuilder(
      builder: (context, c) {
        final todo = Offset.zero & c.biggest, fondo = Theme.of(context).colorScheme.surface;
        return AnimatedBuilder(
          animation: a,
          child: SizedBox.fromSize(size: todo.size, child: child),
          builder: (context, child) {
            final conDedo = navigator?.userGestureInProgress ?? false;
            final u = conDedo
                ? a.value
                : a.status == AnimationStatus.reverse
                ? _soltada * salida.transform((a.value / _soltada).clamp(0, 1))
                : Curves.easeInOutCubicEmphasized.transform(a.value);
            final caja = Rect.lerp(_origen, todo, u)!;
            return Stack(
              children: [
                if (u < 1)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(color: Colors.black.withValues(alpha: .28 * u)),
                    ),
                  ),
                Positioned.fromRect(
                  key: const ValueKey('caja'),
                  rect: caja,
                  child: Opacity(
                    opacity: _tramo(u, 0, .08),
                    child: Material(
                      // Su forma sigue a la caja; con su propia animación iría atrasada.
                      animationDuration: Duration.zero,
                      color: fondo,
                      borderRadius: BorderRadius.circular(radio * 1.5 * (1 - _tramo(u, .85, 1))),
                      clipBehavior: u < 1 ? Clip.antiAlias : Clip.none,
                      child: Stack(fit: StackFit.expand, children: [
                        FittedBox(fit: BoxFit.fitWidth, alignment: Alignment.topCenter, child: child),
                        // Se destiñe el color de lo que se tocó en vez de aclarar la página, que cuesta más dibujar.
                        if (u < .6) IgnorePointer(child: ColoredBox(color: color.withValues(alpha: 1 - _tramo(u, .08, .6)))),
                      ]),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

/// Con el gesto de volver de Android, la pantalla se encoge siguiendo al dedo.
class _GestoVolver extends StatefulWidget {
  final _Crece<Object?> ruta;
  final Widget child;
  const _GestoVolver({required this.ruta, required this.child});

  @override
  State<_GestoVolver> createState() => _GestoVolverState();
}

class _GestoVolverState extends State<_GestoVolver> with WidgetsBindingObserver {
  bool activo = false;

  static double _avance(PredictiveBackEvent e) => 1 - .22 * e.progress;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    if (backEvent.isButtonEvent || quieto(context) || !widget.ruta.isCurrent || !widget.ruta.popGestureEnabled) return false;
    activo = true;
    widget.ruta.handleStartBackGesture(progress: _avance(backEvent));
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (activo) widget.ruta.handleUpdateBackGestureProgress(progress: _avance(backEvent));
  }

  @override
  void handleCancelBackGesture() {
    if (activo) widget.ruta.handleCancelBackGesture();
    activo = false;
  }

  @override
  void handleCommitBackGesture() {
    if (!activo) return;
    activo = false;
    final ruta = widget.ruta, nav = ruta.navigator;
    if (nav == null) return;
    // La de Flutter la regresaría a pantalla completa antes de cerrarla.
    ruta._soltada = ruta.animation!.value;
    if (ruta.isCurrent) nav.pop();
    nav.didStopUserGesture();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Secciones que conservan su estado. Al cambiar, la nueva entra desde el lado en que está su pestaña.
class Secciones extends StatefulWidget {
  final int actual;
  final List<Widget> children;
  const Secciones({super.key, required this.actual, required this.children});

  @override
  State<Secciones> createState() => _SeccionesState();
}

class _SeccionesState extends State<Secciones> with SingleTickerProviderStateMixin {
  late final paso = AnimationController(vsync: this, duration: media, value: 1);
  late int antes = widget.actual;

  @override
  void didUpdateWidget(Secciones o) {
    super.didUpdateWidget(o);
    if (o.actual == widget.actual) return;
    antes = o.actual;
    quieto(context) ? paso.value = 1 : paso.forward(from: 0);
  }

  @override
  void dispose() {
    paso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: paso,
    builder: (context, _) {
      final lado = widget.actual > antes ? 1.0 : -1.0, u = paso.value;
      return Stack(
        fit: StackFit.expand,
        children: [
          for (final (i, s) in widget.children.indexed)
            () {
              final entra = i == widget.actual, sale = !entra && i == antes && u < .35;
              final x = entra
                  ? 44 * lado * (1 - entrada.transform(u))
                  : sale
                  ? -20 * lado * (u / .35)
                  : 0.0;
              return Offstage(
                offstage: !entra && !sale,
                child: TickerMode(
                  enabled: entra,
                  child: IgnorePointer(
                    ignoring: !entra,
                    child: Opacity(
                      opacity: entra ? (antes == i ? 1 : _tramo(u, .12, .6)) : 1 - _tramo(u, 0, .35),
                      child: Transform.translate(offset: Offset(x, 0), child: s),
                    ),
                  ),
                ),
              );
            }(),
        ],
      );
    },
  );
}

/// Cambia un elemento por otro deslizándolo hacia [lado]: 1 si avanza, -1 si retrocede.
class Desliza extends StatelessWidget {
  final Object de;
  final int lado;
  final Widget child;
  final AlignmentGeometry alinea;
  const Desliza({super.key, required this.de, this.lado = 1, this.alinea = Alignment.centerLeft, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: dura(context, media),
    reverseDuration: dura(context, corta),
    layoutBuilder: (a, viejos) => Stack(alignment: alinea, children: [...viejos, ?a]),
    transitionBuilder: (hijo, a) {
      final entra = hijo.key == ValueKey(de);
      return FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: const Interval(.25, 1)),
        child: SlideTransition(
          position: Tween(
            begin: Offset((entra ? .18 : -.18) * lado, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
          child: hijo,
        ),
      );
    },
    child: KeyedSubtree(key: ValueKey(de), child: child),
  );
}

/// Cambia de tamaño sin brincar. AnimatedSize falla si dura cero, por eso no se usa al quitar animaciones.
class Ajusta extends StatelessWidget {
  final Duration duration;
  final AlignmentGeometry alignment;
  final Widget child;
  const Ajusta({super.key, required this.duration, this.alignment = Alignment.center, required this.child});

  @override
  Widget build(BuildContext context) => quieto(context)
      ? child
      : AnimatedSize(duration: duration, curve: Curves.easeOutCubic, alignment: alignment, child: child);
}

/// Cambia de contenido con un fundido, y de tamaño sin brincar.
class Funde extends StatelessWidget {
  final Object de;
  final Widget child;
  const Funde({super.key, required this.de, required this.child});

  @override
  Widget build(BuildContext context) => Ajusta(
    duration: media,
    alignment: Alignment.topCenter,
    child: AnimatedSwitcher(
      duration: dura(context, media),
      reverseDuration: dura(context, const Duration(milliseconds: 100)),
      // El que sale no estira el espacio.
      layoutBuilder: (a, viejos) => Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final v in viejos) Positioned(top: 0, left: 0, right: 0, child: v),
          ?a,
        ],
      ),
      transitionBuilder: (hijo, a) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: const Interval(.2, 1)),
        child: hijo,
      ),
      child: KeyedSubtree(key: ValueKey(de), child: child),
    ),
  );
}

// ---------------------------------------------------------------- elementos

/// Construye con `false` y, en cuanto está a la vista, con `true`. Sirve para que las gráficas nazcan al verlas
/// y no detrás de la pantalla de carga o de otra sección.
class Nace extends StatefulWidget {
  final Widget Function(BuildContext, bool nacido) builder;
  const Nace({super.key, required this.builder});

  @override
  State<Nace> createState() => _NaceState();
}

class _NaceState extends State<Nace> {
  bool nacido = false, _pedido = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (quieto(context)) {
      nacido = true;
    } else if (visible && !_pedido) {
      _pedido = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => nacido = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, nacido);
}

/// Monto que cuenta hasta su nuevo valor. Al ocultarlo o mostrarlo, se funde.
class Cifra extends StatelessWidget {
  final int centavos;
  final TextStyle? style;
  final String signo;
  const Cifra(this.centavos, {super.key, this.style, this.signo = ''});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: IntTween(end: centavos),
    duration: dura(context, larga),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => AnimatedSwitcher(
      duration: dura(context, corta),
      layoutBuilder: (a, viejos) => Stack(alignment: Alignment.centerLeft, children: [...viejos, ?a]),
      child: Text(
        // Mientras cuenta no enseña centavos que el resultado no tiene.
        '$signo${dinero(centavos % 100 == 0 ? v ~/ 100 * 100 : v)}',
        key: ValueKey(montosOcultos.value),
        semanticsLabel: '$signo${dinero(centavos)}',
        style: style,
      ),
    ),
  );
}

/// Junta [antes] y [ahora] dejando en su lugar lo que se fue. Nulo si cambió demasiado para animarlo.
List<T>? mezclar<T>(List<T> antes, List<T> ahora, Object? Function(T) id, {int tope = 4}) {
  final nuevos = {for (final x in ahora) id(x)}, viejos = {for (final x in antes) id(x)};
  if (nuevos.difference(viejos).length + viejos.difference(nuevos).length > tope) return null;
  final l = [...ahora];
  for (final (i, x) in antes.indexed) {
    if (nuevos.contains(id(x))) continue;
    final previo = i == 0 ? -1 : l.indexWhere((y) => id(y) == id(antes[i - 1]));
    l.insert(previo + 1, x);
  }
  return l;
}

/// Abre o cierra el espacio de un elemento.
class Pliegue extends StatefulWidget {
  final bool entra, sale;
  final VoidCallback? alSalir;
  final Widget child;
  const Pliegue({super.key, this.entra = false, this.sale = false, this.alSalir, required this.child});

  /// Si [c] está dentro de algo que se está yendo.
  static bool saliendo(BuildContext c) => c.findAncestorWidgetOfExactType<Pliegue>()?.sale ?? false;

  @override
  State<Pliegue> createState() => _PliegueState();
}

class _PliegueState extends State<Pliegue> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: media, reverseDuration: const Duration(milliseconds: 240));
  late final tamano = CurvedAnimation(parent: a, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
  late final opaco = CurvedAnimation(parent: a, curve: const Interval(.3, 1));

  @override
  void initState() {
    super.initState();
    a.addStatusListener((s) {
      if (s == AnimationStatus.dismissed && widget.sale) widget.alSalir?.call();
    });
    if (widget.sale) {
      a.value = 1;
      a.reverse();
    } else if (widget.entra) {
      a.forward();
    } else {
      a.value = 1;
    }
  }

  @override
  void didUpdateWidget(Pliegue o) {
    super.didUpdateWidget(o);
    if (o.sale != widget.sale) widget.sale ? a.reverse() : a.forward();
  }

  @override
  void dispose() {
    tamano.dispose();
    opaco.dispose();
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: widget.sale,
    child: ExcludeSemantics(
      excluding: widget.sale,
      child: SizeTransition(
        sizeFactor: tamano,
        alignment: Alignment.topCenter,
        child: FadeTransition(opacity: opaco, child: widget.child),
      ),
    ),
  );
}

/// Columna cuyos elementos, todos con key, entran y salen abriendo o cerrando su espacio.
class ListaViva extends StatefulWidget {
  final List<Widget> children;
  const ListaViva({super.key, required this.children});

  @override
  State<ListaViva> createState() => _ListaVivaState();
}

class _ListaVivaState extends State<ListaViva> {
  late List<Widget> l = widget.children;
  final entran = <Key?>{};

  @override
  void didUpdateWidget(ListaViva o) {
    super.didUpdateWidget(o);
    final antes = {for (final w in l) w.key};
    final juntos = quieto(context) ? null : mezclar(l, widget.children, (w) => w.key);
    if (juntos != null) {
      entran.addAll([
        for (final w in widget.children)
          if (!antes.contains(w.key)) w.key,
      ]);
    }
    l = juntos ?? widget.children;
  }

  @override
  Widget build(BuildContext context) {
    final siguen = {for (final w in widget.children) w.key};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final w in l)
          Pliegue(
            key: w.key,
            entra: entran.contains(w.key),
            sale: !siguen.contains(w.key),
            alSalir: () => setState(
              () => l = [
                for (final x in l)
                  if (x.key != w.key) x,
              ],
            ),
            child: w,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- esqueletos

/// Pasa un brillo sobre los bloques de [child] mientras llegan los datos.
class Esqueleto extends StatefulWidget {
  final Widget child;
  const Esqueleto({super.key, required this.child});

  @override
  State<Esqueleto> createState() => _EsqueletoState();
}

class _EsqueletoState extends State<Esqueleto> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    quieto(context) ? a.stop() : a.repeat();
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brillo = Colors.white.withValues(alpha: Theme.of(context).brightness == Brightness.light ? .65 : .12);
    return Semantics(
      label: 'Cargando',
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: a,
            child: widget.child,
            builder: (context, child) => ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (r) {
                final x = -1.6 + 3.2 * a.value;
                return LinearGradient(
                  begin: Alignment(x - .6, -.2),
                  end: Alignment(x + .6, .2),
                  colors: [brillo.withValues(alpha: 0), a.isAnimating ? brillo : brillo.withValues(alpha: 0), brillo.withValues(alpha: 0)],
                ).createShader(r);
              },
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bloque gris del tamaño de lo que va a aparecer.
class Hueco extends StatelessWidget {
  final double? ancho;
  final double alto, radio;
  final Color? color;
  const Hueco({super.key, this.ancho, this.alto = 14, this.radio = 7, this.color});

  @override
  Widget build(BuildContext context) => Container(
    width: ancho,
    height: alto,
    decoration: BoxDecoration(
      color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(radio),
    ),
  );
}

/// Renglones con icono, dos líneas y un monto.
class HuecoFilas extends StatelessWidget {
  final int cuantas;
  final bool conMonto;
  const HuecoFilas(this.cuantas, {super.key, this.conMonto = true});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < cuantas; i++)
        SizedBox(
          height: 68,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                const Hueco(ancho: 42, alto: 42, radio: 21),
                const SizedBox(width: 16),
                Expanded(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: const [.75, .55, .85, .65][i % 4],
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [Hueco(), SizedBox(height: 8), Hueco(ancho: 72, alto: 10, radio: 5)],
                    ),
                  ),
                ),
                if (conMonto) const Hueco(ancho: 58),
              ],
            ),
          ),
        ),
    ],
  );
}

/// Curva de [i] de [n] elementos que arrancan uno tras otro.
Curve enFila(int i, int n) {
  final de = n < 2 ? 0.0 : .4 * i / (n - 1);
  return Interval(de, math.min(1, de + .6), curve: Curves.easeOutCubic);
}
