import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'cuadrar.dart';
import 'datos.dart';
import 'disenos.dart';
import 'iconos.dart';
import 'inversiones.dart';
import 'main.dart';
import 'metas.dart';
import 'piezas.dart';
import 'tema.dart';
import 'vista.dart';

const tiposCuenta = {
  'debito': ('Débito', Iconos.tarjeta),
  'credito': ('Crédito', Iconos.tarjeta),
  'ahorro': ('Ahorro', Iconos.ahorro),
  'efectivo': ('Efectivo', Iconos.efectivo),
};

/// Tus tarjetas apiladas, con lo que pasó con la del frente, y del otro lado tus inversiones.
class SeccionCartera extends StatefulWidget {
  final PrincipalState app;
  final Estado e;
  const SeccionCartera(this.app, this.e, {super.key});

  @override
  State<SeccionCartera> createState() => _SeccionCarteraState();
}

class _SeccionCarteraState extends State<SeccionCartera> {
  String? _frente;

  PrincipalState get app => widget.app;
  Estado get e => widget.e;
  Cuenta get frente => e.cuentas.firstWhere((c) => c.id == _frente, orElse: () => e.cuentas.first);

  void abrir(BuildContext desde, [Cuenta? c]) => abrirEnCirculo<Hecho>(
        context, desde, FormaTarjeta(cuenta: c),
        color: c == null ? null : colorTarjeta(c.color),
        icono: c == null ? Iconos.agregar : tiposCuenta[c.tipo]?.$2,
      ).then((h) async {
        if (h == null) return;
        if (c == null) _frente = null; // la nueva llega al frente
        await app.cargar();
        app.decir(h);
      });

