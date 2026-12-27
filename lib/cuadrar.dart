import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'avisos.dart';
import 'datos.dart';
import 'iconos.dart';
import 'inversiones.dart';
import 'main.dart';
import 'piezas.dart';
import 'tarjetas.dart';
import 'tema.dart';

/// "hoy", "ayer" o "el lunes 3 de agosto", para seguir una frase.
String elDia(String fecha) => switch (diaBonito(fecha)) { 'Hoy' => 'hoy', 'Ayer' => 'ayer', final d => 'el ${d.toLowerCase()}' };

/// Lo que cambia el saldo de su tarjeta.
int _efecto(Mov m) => m.ingreso ? m.centavos : -m.centavos;

/// Movimientos que explicarían la [diferencia]: uno repetido en la tarjeta, o uno que se anotó en otra o en ninguna.
List<Mov> sospechosos(List<Mov> todos, String cuenta, int diferencia) => diferencia == 0
    ? const []
    : todos.where((m) => _efecto(m) == (m.cuenta == cuenta ? -diferencia : diferencia)).take(3).toList();

/// Comparar una tarjeta con lo que dice el banco y buscar de dónde sale la diferencia.
class PantallaCuadrar extends StatefulWidget {
  final PrincipalState app;
  final Cuenta cuenta;
  const PantallaCuadrar(this.app, this.cuenta, {super.key});

  @override
  State<PantallaCuadrar> createState() => _PantallaCuadrarState();
}

class _PantallaCuadrarState extends State<PantallaCuadrar> {
  PrincipalState get app => widget.app;
  Cuenta get c => app.estado.value?.cuentas.where((x) => x.id == widget.cuenta.id).firstOrNull ?? widget.cuenta;

  /// Lo que dice MiVaro, sin lo que se había dejado por aclarar.
  int get esperado => c.centavos - c.diferencia;
  int _antes = 0;

  // Si quedó algo por aclarar, ya se sabe cuánto decía el banco.
  late final monto = TextEditingController(text: c.diferencia == 0 ? '' : escrito(c.centavos.abs()));
  bool guardando = false, _guardado = false;

  bool get credito => c.tipo == 'credito';
  bool get efectivo => c.tipo == 'efectivo';

  /// Nulo si todavía no se escribe un monto.
  int? get contado {
    final s = monto.text.trim();
    final n = centavosDe(s) ?? (RegExp(r'^0+([.]0{0,2})?$').hasMatch(s) ? 0 : null);
    return n == null ? null : (credito ? -n : n);
  }

  @override
  void initState() {
    super.initState();
    _antes = esperado;
    app.estado.addListener(_cambio);
  }

  @override
  void dispose() {
    app.estado.removeListener(_cambio);
    monto.dispose();
    super.dispose();
  }

  /// Se anotó o se corrigió algo desde aquí: si con eso ya cuadra se guarda solo, y lo pendiente baja a lo que falte.
  void _cambio() {
    setState(() {});
    if (esperado == _antes) return;
    _antes = esperado;
    _guardado = false;
    if (contado case final n? when n == esperado || c.diferencia != 0) _guardar(n, dejar: c.diferencia != 0);
  }

  Future<int?> _guardar(int n, {bool dejar = false}) async {
    try {
      final falta = await Nativo.cuadrar(c.id, n, dejar: dejar);
      _guardado = falta == 0;
      await app.cargar();
      return falta;
    } on PlatformException catch (x) {
      if (mounted) avisar(context, Hecho(x.message ?? 'No se pudo guardar', null, Tono.falla));
      return null;
    }
  }

  Future<void> terminar(int n, {bool dejar = false}) async {
    setState(() => guardando = true);
    final nombre = c.nombre, falta = _guardado ? 0 : await _guardar(n, dejar: dejar);
    if (!mounted) return;
    if (falta == null) return setState(() => guardando = false);
    HapticFeedback.mediumImpact();
    Navigator.pop(context);
    app.decir(falta == 0 ? Hecho('$nombre cuadra') : Hecho('Quedan ${pesos(falta.abs())} por aclarar', null, Tono.nota));
  }

