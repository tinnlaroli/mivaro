import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'datos.dart';
import 'deslizar.dart';
import 'graficas.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'tarjetas.dart';
import 'tema.dart';
import 'vista.dart';

const tiposInversion = {
  'cripto': ('Cripto', Iconos.cripto),
  'accion': ('Acción', Iconos.accion),
  'fondo': ('Fondo', Iconos.fondo),
  'otro': ('Otra', Iconos.otraInversion),
};

IconData _icono(String tipo) => tiposInversion[tipo]?.$2 ?? Iconos.otraInversion;

/// Las comunes se eligen sin buscar en internet.
const _comunes = [
  ('bitcoin', 'BTC', 'Bitcoin'), ('ethereum', 'ETH', 'Ethereum'), ('solana', 'SOL', 'Solana'), ('ripple', 'XRP', 'XRP'), ('tether', 'USDT', 'Tether'),
];

String _cuantas(int cantidad, String simbolo) => montosOcultos.value ? '•• $simbolo' : '${cantidadEscrita(cantidad)} $simbolo';

/// Con palabras y no solo con color: "Ganas $120 (4.5%)".
String resultado(int valor, int costo) {
  final d = valor - costo;
  if (d == 0) return 'Vale lo mismo que te costó';
  final p = costo == 0 ? '' : ' (${(d.abs() * 100 / costo).toStringAsFixed(1)}%)';
  return '${d > 0 ? 'Ganas' : 'Pierdes'} ${dinero(d.abs())}$p';
}

String _delDia(String fecha) => switch (diaBonito(fecha)) { 'Hoy' => 'de hoy', 'Ayer' => 'de ayer', final d => 'del ${d.toLowerCase()}' };

/// Valor en el tiempo desde la primera compra.
List<(DateTime, int)> _puntos(Iterable<Inversion> l, int dias) {
  final hoy = DateTime.now(), n = l.first.valores.length;
  final suma = [for (var i = 0; i < n; i++) l.fold(0, (a, x) => a + x.valores[i])];
  final primero = suma.indexWhere((v) => v > 0);
  final desde = [n - dias - 1, primero, 0].reduce((a, b) => a > b ? a : b).clamp(0, n - 2);
  return [for (var i = desde; i < n; i++) (DateTime(hoy.year, hoy.month, hoy.day - (n - 1 - i)), suma[i])];
}

/// La gráfica del valor, sobre el mismo verde que la del saldo.
class _Grafica extends StatefulWidget {
  final List<Inversion> l;
  const _Grafica(this.l);

  @override
  State<_Grafica> createState() => _GraficaState();
}

class _GraficaState extends State<_Grafica> {
  int plazo = 30;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 16, margen, 0),
        child: DecoratedBox(
          decoration: BoxDecoration(color: Tonos.de(context).panel, borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            child: Column(children: [
              LineaSaldo(puntos: _puntos(widget.l, plazo), alto: 120, de: 'del valor aproximado'),
              const SizedBox(height: 4),
              Plazos(plazo: plazo, alElegir: (p) => setState(() => plazo = p)),
            ]),
          ),
        ),
      );
}

/// Lo que se tiene invertido, dentro de Cartera. Solo es seguimiento.
class VistaInversiones extends StatelessWidget {
  final PrincipalState app;
  final Estado e;
  const VistaInversiones(this.app, this.e, {super.key});

