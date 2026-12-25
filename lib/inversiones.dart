import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'bolsa.dart';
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

/// Salen sin buscar en internet.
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

/// En pesos, o en puntos si es un índice. No se oculta con los montos: es público.
String _precioDe(Inversion i, double v) => i.indice ? '${precioBonito(v).substring(1)} puntos' : precioBonito(v);

/// "Subió 0.9% desde ayer". Vacío si solo se conoce un precio.
String cambioDe(Inversion i) {
  if (i.antes <= 0 || i.precio <= 0) return '';
  final p = ((i.precio / i.antes - 1).abs() * 100).toStringAsFixed(1);
  final dia = diaBonito(i.fechaAntes).split(' ').first.toLowerCase(), desde = dia == 'ayer' ? 'ayer' : 'el $dia';
  return p == '0.0' ? 'Sin cambio desde $desde' : '${i.precio > i.antes ? 'Subió' : 'Bajó'} $p% desde $desde';
}

const _plazosPrecio = {7: '7 días', 30: '1 mes', 180: '6 meses', 365: '1 año'};

/// La gráfica del valor de unas inversiones o del precio de una, sobre el mismo verde que la del saldo.
class _Grafica extends StatefulWidget {
  final List<Inversion> l;

  /// Si se da, dibuja su precio y no el valor.
  final Inversion? precio;
  const _Grafica(this.l) : precio = null;
  const _Grafica.precio(Inversion this.precio, {super.key}) : l = const [];

  @override
  State<_Grafica> createState() => _GraficaState();
}

class _GraficaState extends State<_Grafica> {
  int plazo = 30;

  Widget _linea() {
    final i = widget.precio;
    if (i == null) return LineaSaldo(puntos: _puntos(widget.l, plazo), alto: 120, de: 'del valor aproximado');
    // La línea trabaja con enteros: se guardan más decimales si cuesta centésimas de centavo.
    final escala = i.precio < 1 ? 1e10 : 1e4;
    final hoy = DateTime.now(), n = i.precios.length, primero = i.precios.indexWhere((p) => p > 0);
    final desde = (n - plazo - 1) > primero ? n - plazo - 1 : primero;
    return LineaSaldo(
      puntos: [for (var k = desde; k < n; k++) (DateTime(hoy.year, hoy.month, hoy.day - (n - 1 - k)), (i.precios[k] * escala).round())],
      alto: 150,
      de: 'del precio',
      escribe: (v) => _precioDe(i, v / escala),
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 16, margen, 0),
        child: DecoratedBox(
          decoration: BoxDecoration(color: Tonos.de(context).panel, borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
            child: Column(children: [
              _linea(),
              const SizedBox(height: 4),
              widget.precio == null
                  ? Plazos(plazo: plazo, alElegir: (p) => setState(() => plazo = p))
                  : Plazos(plazo: plazo, opciones: _plazosPrecio, alElegir: (p) => setState(() => plazo = p)),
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
    await abrirEnCirculo<void>(desde, desde, Buscador(app), icono: Iconos.buscar);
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
          detalle: 'Busca una acción, un índice o una cripto y sigue su precio, aunque no hayas comprado. '
              'MiVaro no compra, no vende ni recomienda.',
          acciones: [
            Builder(
              builder: (c) => FilledButton.icon(
                onPressed: () => agregar(app, e, c),
                icon: const Icon(Iconos.buscar),
                label: const Text('Buscar'),
              ),
            ),
          ],
        ),
      );
    }
    final tengo = [for (final i in e.inversiones) if (i.cantidad > 0) i]..sort((a, b) => b.valor.compareTo(a.valor));
    final sigo = [for (final i in e.inversiones) if (i.seguida) i], otras = [for (final i in e.inversiones) if (i.cantidad == 0 && !i.seguida) i];
    final valor = tengo.fold(0, (a, i) => a + i.valor), costo = tengo.fold(0, (a, i) => a + i.costo);
    final fechas = [for (final i in tengo) i.fechaPrecio]..sort();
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
        if (tengo.isNotEmpty) const Seccion('Lo que tienes'),
        ListaViva(children: [for (final i in tengo) _Fila(app, i, key: ValueKey(i.id))]),
        if (sigo.isNotEmpty) const Seccion('Siguiendo'),
        ListaViva(children: [for (final i in sigo) _Fila(app, i, key: ValueKey(i.id))]),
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
        _Credito(e.inversiones),
      ]),
    );
  }
}