  Future<void> pasar(Cuenta de) async {
    final h = await showModalBottomSheet<Hecho>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PasarDinero(de: de, otras: [for (final c in e.cuentas) if (c.id != de.id) c]),
    );
    if (h == null) return;
    await app.cargar();
    app.decir(h);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: app.cartera,
        builder: (context, lado, _) {
          final t = Theme.of(context);
          // Tarjetas, metas e inversiones: solo lo que se usa.
          final lados = [0, if (e.verMetas) 2, if (e.verInversiones) 1];
          final cual = lados.contains(lado) ? lado : 0;
          return Column(children: [
            AppBar(
              titleSpacing: margen,
              automaticallyImplyLeading: false,
              title: const Text('Cartera'),
              actions: [
                if ([e.cuentas, e.inversiones, e.metas][cual].isNotEmpty)
                  Builder(
                    builder: (c) => IconButton(
                      onPressed: () => switch (cual) { 1 => VistaInversiones.agregar(app, e, c), 2 => VistaMetas.nueva(app, c), _ => abrir(c) },
                      icon: Icon(cual == 1 ? Iconos.buscar : Iconos.agregar),
                      tooltip: const ['Agregar tarjeta', 'Buscar inversión', 'Nueva meta'][cual],
                    ),
                  ),
                const SizedBox(width: 6),
              ],
            ),
            if (lados.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 0, margen, 14),
                child: Segmentos(
                  opciones: [for (final l in lados) const [('Tarjetas', Iconos.tarjetas), ('Inversiones', Iconos.accion), ('Metas', Iconos.meta)][l]],
                  elegido: lados.indexOf(cual),
                  color: t.colorScheme.primary,
                  sobre: t.colorScheme.onPrimary,
                  alElegir: (i) {
                    HapticFeedback.selectionClick();
                    app.cartera.value = lados[i];
                  },
                ),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: dura(context, media),
                switchInCurve: entrada,
                transitionBuilder: (w, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: Offset(.12 * ((w.key! as ValueKey<int>).value == cual ? 1 : -1), 0), end: Offset.zero).animate(a), child: w,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(cual),
                  child: switch (cual) { 1 => VistaInversiones(app, e), 2 => VistaMetas(app, e), _ => e.cuentas.isEmpty ? _vacia() : _cartera() },
                ),
              ),
            ),
          ]);
        },
      );

  Widget _vacia() => SingleChildScrollView(
        child: Vacio(
          icono: Iconos.tarjetas,
          titulo: 'Tu cartera, sin sacarla del bolsillo',
          detalle: 'Agrega tus tarjetas, tu ahorro y tu efectivo para ver cuánto hay en cada uno. '
              'Solo se guarda un nombre y, si quieres, los últimos 4 números.',
          acciones: [
            Builder(
              builder: (c) => FilledButton.icon(
                onPressed: () => abrir(c),
                icon: const Icon(Iconos.agregar),
                label: const Text('Agregar la primera'),
              ),
            ),
          ],
        ),
      );

  Widget _cartera() {
    final t = Theme.of(context), c = frente;
    final suma = e.cuentas.fold(0, (a, x) => a + x.centavos), sobra = e.saldo - suma;
    // Lo que se compró o vendió con ella también explica su saldo.
    final suyos = <(String, Widget)>[
      for (final m in e.movimientos.where((m) => m.cuenta == c.id).take(20))
        (m.fecha, FilaMov(app, e, m, key: ValueKey(m.id), conFecha: true, conCuenta: false)),
      for (final i in e.inversiones)
        for (final o in i.operaciones) if (o.cuenta == c.id) (o.fecha, FilaOperacion(app, e, i, o, key: ValueKey(o.id), enTarjeta: true)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(margen, 0, margen, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.cuentas.length == 1 ? 'En 1 tarjeta' : 'Entre tus ${e.cuentas.length} tarjetas', style: t.textTheme.bodyLarge),
          FittedBox(child: Cifra(suma, style: t.textTheme.displayMedium!.copyWith(height: 1.15))),
          if (sobra > 0)
            Text(
              'Faltan por repartir ${dinero(sobra)} de los ${dinero(e.saldo)} que te quedan.',
              style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
        ]),
      ),
      if (sobra < 0) _deMas(-sobra),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: margen),
        child: Pila(
          cuentas: e.cuentas,
          alElegir: (orden) {
            setState(() => _frente = orden.first);
            app.hacer(() => Nativo.ordenarCuentas(orden));
          },
          alAbrir: abrir,
        ),
      ),
      if (e.cuentas.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            'Desliza la del frente o toca otra para elegirla.',
            textAlign: TextAlign.center,
            style: t.textTheme.bodySmall,
          ),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final (i, n, f) in [
            if (e.cuentas.length > 1) (Iconos.pasar, 'Pasar dinero', (BuildContext _) => pasar(c)),
            (Iconos.cuadrar, 'Cuadrar', (BuildContext x) => cuadrar(x, c)),
            (Iconos.editar, 'Editar saldo', (BuildContext x) => abrir(x, c)),
          ])
            Flexible(child: SizedBox(width: 104, child: Opcion(i, n, alTocar: f))),
        ]),
      ),
      Funde(
        de: c.id,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (c.diferencia != 0)
            _porAclarar(c)
          else if (c.cuadro.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(margen, 4, margen, 0),
              child: Text('Cuadró ${elDia(c.cuadro)}.', textAlign: TextAlign.center, style: t.textTheme.bodySmall),
            ),
          Seccion('Con ${c.nombre}'),
          if (suyos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: margen),
              child: Text(
                'Todavía nada. Al anotar, elige esta tarjeta y aquí aparecerá.',
                style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
              ),
            ),
          ListaViva(children: [for (final (_, w) in suyos.take(20)) w]),
        ]),
      ),
    ]);
  }

  void cuadrar(BuildContext desde, Cuenta c) =>
      abrirEnCirculo<void>(context, desde, PantallaCuadrar(app, c), color: colorTarjeta(c.color), icono: Iconos.cuadrar);

  Widget _porAclarar(Cuenta c) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 8, margen, 0),
        child: Card(
          child: Builder(
            builder: (x) => ListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
              leading: Icon(Iconos.pregunta, color: Tonos.de(context).ahorroTexto),
              title: Text('${c.diferencia < 0 ? 'Faltan' : 'Sobran'} ${dinero(c.diferencia.abs())} por aclarar'),
              subtitle: const Text('Toca para buscar qué fue.'),
              trailing: const Icon(Iconos.derecha),
              onTap: () => cuadrar(x, c),
            ),
          ),
        ),
      );

  /// Hay más dinero en las tarjetas que en lo anotado: falta un ingreso, y solo la persona sabe cuál.
  Widget _deMas(int cuanto) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 0, margen, 18),
        child: Card(
          child: Builder(
            builder: (x) => ListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
              leading: Icon(Iconos.falta, color: Tonos.de(context).ahorroTexto),
              title: Text('Hay ${dinero(cuanto)} más que lo anotado'),
              subtitle: const Text('Toca para anotarlo como ingreso.'),
              trailing: const Icon(Iconos.derecha),
              onTap: () => app.anotar(
                desde: x,
                mov: Mov(
                  fecha: iso(DateTime.now()), concepto: 'Lo que ya tenía', ingreso: true, centavos: cuanto,
                  categoria: e.ingresos.lastOrNull ?? '',
                ),
              ),
            ),
          ),
        ),
      );
}