  static Future<void> agregar(PrincipalState app, Estado e, BuildContext desde) async {
    final h = await abrirEnCirculo<Hecho>(desde, desde, FormaOperacion(estado: e), icono: Iconos.agregar);
    if (h != null) await app.trasOperacion(h);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), suave = t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant);
    final abajo = EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom);
    if (e.inversiones.isEmpty) {
      return SingleChildScrollView(
        padding: abajo,
        child: Vacio(
          icono: Iconos.accion,
          titulo: 'Mira cómo van tus inversiones',
          detalle: 'Anota lo que tienes en cripto, acciones o fondos. El precio de cripto se actualiza solo; los demás los escribes tú. '
              'MiVaro no compra, no vende ni recomienda.',
          acciones: [
            Builder(
              builder: (c) => FilledButton.icon(
                onPressed: () => agregar(app, e, c),
                icon: const Icon(Iconos.agregar),
                label: const Text('Agregar la primera'),
              ),
            ),
          ],
        ),
      );
    }
    final tengo = [for (final i in e.inversiones) if (i.cantidad > 0) i]..sort((a, b) => b.valor.compareTo(a.valor));
    final otras = [for (final i in e.inversiones) if (i.cantidad == 0) i];
    final valor = tengo.fold(0, (a, i) => a + i.valor), costo = tengo.fold(0, (a, i) => a + i.costo);
    final fechas = [for (final i in tengo) i.fechaPrecio]..sort();
    final conFuente = e.inversiones.any((i) => i.fuenteId.isNotEmpty);
    return RefreshIndicator(
      onRefresh: () => app.precios(forzar: true),
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: abajo, children: [
        if (tengo.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: margen),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Valor aproximado', style: t.textTheme.bodyLarge),
              FittedBox(child: Cifra(valor, style: t.textTheme.displayMedium!.copyWith(height: 1.15))),
              Text(resultado(valor, costo), style: t.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                fechas.first == fechas.last ? 'Con precios ${_delDia(fechas.first)}.' : 'El precio más viejo es ${_delDia(fechas.first)}.',
                style: suave,
              ),
            ]),
          ),
          _Grafica(tengo),
        ],
        const Seccion('Lo que tienes'),
        if (tengo.isEmpty)
          Padding(padding: const EdgeInsets.symmetric(horizontal: margen), child: Text('Por ahora, nada.', style: suave)),
        ListaViva(children: [for (final i in tengo) _Fila(app, i, key: ValueKey(i.id))]),
        if (otras.isNotEmpty) ...[
          const Seccion('Lo que ya no tienes'),
          ListaViva(children: [for (final i in otras) _Fila(app, i, key: ValueKey(i.id))]),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(margen, 18, margen, 0),
          child: Text(
            'No se suma a lo que te queda, porque no es dinero para gastar. MiVaro solo lleva la cuenta: no compra, no vende ni recomienda.',
            style: t.textTheme.bodySmall,
          ),
        ),
        if (conFuente) const _Credito(),
      ]),
    );
  }
}

/// CoinGecko pide que se diga de dónde vienen sus datos.
class _Credito extends StatelessWidget {
  const _Credito();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: TextButton(
            onPressed: () => Nativo.texto('abrir', 'https://www.coingecko.com/'),
            child: const Text('Precios de cripto por CoinGecko'),
          ),
        ),
      );
}

class _Fila extends StatelessWidget {
  final PrincipalState app;
  final Inversion i;
  const _Fila(this.app, this.i, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    late BuildContext circulo;
    return MergeSemantics(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: margen),
        minTileHeight: 68,
        leading: Builder(builder: (c) {
          circulo = c;
          return IconoCirculo(_icono(i.tipo));
        }),
        title: Text(i.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyLarge!.grosor(600)),
        subtitle: Text(
          i.cantidad > 0
              ? '${_cuantas(i.cantidad, i.simbolo)}\n${resultado(i.valor, i.costo)}'
              : i.operaciones.isEmpty ? 'Sin compras anotadas' : _realizado(i.realizado),
          style: t.textTheme.bodySmall,
        ),
        trailing: i.cantidad > 0 ? Text(dinero(i.valor), style: t.textTheme.titleMedium!.monto) : const Icon(Iconos.derecha, size: 20),
        onTap: () => abrirEnCirculo<void>(context, circulo, PantallaInversion(app, i.id), icono: _icono(i.tipo)),
      ),
    );
  }
}

String _realizado(int r) => r == 0 ? 'Vendiste sin ganar ni perder' : 'Al vender ${r > 0 ? 'ganaste' : 'perdiste'} ${dinero(r.abs())}';