/// De dónde vienen los precios. CoinGecko pide que se diga.
class _Credito extends StatelessWidget {
  final List<Inversion> l;
  const _Credito(this.l);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Wrap(children: [
          if (l.any((i) => i.fuenteId.isNotEmpty && i.tipo == 'cripto'))
            TextButton(onPressed: () => Nativo.texto('abrir', 'https://www.coingecko.com/'), child: const Text('Precios de cripto por CoinGecko')),
          if (l.any((i) => i.fuenteId.isNotEmpty && i.tipo != 'cripto'))
            TextButton(onPressed: () => Nativo.texto('abrir', 'https://databursatil.com/'), child: const Text('Precios de la bolsa por DataBursatil')),
        ]),
      );
}

Future<void> _dejar(PrincipalState app, Inversion i) =>
    app.hacer(() => Nativo.texto('borrarInversion', i.id), Hecho('Dejaste de seguir ${i.nombre}', () => Nativo.seguir(i), Tono.borrado));

class _Fila extends StatelessWidget {
  final PrincipalState app;
  final Inversion i;
  const _Fila(this.app, this.i, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    late BuildContext circulo;
    final fila = ListTile(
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
              : i.seguida
                  ? [i.simbolo, ?switch (cambioDe(i)) { '' => null, final c => c }].join('\n')
                  : _realizado(i.realizado),
          style: t.textTheme.bodySmall,
        ),
        trailing: i.cantidad > 0
            ? Text(dinero(i.valor), style: t.textTheme.titleMedium!.monto)
            : i.seguida && i.precio > 0
                ? Text(i.indice ? precioBonito(i.precio).substring(1) : precioBonito(i.precio), style: t.textTheme.titleMedium!.monto)
                : const Icon(Iconos.derecha, size: 20),
        onTap: () => abrirEnCirculo<void>(context, circulo, PantallaInversion(app, i), icono: _icono(i.tipo)),
      );
    return MergeSemantics(
      child: i.seguida ? Deslizable(derecha: Gesto(Iconos.ocultar, 'Dejar de seguir', Tonos.de(context).gastoTexto, hacer: (_) => _dejar(app, i)), child: fila) : fila,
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

/// Una acción, un índice o una cripto: su precio, cómo ha cambiado y, si compraste, cómo te va.
/// Sirve igual para algo que se acaba de buscar y todavía no se sigue.
class PantallaInversion extends StatefulWidget {
  final PrincipalState app;
  final Inversion que;
  const PantallaInversion(this.app, this.que, {super.key});

  @override
  State<PantallaInversion> createState() => _PantallaInversionState();
}

class _PantallaInversionState extends State<PantallaInversion> {
  PrincipalState get app => widget.app;

  /// Lo último que se supo de ella, por si se deja de seguir con la pantalla abierta.
  late Inversion que = widget.que;
  Inversion? mirada;
  String? falla;
  bool mirando = false, valor = true;

  Inversion? _enLista(Estado e) => e.inversiones.where((x) => que.id.isNotEmpty && x.id == que.id || x.esLaMisma(que)).firstOrNull;

  @override
  void initState() {
    super.initState();
    if (_enLista(app.estado.value!) == null) mirar();
  }

  Future<void> mirar() async {
    setState(() {
      mirando = true;
      falla = null;
    });
    try {
      final m = await Nativo.mirar(que.suelta);
      if (mounted) setState(() => mirada = m);
    } on PlatformException catch (x) {
      if (mounted) setState(() => falla = x.message ?? 'No se pudo ver su precio');
    } finally {
      if (mounted) setState(() => mirando = false);
    }
  }

  Future<void> _seguir(Inversion i) async {
    HapticFeedback.selectionClick();
    await app.hacer(() => Nativo.seguir(i), Hecho('Ahora sigues ${i.nombre}'));
    if (app.estado.value?.preciosSolos ?? false) await app.precios(forzar: true, callado: true);
  }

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
          final guardada = _enLista(e);
          if (guardada != null) que = guardada;
          final i = guardada ?? que.suelta;
          // Al empezar a seguirla sus precios tardan un momento en guardarse: mientras, sirven los que ya se vieron.
          int sabe(Inversion? x) => x == null ? -1 : x.precios.where((p) => p > 0).length;
          final p = sabe(mirada) > sabe(que) ? mirada! : que;
          final tengo = i.cantidad > 0, cambio = cambioDe(p);
          final conGrafica = p.precios.length > 1 && p.precios[p.precios.length - 2] > 0;
          return Scaffold(
            appBar: AppBar(
              title: Text(i.nombre),
              actions: [
                if (guardada != null && (!i.seguida || i.fuenteId.isEmpty))
                  IconButton(onPressed: () => _borrar(context, i), icon: const Icon(Iconos.borrar), tooltip: 'Eliminar inversión'),
                const SizedBox(width: 6),
              ],
            ),
            body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 4, margen, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (tengo) ...[
                    Text('Tienes ${_cuantas(i.cantidad, i.simbolo)}, aprox.', style: t.textTheme.bodyLarge),
                    FittedBox(child: Cifra(i.valor, style: t.textTheme.displayMedium)),
                    Text(resultado(i.valor, i.costo), style: t.textTheme.titleMedium),
                    Text('Te costó ${dinero(i.costo)}.', style: suave),
                  ] else if (p.precio > 0) ...[
                    Text('${i.simbolo}, precio ${_delDia(p.fechaPrecio)}', style: t.textTheme.bodyLarge),
                    FittedBox(child: Text(_precioDe(p, p.precio), style: t.textTheme.displayMedium!.monto)),
                    if (cambio.isNotEmpty) Text(cambio, style: t.textTheme.titleMedium),
                  ] else if (mirando)
                    const Esqueleto(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Hueco(ancho: 160), SizedBox(height: 12), Hueco(ancho: 230, alto: 44, radio: 12), SizedBox(height: 12), Hueco(ancho: 190),
                        SizedBox(height: 24), Hueco(alto: 190, radio: 20),
                      ]),
                    )
                  else ...[
                    Text(i.simbolo, style: t.textTheme.bodyLarge),
                    Text(falla ?? 'Todavía no hay precio', style: t.textTheme.titleMedium),
                    if (falla != null) TextButton(onPressed: mirar, child: const Text('Intentar otra vez')),
                  ],
                  if (i.realizado != 0) Text('${_realizado(i.realizado)}.', style: suave),
                  if (tengo && p.fechaPrecio.isNotEmpty)
                    Text(
                      p.origen == 'operacion'
                          ? 'Usa lo que pagaste ${_delDia(p.fechaPrecio).replaceFirst('de ', '').replaceFirst('del ', 'el ')}: ${precioBonito(p.precio)} por ${i.simbolo}.'
                          : '1 ${i.simbolo} vale ${precioBonito(p.precio)}, precio ${_delDia(p.fechaPrecio)}.${cambio.isEmpty ? '' : ' $cambio.'}',
                      style: suave,
                    ),
                ]),
              ),
              if (tengo && conGrafica)
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 16, margen, 0),
                  child: Segmentos(
                    opciones: const [('Lo que tienes', null), ('Su precio', null)],
                    elegido: valor ? 0 : 1,
                    color: t.colorScheme.primary,
                    sobre: t.colorScheme.onPrimary,
                    alElegir: (x) => setState(() => valor = x == 0),
                  ),
                ),
              if (tengo && (valor || !conGrafica)) _Grafica([i]) else if (conGrafica) _Grafica.precio(p, key: const ValueKey('precio')),
              if (i.indice)
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0),
                  child: Text(
                    'Un índice mide cómo va un grupo de acciones, en puntos; no se compra.'
                    '${conGrafica ? '' : ' Su gráfica se arma con los días que lo sigas.'}',
                    style: suave,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 18, margen, 0),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final (ic, n, si, f) in [
                    if (guardada == null) (Iconos.ver, 'Seguir', false, (BuildContext _) => _seguir(i)),
                    if (guardada != null && i.seguida && i.fuenteId.isNotEmpty) (Iconos.ver, 'Siguiendo', true, (BuildContext _) => _dejar(app, i)),
                    if (!i.indice) (Iconos.entro, 'Anotar compra', false, (BuildContext c) => _anotar(c, e, i, compra: true)),
                    if (tengo) (Iconos.salio, 'Anotar venta', false, (BuildContext c) => _anotar(c, e, i, compra: false)),
                    if (guardada != null && i.fuenteId.isEmpty) (Iconos.etiqueta, 'Poner precio', false, (BuildContext _) => _precio(context, i)),
                  ])
                    SizedBox(width: 104, child: Opcion(ic, n, elegida: si, alTocar: f)),
                ]),
              ),
              if (i.operaciones.isNotEmpty) const Seccion('Compras y ventas'),
              ListaViva(children: [for (final o in i.operaciones) FilaOperacion(app, e, i, o, key: ValueKey(o.id))]),
              const SizedBox(height: 10),
              _Credito([i]),
            ]),
          );
        },
      );
}