  Future<void> pasar(int diferencia, List<Cuenta> otras) async {
    final h = await showModalBottomSheet<Hecho>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PasarDinero(de: c, otras: otras, alReves: diferencia > 0, centavos: diferencia.abs()),
    );
    if (h == null) return;
    await app.cargar();
    app.decir(h);
  }

  String _dice(int diferencia) {
    final n = pesos(diferencia.abs()), menos = diferencia < 0;
    if (credito) return 'Tu banco dice que debes $n ${menos ? 'más' : 'menos'}';
    return efectivo ? 'Tienes $n ${menos ? 'menos' : 'más'} de lo anotado' : 'Hay $n ${menos ? 'menos' : 'más'} en tu banco';
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), e = app.estado.value!, n = contado;
    final diferencia = n == null ? null : n - esperado;
    return Scaffold(
      appBar: AppBar(title: Text('Cuadrar ${c.nombre}')),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.only(top: 4, bottom: 16), children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: margen),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(credito ? 'Según MiVaro debes' : 'Según MiVaro tienes', style: t.textTheme.bodyLarge),
                  FittedBox(child: Text(pesos(credito ? -esperado : esperado), style: t.textTheme.displaySmall!.monto)),
                  const SizedBox(height: 14),
                  TextField(
                    key: const Key('contado'),
                    controller: monto,
                    onChanged: (_) => setState(() => _guardado = false),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                    style: t.textTheme.headlineMedium,
                    decoration: InputDecoration(
                      prefixText: r'$ ',
                      labelText: credito ? '¿Cuánto debes según tu banco?' : efectivo ? '¿Cuánto cuentas?' : '¿Cuánto dice tu banco?',
                    ),
                  ),
                ]),
              ),
              if (diferencia == null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0),
                  child: Text(
                    c.cuadro.isEmpty
                        ? 'Si no coincide, aquí verás la diferencia y los movimientos donde puede estar.'
                        : 'Cuadró ${elDia(c.cuadro)}. Si hoy no coincide, solo hay que revisar desde entonces.',
                    style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                )
              else if (diferencia == 0)
                const Vacio(icono: Iconos.listo, titulo: 'Cuadra', detalle: 'Lo anotado coincide con lo que hay de verdad.')
              else
                ..._buscar(e, diferencia, n!),
            ]),
          ),
          if (diferencia == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                onPressed: guardando ? null : () => terminar(n!),
                child: const Text('Listo'),
              ),
            ),
        ]),
      ),
    );
  }

  List<Widget> _buscar(Estado e, int diferencia, int n) {
    final t = Theme.of(context), suave = t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant);
    final otras = [for (final x in e.cuentas) if (x.id != c.id) x];
    final quiza = sospechosos(e.movimientos, c.id, diferencia);
    bool toca(String fecha) => fecha.compareTo(c.cuadro) >= 0;
    final suyos = <(String, Widget)>[
      for (final m in e.movimientos)
        if (m.cuenta == c.id && toca(m.fecha) && !quiza.contains(m))
          (m.fecha, FilaMov(app, e, m, key: ValueKey(m.id), conFecha: true, conCuenta: false)),
      for (final p in c.pases) if (toca(p.fecha)) (p.fecha, _FilaPase(p)),
      for (final i in e.inversiones)
        for (final o in i.operaciones)
          if (o.cuenta == c.id && toca(o.fecha)) (o.fecha, FilaOperacion(app, e, i, o, key: ValueKey(o.id), enTarjeta: true)),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(margen, 18, margen, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_dice(diferencia), key: const Key('diferencia'), style: t.textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(
            e.pendientes.isEmpty ? '¿Qué pasó?' : '¿Qué pasó? Puede ser ${e.pendientes.length == 1 ? 'el aviso' : 'uno de los ${e.pendientes.length} avisos'} que falta registrar en Inicio.',
            style: suave,
          ),
        ]),
      ),
      Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, texto, f) in [
          (Iconos.agregar, 'Me faltó anotar algo', (BuildContext x) => app.anotar(
                desde: x,
                enCirculo: true,
                mov: Mov(fecha: iso(DateTime.now()), concepto: '', categoria: '', ingreso: diferencia > 0, centavos: diferencia.abs(), cuenta: c.id),
              )),
          if (otras.isNotEmpty) (Iconos.pasar, 'Pasé dinero', (BuildContext _) => pasar(diferencia, otras)),
          (Iconos.pregunta, 'No sé qué fue', (BuildContext _) => guardando ? null : terminar(n, dejar: true)),
        ])
          Flexible(child: SizedBox(width: 104, child: Opcion(i, texto, alTocar: f))),
      ]),
      if (quiza.isNotEmpty) ...[
        const Seccion('Podría ser esto'),
        for (final m in quiza) ...[
          FilaMov(app, e, m, key: ValueKey('quiza ${m.id}'), conFecha: true),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 0, margen, 6),
            child: Text(
              m.cuenta == c.id
                  ? 'Es del mismo monto. Si está repetido, elimínalo.'
                  : '${m.cuenta.isEmpty ? 'No tiene tarjeta' : 'Está en otra tarjeta'}. Si fue con ${c.nombre}, tócalo para cambiarla.',
              style: t.textTheme.bodySmall,
            ),
          ),
        ],
      ],
      Seccion(c.cuadro.isEmpty ? 'Lo último de ${c.nombre}' : 'Desde que cuadró, ${elDia(c.cuadro)}'),
      if (suyos.isEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: margen), child: Text('No hay nada anotado.', style: suave)),
      for (final (_, w) in suyos.take(60)) w,
    ];
  }
}

class _FilaPase extends StatelessWidget {
  final Pase p;
  const _FilaPase(this.p);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), llega = p.centavos > 0;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: margen),
      minTileHeight: 64,
      leading: const IconoCirculo(Iconos.pasar),
      title: Text(p.otra.isEmpty ? 'Cambio de saldo' : '${llega ? 'Pase de' : 'Pase a'} ${p.otra}', style: t.textTheme.bodyLarge!.grosor(600)),
      subtitle: Text(diaBonito(p.fecha), style: t.textTheme.bodySmall),
      trailing: Text('${llega ? '+' : '−'}${pesos(p.centavos.abs())}', style: t.textTheme.titleMedium!.monto),
    );
  }
}