/// Tarjetas encimadas. Deslizar la del frente la manda atrás; tocar otra la saca y la pone al frente.
class Pila extends StatefulWidget {
  final List<Cuenta> cuentas;
  final ValueChanged<List<String>> alElegir;
  final void Function(BuildContext, Cuenta) alAbrir;
  const Pila({super.key, required this.cuentas, required this.alElegir, required this.alAbrir});

  @override
  State<Pila> createState() => _PilaState();
}

/// Dónde está una tarjeta: qué tan al fondo, cuánto se corrió a un lado y qué tanto sube.
typedef _Lugar = ({double fondo, double x, double y, double z});

class _PilaState extends State<Pila> with SingleTickerProviderStateMixin {
  static const _franja = 54.0, _asoman = 4;

  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 460), value: 1)..addListener(() => setState(() {}));

  /// De la del frente a la del fondo.
  late List<String> orden = [for (final c in widget.cuentas) c.id];
  Map<String, _Lugar> antes = {};
  String? viaja;
  int lado = 0;
  double x = 0, ancho = 300;

  @override
  void didUpdateWidget(Pila o) {
    super.didUpdateWidget(o);
    final hay = [for (final c in widget.cuentas) c.id];
    if (hay.toSet().difference(orden.toSet()).isEmpty && orden.length == hay.length) return;
    final nuevas = [for (final id in hay) if (!orden.contains(id)) id];
    _mover([...nuevas, for (final id in orden) if (hay.contains(id)) id], entra: nuevas.firstOrNull);
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  _Lugar _lugar(String id) {
    final i = orden.indexOf(id).toDouble(), t = a.value, de = antes[id];
    if (t == 1 || de == null) {
      if (i == 0) return (fondo: 0, x: x, y: 0, z: 0);
      // Al jalar la del frente, las demás empiezan a acercarse.
      final p = (x.abs() / ancho).clamp(0.0, 1.0) * .5;
      return (fondo: i - p, x: 0, y: 0, z: i);
    }
    double entre(double a, double b, double t) => a + (b - a) * t;
    final c = Curves.easeInOutCubicEmphasized.transform(t);
    if (id == viaja && lado != 0) {
      final fuera = lado * ancho * 1.2;
      return t < .4
          ? (fondo: 0, x: entre(de.x, fuera, Curves.easeOut.transform(t / .4)), y: 0, z: -1)
          : (fondo: i, x: entre(fuera, 0, Curves.easeOutCubic.transform((t - .4) / .6)), y: 0, z: i);
    }
    if (id == viaja) {
      // Sale por arriba de la pila y baja hasta el frente.
      return (fondo: entre(de.fondo, i, c), x: 0, y: -math.sin(math.pi * t) * 96, z: t < .4 ? de.z : -1);
    }
    final hueco = viaja != null && lado == 0 && de.fondo < (antes[viaja]?.fondo ?? 0) ? math.sin(math.pi * t) * 30 : 0.0;
    return (fondo: entre(de.fondo, i, c), x: entre(de.x, 0, c), y: hueco, z: i);
  }

  void _mover(List<String> nuevo, {String? va, int hacia = 0, String? entra}) {
    antes = {for (final id in orden) id: _lugar(id)};
    if (entra != null) antes[entra] = (fondo: 0, x: ancho * 1.2, y: 0, z: -1);
    orden = nuevo;
    viaja = va;
    lado = hacia;
    x = 0;
    quieto(context) ? a.value = 1 : a.forward(from: 0);
  }

  void _elegir(List<String> nuevo, String va, int hacia) {
    HapticFeedback.selectionClick();
    _mover(nuevo, va: va, hacia: hacia);
    widget.alElegir(nuevo);
  }

  void _soltar(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (orden.length > 1 && (x.abs() > ancho * .25 || (v.abs() > 500 && v.sign == x.sign))) {
      _elegir([...orden.skip(1), orden.first], orden.first, x.sign.toInt());
    } else {
      _mover([...orden]);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        ancho = math.min(c.maxWidth, 420);
        final alto = Tarjeta.altoPara(context, ancho), atras = math.min(orden.length - 1, _asoman);
        final porId = {for (final x in widget.cuentas) x.id: x};
        final lugares = {for (final id in orden) if (porId.containsKey(id)) id: _lugar(id)};
        final dibujo = lugares.keys.toList()..sort((a, b) => lugares[b]!.z.compareTo(lugares[a]!.z));
        final franja = _franja * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5);
        return AnimatedContainer(
          duration: dura(context, media),
          curve: Curves.easeOutCubic,
          height: atras * franja + alto,
          child: Stack(alignment: Alignment.topCenter, clipBehavior: Clip.none, children: [
            for (final id in dibujo)
              if ((lugares[id]!, porId[id]!) case (final l, final cuenta))
                Positioned(
                  key: ValueKey(id),
                  top: (atras - math.min(l.fondo, atras)) * franja + l.y,
                  width: ancho,
                  height: alto,
                  child: Transform(
                    alignment: Alignment.topCenter,
                    transform: Matrix4.translationValues(l.x, 0, 0)
                      ..rotateZ(l.x / ancho * .07)
                      ..scaleByDouble(1 - .03 * math.min(l.fondo, _asoman), 1 - .03 * math.min(l.fondo, _asoman), 1, 1),
                    child: Visibility(
                      visible: l.fondo < _asoman + .99,
                      maintainState: true,
                      child: Builder(
                        builder: (context) => Semantics(
                          button: true,
                          selected: id == orden.first,
                          label: describir(cuenta),
                          excludeSemantics: true,
                          child: GestureDetector(
                            onTap: () => id == orden.first
                                ? widget.alAbrir(context, cuenta)
                                : _elegir([id, for (final o in orden) if (o != id) o], id, 0),
                            onHorizontalDragStart: id == orden.first ? (_) => a.value = 1 : null,
                            onHorizontalDragUpdate:
                                id == orden.first ? (d) => setState(() => x += d.delta.dx * (orden.length > 1 ? 1 : .25)) : null,
                            onHorizontalDragEnd: id == orden.first ? _soltar : null,
                            onHorizontalDragCancel: id == orden.first && x != 0 ? () => _mover([...orden]) : null,
                            child: Tarjeta(cuenta, frente: 1 - l.fondo.clamp(0.0, 1.0)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
          ]),
        );
      });
}

String describir(Cuenta c) => [
      c.nombre,
      tiposCuenta[c.tipo]?.$1.toLowerCase() ?? '',
      c.debe ? 'debes ${dinero(-c.centavos)}' : dinero(c.centavos),
      if (c.digitos.isNotEmpty) 'terminación ${c.digitos.split('').join(' ')}',
    ].where((s) => s.isNotEmpty).join(', ');

/// Una tarjeta. [frente] va de 0, cuando solo asoma su franja, a 1, cuando se ve completa.
class Tarjeta extends StatelessWidget {
  final Cuenta c;
  final double frente;
  const Tarjeta(this.c, {super.key, this.frente = 1});

  static double altoPara(BuildContext context, double ancho) =>
      math.max(ancho * .56, 112 + 66 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (tipo, icono) = tiposCuenta[c.tipo] ?? ('', Iconos.tarjeta);
    final suave = Colors.white.withValues(alpha: .86);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: TweenAnimationBuilder(
          tween: ColorTween(end: colorTarjeta(c.color)),
          duration: dura(context, media),
          builder: (_, color, hijo) => CustomPaint(painter: Cara(color!, c.diseno), child: hijo),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icono, size: 22, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    c.nombre.isEmpty ? 'Nombre' : c.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleMedium!.copyWith(color: Colors.white, fontFamily: 'Quicksand', fontSize: 18).grosor(700),
                  ),
                ),
                const SizedBox(width: 10),
                // Atrás asoma el saldo; al llegar al frente baja a su lugar grande. Uno se va antes de que entre el otro.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .36),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Stack(alignment: Alignment.centerRight, children: [
                      Opacity(
                        opacity: (1 - frente * 2).clamp(0, 1),
                        child: Text(dinero(c.centavos), style: t.titleMedium!.monto.copyWith(color: Colors.white)),
                      ),
                      Opacity(opacity: (frente * 2 - 1).clamp(0, 1), child: Text(tipo, style: t.bodyMedium!.copyWith(color: suave))),
                    ]),
                  ),
                ),
              ]),
              const Spacer(),
              Opacity(
                opacity: frente,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(c.tipo == 'credito' ? 'Debes' : 'Tienes', style: t.bodyMedium!.copyWith(color: suave)),
                      FittedBox(
                        child: Cifra(
                          c.tipo == 'credito' ? -c.centavos : c.centavos,
                          style: t.headlineMedium!.copyWith(color: Colors.white, fontSize: 32, height: 1.2),
                        ),
                      ),
                    ]),
                  ),
                  if (c.digitos.isNotEmpty)
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .3),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('•••• ${c.digitos}', style: t.titleMedium!.monto.copyWith(color: suave)),
                      ),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Renglón de tarjetas chicas para elegir una. Tocar la elegida la suelta si [opcional].