/// Busca mientras se escribe. Las acciones salen de la lista que ya está en el teléfono; solo las cripto preguntan a internet.
class Buscador extends StatefulWidget {
  final PrincipalState app;
  const Buscador(this.app, {super.key});

  @override
  State<Buscador> createState() => _BuscadorState();
}

class _BuscadorState extends State<Buscador> {
  final texto = TextEditingController();
  List<Inversion> bolsa = const [], cripto = _iguales('');
  Timer? espera;
  bool buscando = false;
  String? falla;

  static List<Inversion> _iguales(String t) => [
        for (final (id, s, n) in _comunes)
          if (n.toLowerCase().startsWith(t) || s.toLowerCase().startsWith(t)) Inversion.nueva(tipo: 'cripto', simbolo: s, nombre: n, fuenteId: id, lugar: 'Cripto'),
      ];

  @override
  void initState() {
    super.initState();
    buscar();
  }

  @override
  void dispose() {
    espera?.cancel();
    texto.dispose();
    super.dispose();
  }

  Future<void> buscar() async {
    espera?.cancel();
    final t = texto.text.trim().toLowerCase();
    final sola = t.length >= 2;
    setState(() {
      cripto = _iguales(t);
      buscando = sola;
      falla = null;
    });
    // Se espera a que deje de escribir: la consulta gratuita tiene un tope por minuto.
    if (sola) espera = Timer(const Duration(milliseconds: 600), () => _cripto(t));
    try {
      final l = widget.app.estado.value!.conBolsa ? await Nativo.buscarBolsa(t) : const <Inversion>[];
      if (_vigente(t)) setState(() => bolsa = l);
    } on PlatformException catch (x) {
      if (_vigente(t)) setState(() => falla = x.message);
    }
  }