/// Una compra o una venta. En una tarjeta se dice de qué fue; en su inversión, solo qué se hizo.
class FilaOperacion extends StatelessWidget {
  final PrincipalState app;
  final Estado e;
  final Inversion i;
  final Operacion o;
  final bool enTarjeta;
  const FilaOperacion(this.app, this.e, this.i, this.o, {super.key, this.enTarjeta = false});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context);
    final que = switch (o.tipo) { 'compra' => 'Compra', 'venta' => 'Venta', 'entrada' => 'Ya lo tenías', 'dividendo' => 'Dividendo', _ => 'Salió' };
    final cuenta = e.cuentas.where((c) => c.id == o.cuenta).firstOrNull?.nombre;
    Future<void> editar() async {
      final h = await abrirDesde<Hecho>(context, context, FormaOperacion(estado: e, inversion: i, operacion: o));
      if (h != null) await app.trasOperacion(h);
    }

    return MergeSemantics(
      child: Deslizable(
        derecha: Gesto(
          Iconos.borrar, 'Eliminar', tonos.gastoTexto,
          confirma: () => confirmar(
            context,
            titulo: '¿Eliminar esta ${o.compra ? 'compra' : 'venta'}?',
            detalle: '${_cuantas(o.cantidad, i.simbolo)} por ${dinero(o.centavos)}, ${diaBonito(o.fecha).toLowerCase()}.'
                '${cuenta == null ? '' : ' El dinero ${o.compra ? 'regresa a' : 'sale de'} $cuenta.'}',
            accion: 'Eliminar',
          ),
          hacer: (_) => app.hacer(
            () => Nativo.borrarOperacion(o.id),
            Hecho('Se eliminó la ${o.compra ? 'compra' : 'venta'} de ${i.simbolo}', () => Nativo.guardarOperacion(i, o), Tono.borrado),
          ),
        ),
        izquierda: Gesto(Iconos.editar, 'Editar', tonos.ahorro, hacer: (_) => editar()),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: margen),
          minTileHeight: 64,
          leading: IconoCirculo(enTarjeta ? _icono(i.tipo) : o.compra ? Iconos.entro : Iconos.salio),
          title: Text(enTarjeta ? '$que de ${i.nombre}' : que, style: t.textTheme.bodyLarge!.grosor(600)),
          subtitle: Text(
            [_cuantas(o.cantidad, i.simbolo), diaBonito(o.fecha).toLowerCase(), if (!enTarjeta) ?cuenta].join(', '),
            style: t.textTheme.bodySmall,
          ),
          trailing: Text(
            '${!enTarjeta ? '' : o.compra ? '−' : '+'}${dinero(o.centavos)}',
            style: t.textTheme.titleMedium!.monto,
          ),
          onTap: editar,
        ),
      ),
    );
  }
}

/// Una inversión: cuánto vale, cómo ha cambiado y sus compras y ventas.
class PantallaInversion extends StatelessWidget {
  final PrincipalState app;
  final String id;
  const PantallaInversion(this.app, this.id, {super.key});

  Future<void> _anotar(BuildContext desde, Estado e, Inversion i, {required bool compra}) async {
    final h = await abrirEnCirculo<Hecho>(
      desde, desde, FormaOperacion(estado: e, inversion: i, compra: compra), icono: compra ? Iconos.entro : Iconos.salio,
    );
    if (h != null) await app.trasOperacion(h);
  }

  Future<void> _precio(BuildContext context, Inversion i) async {
    final v = await showModalBottomSheet<double>(context: context, isScrollControlled: true, builder: (_) => _Precio(i));
    if (v != null) await app.hacer(() => Nativo.ponerPrecio(i.id, v), const Hecho('Precio actualizado'));
  }