class EligeTarjeta extends StatelessWidget {
  final List<Cuenta> cuentas;
  final String elegida;
  final bool opcional;
  final ValueChanged<String> alElegir;
  const EligeTarjeta({super.key, required this.cuentas, required this.elegida, required this.alElegir, this.opcional = true});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), escala = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: margen),
      child: Row(spacing: 8, children: [
        for (final c in cuentas)
          Semantics(
            button: true,
            selected: c.id == elegida,
            label: describir(c),
            excludeSemantics: true,
            onTap: () => alElegir(c.id == elegida && opcional ? '' : c.id),
            child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                alElegir(c.id == elegida && opcional ? '' : c.id);
              },
              child: AnimatedContainer(
                duration: dura(context, corta),
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: c.id == elegida ? t.colorScheme.primary : Colors.transparent, width: 2),
                ),
                child: CustomPaint(
                  painter: Cara(colorTarjeta(c.color), c.diseno, radio: 10),
                  child: Container(
                  width: 124,
                  height: 26 + 34 * escala,
                  padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(children: [
                      Expanded(
                        child: Text(
                          c.nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textTheme.labelMedium!.copyWith(color: Colors.white).grosor(700),
                        ),
                      ),
                      AnimatedScale(
                        scale: c.id == elegida ? 1 : 0,
                        duration: dura(context, corta),
                        child: const Icon(Iconos.listo, size: 18, color: Colors.white),
                      ),
                    ]),
                    FittedBox(child: Text(dinero(c.centavos), style: t.textTheme.titleMedium!.monto.copyWith(color: Colors.white))),
                  ]),
                )),
              ),
            ),
          ),
      ]),
    );
  }
}