  /// Una respuesta vieja no tapa lo que se está escribiendo.
  bool _vigente(String t) => mounted && texto.text.trim().toLowerCase() == t;

  Future<void> _cripto(String t) async {
    try {
      final l = await Nativo.buscarCripto(t);
      if (_vigente(t)) setState(() => cripto = [...cripto, for (final h in l) if (!cripto.any(h.esLaMisma)) h].take(8).toList());
    } on PlatformException catch (x) {
      if (_vigente(t)) setState(() => falla = x.message ?? 'No se pudo buscar');
    } finally {
      if (_vigente(t)) setState(() => buscando = false);
    }
  }

  Widget _fila(Estado e, Inversion h) {
    final t = Theme.of(context), ya = e.inversiones.where(h.esLaMisma).firstOrNull;
    late BuildContext circulo;
    return MergeSemantics(
      key: ValueKey('${h.tipo} ${h.fuenteId}'),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: margen),
        minTileHeight: 64,
        leading: Builder(builder: (c) {
          circulo = c;
          return IconoCirculo(_icono(h.tipo));
        }),
        title: Text(h.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyLarge!.grosor(600)),
        subtitle: Text('${h.simbolo}, ${h.lugar.toLowerCase()}', style: t.textTheme.bodySmall),
        trailing: ya == null ? const Icon(Iconos.derecha, size: 20) : Text(ya.cantidad > 0 ? 'La tienes' : 'Siguiendo', style: t.textTheme.labelMedium),
        onTap: () {
          FocusScope.of(context).unfocus();
          abrirEnCirculo<void>(context, circulo, PantallaInversion(widget.app, ya ?? h), icono: _icono(h.tipo));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: widget.app.estado,
        builder: (context, estado, _) {
          final e = estado!, t = Theme.of(context), b = texto.text.trim().toLowerCase();
          final suave = t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant);
          final partes = [
            if (bolsa.isNotEmpty) ('Acciones, fondos e índices', bolsa),
            if (cripto.isNotEmpty) ('Cripto', cripto),
          ];
          // Quien escribe "btc" busca la moneda, no un fondo que se le parece.
          final exacta = b.isNotEmpty && cripto.any((h) => h.simbolo.toLowerCase() == b || h.nombre.toLowerCase() == b);
          return Scaffold(
            appBar: AppBar(title: const Text('Buscar')),
            body: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 4, margen, 8),
                child: TextField(
                  key: const Key('buscar inversion'),
                  controller: texto,
                  autofocus: true,
                  autocorrect: false,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => buscar(),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Iconos.buscar),
                    hintText: e.conBolsa ? 'Walmart, AAPL, Bitcoin' : 'Bitcoin, ETH, Solana',
                    suffixIcon: texto.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              texto.clear();
                              buscar();
                            },
                            icon: const Icon(Iconos.cerrar),
                            tooltip: 'Borrar texto',
                          ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    if (!e.conBolsa)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(margen, 4, margen, 4),
                        child: Card(
                          child: ListTile(
                            leading: const IconoCirculo(Iconos.accion),
                            title: const Text('Agrega acciones e índices'),
                            subtitle: const Text('Conecta DataBursatil. Es gratis y se hace una sola vez.'),
                            trailing: const Icon(Iconos.derecha, size: 20),
                            onTap: () async {
                              FocusScope.of(context).unfocus();
                              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaBolsa(widget.app)));
                              if (mounted) await buscar();
                            },
                          ),
                        ),
                      ),
                    for (final (titulo, l) in exacta ? partes.reversed : partes) ...[
                      Seccion(titulo),
                      for (final h in l) _fila(e, h),
                    ],
                    if (buscando) const Esqueleto(child: HuecoFilas(2, conMonto: false)),
                    if (falla != null)
                      Padding(padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0), child: Text(falla!, style: suave))
                    else if (!buscando && partes.isEmpty)
                      Padding(padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0), child: Text('No encontré nada con ese nombre.', style: suave)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () async {
                            final h = await Navigator.of(context).push(MaterialPageRoute<Hecho>(builder: (_) => FormaOperacion(estado: e)));
                            if (h != null) await widget.app.trasOperacion(h);
                          },
                          child: const Text('No está: escribirla a mano'),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: margen),
                      child: Text(
                        'Las cripto se buscan en CoinGecko, que recibe lo que escribes. Las acciones se buscan en tu teléfono.',
                        style: t.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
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

/// Anotar o corregir una compra o una venta. Sin [inversion], se escribe a mano qué es.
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
  final simbolo = TextEditingController(), nombre = TextEditingController();
  String tipo = 'accion';

  bool guardando = false;

  @override
  void dispose() {
    for (final c in [cantidad, monto, simbolo, nombre]) {
      c.dispose();
    }
    super.dispose();
  }

  Inversion? get que =>
      widget.inversion ??
      (simbolo.text.trim().isEmpty ? null : Inversion.nueva(tipo: tipo, simbolo: simbolo.text.trim().toUpperCase(), nombre: nombre.text.trim()));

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
      appBar: AppBar(title: Text(widget.inversion == null ? 'Escribir a mano' : antes != null ? 'Editar en ${widget.inversion!.nombre}' : widget.inversion!.nombre)),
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
                    ? 'Escribe su clave'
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
      ];
}