  Future<void> _borrar(BuildContext context, Inversion i) async {
    final si = await confirmar(
      context,
      titulo: '¿Eliminar ${i.nombre}?',
      detalle: 'Se borran sus compras y ventas, y tus tarjetas quedan como si no hubieran pasado. No se puede deshacer.',
      accion: 'Eliminar',
    );
    if (!si || !context.mounted) return;
    Navigator.pop(context);
    await app.hacer(() => Nativo.texto('borrarInversion', i.id), Hecho('Se eliminó ${i.nombre}', null, Tono.borrado));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: app.estado,
        builder: (context, estado, _) {
          final e = estado!, t = Theme.of(context);
          final suave = t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant);
          final i = e.inversiones.where((x) => x.id == id).firstOrNull;
          // Se acaba de eliminar y la pantalla se está cerrando.
          if (i == null) return Scaffold(appBar: AppBar());
          return Scaffold(
            appBar: AppBar(
              title: Text(i.nombre),
              actions: [
                IconButton(onPressed: () => _borrar(context, i), icon: const Icon(Iconos.borrar), tooltip: 'Eliminar inversión'),
                const SizedBox(width: 6),
              ],
            ),
            body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 4, margen, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i.cantidad > 0 ? 'Tienes ${_cuantas(i.cantidad, i.simbolo)}, aprox.' : 'Ya no tienes', style: t.textTheme.bodyLarge),
                  FittedBox(child: Cifra(i.valor, style: t.textTheme.displayMedium)),
                  if (i.cantidad > 0) ...[
                    Text(resultado(i.valor, i.costo), style: t.textTheme.titleMedium),
                    Text('Te costó ${dinero(i.costo)}.', style: suave),
                  ],
                  if (i.realizado != 0) Text('${_realizado(i.realizado)}.', style: suave),
                  if (i.fechaPrecio.isNotEmpty)
                    Text(
                      i.origen == 'operacion'
                          ? 'Usa lo que pagaste ${_delDia(i.fechaPrecio).replaceFirst('de ', '').replaceFirst('del ', 'el ')}: ${precioBonito(i.precio)} por ${i.simbolo}.'
                          : '1 ${i.simbolo} vale ${precioBonito(i.precio)}, precio ${_delDia(i.fechaPrecio)}.',
                      style: suave,
                    ),
                ]),
              ),
              if (i.cantidad > 0) _Grafica([i]),
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 18, margen, 0),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (final (ic, n, f) in [
                    (Iconos.entro, 'Anotar compra', (BuildContext c) => _anotar(c, e, i, compra: true)),
                    if (i.cantidad > 0) (Iconos.salio, 'Anotar venta', (BuildContext c) => _anotar(c, e, i, compra: false)),
                    if (i.fuenteId.isEmpty) (Iconos.etiqueta, 'Poner precio', (BuildContext _) => _precio(context, i)),
                  ])
                    SizedBox(width: 104, child: Opcion(ic, n, alTocar: f)),
                ]),
              ),
              const Seccion('Compras y ventas'),
              if (i.operaciones.isEmpty)
                Padding(padding: const EdgeInsets.symmetric(horizontal: margen), child: Text('Todavía nada.', style: suave)),
              ListaViva(children: [for (final o in i.operaciones) FilaOperacion(app, e, i, o, key: ValueKey(o.id))]),
              if (i.fuenteId.isNotEmpty) const _Credito(),
            ]),
          );
        },
      );
}

class _Precio extends StatefulWidget {
  final Inversion i;
  const _Precio(this.i);

  @override
  State<_Precio> createState() => _PrecioState();
}

class _PrecioState extends State<_Precio> {
  final precio = TextEditingController();

  @override
  void dispose() {
    precio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = cantidadDe(precio.text), v = c == null ? null : c / unidad;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(margen, 0, margen, 12 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          Text('¿Cuánto vale hoy ${widget.i.simbolo}?', style: t.textTheme.titleLarge),
          TextField(
            key: const Key('precio'),
            controller: precio,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
            style: t.textTheme.headlineMedium,
            decoration: const InputDecoration(prefixText: r'$ ', labelText: 'Precio de una, en pesos'),
          ),
          FilledButton(
            onPressed: v == null ? null : () => Navigator.pop(context, v),
            child: Text(v == null ? 'Escribe un precio' : 'Guardar ${precioBonito(v)}'),
          ),
        ]),
      ),
    );
  }
}

/// Anotar o corregir una compra o una venta. Sin [inversion], primero se elige qué es.
class FormaOperacion extends StatefulWidget {
  final Estado estado;
  final Inversion? inversion;
  final Operacion? operacion;
  final bool compra;
  const FormaOperacion({super.key, required this.estado, this.inversion, this.operacion, this.compra = true});

  @override
  State<FormaOperacion> createState() => _FormaOperacionState();
}

class _FormaOperacionState extends State<FormaOperacion> {
  late final antes = widget.operacion;
  late bool compra = antes?.compra ?? widget.compra;
  late final cantidad = TextEditingController(text: antes == null ? '' : cantidadEscrita(antes!.cantidad));
  late final monto = TextEditingController(text: antes == null ? '' : escrito(antes!.centavos));
  late DateTime fecha = antes == null ? DateTime.now() : DateTime.parse(antes!.fecha);
  late String cuenta = antes?.cuenta ?? '';
  final buscado = TextEditingController(), simbolo = TextEditingController(), nombre = TextEditingController();
  String tipo = 'cripto';