/// Crear o editar una tarjeta, viéndola cambiar mientras se escribe.
class FormaTarjeta extends StatefulWidget {
  final Cuenta? cuenta;
  const FormaTarjeta({super.key, this.cuenta});

  @override
  State<FormaTarjeta> createState() => _FormaTarjetaState();
}

class _FormaTarjetaState extends State<FormaTarjeta> {
  late final antes = widget.cuenta;
  late final nombre = TextEditingController(text: antes?.nombre), digitos = TextEditingController(text: antes?.digitos);
  late final _saldoAntes = antes == null ? '' : escrito(antes!.centavos.abs());
  late final saldo = TextEditingController(text: _saldoAntes);
  late String tipo = antes?.tipo ?? 'debito', color = antes?.color ?? 'azul', diseno = antes?.diseno ?? 'monedas';
  bool guardando = false, _colorElegido = false;

  @override
  void dispose() {
    nombre.dispose();
    digitos.dispose();
    saldo.dispose();
    super.dispose();
  }

  /// Nulo si lo escrito no es un monto.
  int? get centavos {
    if (antes != null && saldo.text == _saldoAntes && tipo == antes!.tipo) return antes!.centavos;
    final s = saldo.text.trim();
    final n = centavosDe(s) ?? (RegExp(r'^[0.,]*$').hasMatch(s) ? 0 : null);
    return n == null ? null : (tipo == 'credito' ? -n : n);
  }

  Cuenta get actual => Cuenta(
        id: antes?.id ?? '', nombre: nombre.text.trim(), tipo: tipo, color: color, diseno: diseno,
        digitos: tipo == 'efectivo' ? '' : digitos.text, centavos: centavos ?? 0,
      );

  Future<void> guardar() async {
    setState(() => guardando = true);
    try {
      await Nativo.guardarCuenta(actual);
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, Hecho('${actual.nombre}: guardada'));
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => guardando = false);
      avisar(context, Hecho(x.message ?? 'No se pudo guardar', null, Tono.falla));
    }
  }

  /// Aquí sí se pregunta: quitarla cambia cómo está repartido el dinero y no se puede deshacer.
  Future<void> quitar() async {
    final si = await confirmar(
      context,
      titulo: '¿Quitar ${antes!.nombre}?',
      detalle: 'Sus movimientos se conservan y tu total no cambia. Su dinero queda sin repartir, y lo que tenía apartado en metas se suelta.',
      accion: 'Quitar tarjeta',
    );
    if (!si) return;
    try {
      await Nativo.quitarCuenta(antes!.id);
      if (mounted) Navigator.pop(context, Hecho('Se quitó ${antes!.nombre}', null, Tono.borrado));
    } on PlatformException catch (x) {
      if (mounted) avisar(context, Hecho(x.message ?? 'No se pudo quitar', null, Tono.falla));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), listo = nombre.text.trim().isNotEmpty && centavos != null;
    void cambio(String _) => setState(() {});
    return Scaffold(
      appBar: AppBar(
        title: Text(antes == null ? 'Nueva tarjeta' : 'Editar tarjeta'),
        actions: [
          if (antes != null) IconButton(onPressed: quitar, icon: const Icon(Iconos.borrar), tooltip: 'Quitar tarjeta'),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(margen, 4, margen, 16), children: [
              LayoutBuilder(
                builder: (context, c) {
                  final w = math.min(c.maxWidth, 420.0);
                  return Center(child: SizedBox(width: w, height: Tarjeta.altoPara(context, w), child: ExcludeSemantics(child: Tarjeta(actual))));
                },
              ),
              const SizedBox(height: 18),
              Row(children: [
                for (final MapEntry(key: k, value: (n, i)) in tiposCuenta.entries)
                  Expanded(
                    child: Opcion(
                      i,
                      n,
                      elegida: tipo == k,
                      alTocar: (_) => setState(() {
                        HapticFeedback.selectionClick();
                        tipo = k;
                        if (antes == null && !_colorElegido) color = const {'credito': 'grafito', 'ahorro': 'verde', 'efectivo': 'mostaza'}[k] ?? 'azul';
                      }),
                    ),
                  ),
              ]),
              const SizedBox(height: 10),
              TextField(
                key: const Key('nombre'),
                controller: nombre,
                onChanged: cambio,
                maxLength: 24,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Nombre', hintText: 'Como la conoces: Nu, Nómina, Cartera', counterText: ''),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('saldo'),
                controller: saldo,
                onChanged: cambio,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                style: t.textTheme.titleLarge!.monto,
                decoration: InputDecoration(
                  prefixText: r'$ ',
                  labelText: tipo == 'credito' ? '¿Cuánto debes hoy?' : '¿Cuánto tienes hoy?',
                  errorText: centavos == null ? 'Escribe un monto, por ejemplo 1500' : null,
                ),
              ),
              if (tipo != 'efectivo') ...[
                const SizedBox(height: 12),
                TextField(
                  key: const Key('digitos'),
                  controller: digitos,
                  onChanged: cambio,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Últimos 4 números (opcional)', counterText: ''),
                ),
              ],
              const SizedBox(height: 16),
              Text('Color', style: t.textTheme.titleMedium),
              EligeColor(elegido: color, alElegir: (k) => setState(() {
                color = k;
                _colorElegido = true;
              })),
              const SizedBox(height: 14),
              Text('Diseño', style: t.textTheme.titleMedium),
              const SizedBox(height: 6),
              LayoutBuilder(builder: (context, caja) {
                final n = math.max(2, (caja.maxWidth / 78).floor()), w = (caja.maxWidth - 8 * (n - 1)) / n;
                return Wrap(spacing: 8, runSpacing: 10, children: [
                  for (final MapEntry(key: k, value: (nombre, _)) in disenosTarjeta.entries)
                    Semantics(
                      button: true,
                      selected: k == diseno,
                      label: 'Diseño $nombre',
                      excludeSemantics: true,
                      onTap: () => setState(() => diseno = k),
                      child: GestureDetector(
                        key: Key('diseno $k'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => diseno = k);
                        },
                        child: SizedBox(
                          width: w,
                          child: Column(children: [
                            AnimatedContainer(
                              duration: dura(context, corta),
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: k == diseno ? t.colorScheme.primary : Colors.transparent, width: 2),
                              ),
                              child: AspectRatio(aspectRatio: 1.55, child: CustomPaint(painter: Cara(colorTarjeta(color), k, radio: 8))),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.textTheme.labelMedium!.copyWith(color: k == diseno ? t.colorScheme.primary : null).grosor(k == diseno ? 800 : 500),
                            ),
                          ]),
                        ),
                      ),
                    ),
                ]);
              }),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
            child: FilledButton(
              key: const Key('guardar tarjeta'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: listo && !guardando ? guardar : null,
              child: Text(
                nombre.text.trim().isEmpty
                    ? 'Escribe un nombre'
                    : tipo == 'credito' ? 'Guardar con deuda de ${pesos((centavos ?? 0).abs())}' : 'Guardar con ${pesos(centavos ?? 0)}',
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class EligeColor extends StatelessWidget {
  final String elegido;
  final ValueChanged<String> alElegir;
  const EligeColor({super.key, required this.elegido, required this.alElegir});

  @override
  Widget build(BuildContext context) => Wrap(children: [
        for (final MapEntry(key: k, value: c) in coloresTarjeta.entries)
          Semantics(
            button: true,
            selected: k == elegido,
            label: k,
            child: InkResponse(
              radius: 26,
              onTap: () => alElegir(k),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: .3))),
                  child: AnimatedScale(
                    scale: k == elegido ? 1 : 0,
                    duration: dura(context, corta),
                    child: const Icon(Iconos.listo, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
      ]);
}

/// Mover dinero de una tarjeta a otra: un retiro, un ahorro o el pago de la de crédito.
class PasarDinero extends StatefulWidget {
  final Cuenta de;
  final List<Cuenta> otras;

  /// Al revés: el dinero llega a [de] desde la que se elija.
  final bool alReves;
  final int? centavos;
  const PasarDinero({super.key, required this.de, required this.otras, this.alReves = false, this.centavos});

  @override
  State<PasarDinero> createState() => _PasarState();
}

class _PasarState extends State<PasarDinero> {
  late final monto = TextEditingController(text: widget.centavos == null ? '' : escrito(widget.centavos!));
  late String a = widget.otras.first.id;
  String? falla;

  @override
  void dispose() {
    monto.dispose();
    super.dispose();
  }

  Future<void> pasar(int n) async {
    final otra = widget.otras.firstWhere((c) => c.id == a);
    final (sale, llega) = widget.alReves ? (otra, widget.de) : (widget.de, otra);
    try {
      await Nativo.pasar(sale.id, llega.id, n);
      if (mounted) Navigator.pop(context, Hecho('Pasaste ${pesos(n)} a ${llega.nombre}', () => Nativo.pasar(llega.id, sale.id, n)));
    } on PlatformException catch (x) {
      if (mounted) setState(() => falla = x.message ?? 'No se pudo pasar');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), n = centavosDe(monto.text);
    final destino = widget.alReves ? widget.de : widget.otras.firstWhere((c) => c.id == a);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: 12 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 0, margen, 4),
            child: Text('Pasar dinero ${widget.alReves ? 'a' : 'de'} ${widget.de.nombre}', style: t.textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 0, margen, 14),
            child: Text('No cuenta como ingreso ni egreso. ${widget.alReves ? '¿De cuál salió?' : '¿A cuál?'}', style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant)),
          ),
          EligeTarjeta(cuentas: widget.otras, elegida: a, opcional: false, alElegir: (x) => setState(() => a = x)),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
              TextField(
                key: const Key('pasar'),
                controller: monto,
                autofocus: widget.centavos == null,
                onChanged: (_) => setState(() => falla = null),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                style: t.textTheme.headlineMedium,
                decoration: InputDecoration(prefixText: r'$ ', labelText: '¿Cuánto?', errorText: falla),
              ),
              FilledButton(
                onPressed: n == null ? null : () => pasar(n),
                child: Text(n == null ? 'Escribe un monto' : 'Pasar ${pesos(n)} a ${destino.nombre}'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