  /// La cripto elegida de la lista. Nula si se está escribiendo a mano.
  Inversion? elegida;
  bool aMano = false, guardando = false, buscando = false;
  List<Inversion>? hallazgos;
  String? falla;

  @override
  void dispose() {
    for (final c in [cantidad, monto, buscado, simbolo, nombre]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _escribe => tipo != 'cripto' || aMano;

  Inversion? get que =>
      widget.inversion ??
      (_escribe
          ? simbolo.text.trim().isEmpty ? null : Inversion.nueva(tipo: tipo, simbolo: simbolo.text.trim().toUpperCase(), nombre: nombre.text.trim())
          : elegida);

  Future<void> buscar() async {
    if (buscado.text.trim().isEmpty || buscando) return;
    FocusScope.of(context).unfocus();
    setState(() {
      buscando = true;
      falla = null;
    });
    try {
      final l = await Nativo.buscarCripto(buscado.text.trim());
      if (mounted) setState(() => hallazgos = l);
    } on PlatformException catch (x) {
      if (mounted) setState(() => falla = x.message ?? 'No se pudo buscar');
    } finally {
      if (mounted) setState(() => buscando = false);
    }
  }

  Future<void> elegirFecha() async {
    final d = await showDatePicker(
      context: context,
      initialDate: fecha,
      firstDate: DateTime(2009),
      lastDate: DateTime.now(),
      switchToInputEntryModeIcon: const Icon(Iconos.editar),
      switchToCalendarEntryModeIcon: const Icon(Iconos.calendario),
    );
    if (d != null && mounted) setState(() => fecha = d);
  }

  Future<void> guardar(Inversion i, int n, int c) async {
    setState(() => guardando = true);
    try {
      await Nativo.guardarOperacion(
        i, Operacion(id: antes?.id ?? '', fecha: iso(fecha), compra: compra, cantidad: n, centavos: c, cuenta: cuenta, nota: antes?.nota ?? ''),
      );
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, Hecho('${compra ? 'Compra' : 'Venta'} de ${i.simbolo} guardada'));
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => guardando = false);
      avisar(context, Hecho(x.message ?? 'No se pudo guardar', null, Tono.falla));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), suave = t.textTheme.bodySmall!;
    final i = que, n = cantidadDe(cantidad.text), c = centavosDe(monto.text);
    final clave = i?.simbolo ?? '';
    void cambio(String _) => setState(() {});
    return Scaffold(
      appBar: AppBar(title: Text(widget.inversion == null ? 'Nueva inversión' : antes != null ? 'Editar en ${widget.inversion!.nombre}' : widget.inversion!.nombre)),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.only(top: 4, bottom: 16), children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: margen),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (widget.inversion == null) ..._elegir(t) else
                    Segmentos(
                      opciones: const [('Compra', Iconos.entro), ('Venta', Iconos.salio)],
                      elegido: compra ? 0 : 1,
                      color: t.colorScheme.primary,
                      sobre: t.colorScheme.onPrimary,
                      alElegir: (x) => setState(() => compra = x == 0),
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('cantidad'),
                    controller: cantidad,
                    onChanged: cambio,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                    style: t.textTheme.titleLarge!.monto,
                    decoration: InputDecoration(labelText: compra ? '¿Cuánto compraste?' : '¿Cuánto vendiste?', hintText: '0.005', suffixText: clave),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('monto'),
                    controller: monto,
                    onChanged: cambio,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                    style: t.textTheme.titleLarge!.monto,
                    decoration: InputDecoration(
                      prefixText: r'$ ',
                      labelText: compra ? '¿Cuánto pagaste en total?' : '¿Cuánto recibiste en total?',
                      helperText: n == null || c == null
                          ? 'En pesos, con comisión'
                          : 'Sale a ${precioBonito(c / 100 / (n / unidad))} por ${clave.isEmpty ? 'una' : clave}',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(onPressed: elegirFecha, icon: const Icon(Iconos.calendario), label: Text(diaBonito(iso(fecha)))),
                  ),
                  if (widget.estado.cuentas.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(compra ? '¿De qué tarjeta salió?' : '¿A qué tarjeta llegó?', style: t.textTheme.titleMedium),
                    const SizedBox(height: 8),
                  ],
                ]),
              ),
              if (widget.estado.cuentas.isNotEmpty) EligeTarjeta(cuentas: widget.estado.cuentas, elegida: cuenta, alElegir: (x) => setState(() => cuenta = x)),
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 8, margen, 0),
                child: Text(
                  cuenta.isEmpty
                      ? compra
                          ? 'Sin tarjeta, se toma como algo que ya tenías: no cambia lo que te queda.'
                          : 'Sin tarjeta, solo baja tu inversión: no cambia lo que te queda.'
                      : compra
                          ? 'Baja lo que te queda, pero no cuenta como egreso.'
                          : 'Sube lo que te queda, pero no cuenta como ingreso.',
                  style: suave,
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
            child: FilledButton(
              key: const Key('guardar operacion'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: i == null || n == null || c == null || guardando ? null : () => guardar(i, n, c),
              child: Text(
                i == null
                    ? 'Elige qué es'
                    : n == null
                        ? compra ? 'Escribe cuánto compraste' : 'Escribe cuánto vendiste'
                        : c == null ? 'Escribe el total' : 'Guardar ${compra ? 'compra' : 'venta'} de ${pesos(c)}',
              ),
            ),
          ),
        ]),
      ),
    );
  }

  List<Widget> _elegir(ThemeData t) => [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final MapEntry(key: k, value: (n, ic)) in tiposInversion.entries)
            Expanded(
              child: Opcion(ic, n, elegida: tipo == k, alTocar: (_) {
                HapticFeedback.selectionClick();
                setState(() => tipo = k);
              }),
            ),
        ]),
        const SizedBox(height: 10),
        if (_escribe) ...[
          TextField(
            key: const Key('simbolo'),
            controller: simbolo,
            onChanged: (_) => setState(() {}),
            maxLength: 20,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(labelText: 'Clave', hintText: tipo == 'cripto' ? 'BTC' : 'WALMEX', counterText: ''),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('nombre inversion'),
            controller: nombre,
            maxLength: 60,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nombre (opcional)', counterText: ''),
          ),
          const SizedBox(height: 4),
          Text('Su precio lo escribes tú cuando quieras actualizarlo.', style: t.textTheme.bodySmall),
          if (tipo == 'cripto')
            Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => aMano = false), child: const Text('Mejor buscarla'))),
        ] else ...[
          Wrap(spacing: 8, children: [
            for (final (id, s, n) in _comunes) _ficha(Inversion.nueva(tipo: 'cripto', simbolo: s, nombre: n, fuenteId: id)),
            // Lo elegido de la búsqueda se queda a la vista.
            if (elegida case final x? when !_comunes.any((c) => c.$1 == x.fuenteId)) _ficha(x),
          ]),
          const SizedBox(height: 8),
          TextField(
            key: const Key('buscar cripto'),
            controller: buscado,
            onSubmitted: (_) => buscar(),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: 'Buscar otra',
              helperText: 'Pregunta a CoinGecko. Solo ve qué buscas, nunca cuánto tienes.',
              helperMaxLines: 3,
              errorText: falla,
              errorMaxLines: 3,
              suffixIcon: buscando
                  ? const Padding(padding: EdgeInsets.all(14), child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5)))
                  : IconButton(onPressed: buscar, icon: const Icon(Iconos.buscar), tooltip: 'Buscar'),
            ),
          ),
          if (hallazgos case final l?) ...[
            if (l.isEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('No encontré ninguna con ese nombre.', style: t.textTheme.bodyMedium)),
            for (final h in l.take(6))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(h.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(h.simbolo),
                trailing: const Icon(Iconos.agregar, size: 20),
                onTap: () => setState(() {
                  elegida = h;
                  hallazgos = null;
                  buscado.clear();
                }),
              ),
          ],
          Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => aMano = true), child: const Text('Escribirla a mano'))),
        ],
      ];

  Widget _ficha(Inversion x) => ChoiceChip(
        label: Text(x.nombre),
        showCheckmark: false,
        selected: elegida?.fuenteId == x.fuenteId,
        onSelected: (_) => setState(() => elegida = x),
      );
}
