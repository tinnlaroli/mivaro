import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'datos.dart';
import 'deslizar.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'tema.dart';

/// Lo que cambia entre egresos, ingresos y grupos.
const tiposRubro = {
  'egreso': (plural: 'Egresos', nueva: 'Nueva categoría', editar: 'Editar categoría', agregar: 'Agregar categoría de egreso'),
  'ingreso': (plural: 'Ingresos', nueva: 'Nueva categoría', editar: 'Editar categoría', agregar: 'Agregar categoría de ingreso'),
  'grupo': (plural: 'Grupos', nueva: 'Nuevo grupo', editar: 'Editar grupo', agregar: 'Agregar grupo'),
};

String cuantos(int n, String uno, [String? varios]) => n == 1 ? '1 $uno' : '$n ${varios ?? '${uno}s'}';

/// Cómo quedó después de editar: su nombre, o null si se eliminó.
typedef Cambio = ({String? nombre, Hecho hecho});

Color colorRubro(BuildContext context, String tipo) => switch (tipo) {
      'ingreso' => Theme.of(context).colorScheme.primary,
      'egreso' => Tonos.de(context).gastoTexto,
      _ => Tonos.de(context).ahorroTexto,
    };

/// Todas las categorías y los grupos, para crear, editar y eliminar.
class PantallaCatalogos extends StatefulWidget {
  final PrincipalState app;
  const PantallaCatalogos(this.app, {super.key});

  @override
  State<PantallaCatalogos> createState() => _PantallaCatalogosState();
}

class _PantallaCatalogosState extends State<PantallaCatalogos> {
  String tipo = 'egreso';
  int lado = 1;

  PrincipalState get app => widget.app;

  Future<void> abrir(BuildContext desde, Estado e, [Rubro? r]) async {
    final c = await abrirEnCirculo<Cambio>(
      context, desde, FormaRubro(estado: e, tipo: tipo, rubro: r),
      color: colorRubro(context, tipo),
      icono: r == null ? Iconos.agregar : Iconos.de(r.icono),
    );
    if (c == null) return;
    await app.cargar();
    app.decir(c.hecho);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: app.estado,
        builder: (context, estado, _) {
          final e = estado!, t = Theme.of(context), textos = tiposRubro[tipo]!;
          final suyos = [for (final r in e.rubros) if (r.tipo == tipo) r];
          return Scaffold(
            appBar: AppBar(title: const Text('Categorías y grupos')),
            body: SafeArea(
              top: false,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 4, margen, 0),
                  child: Segmentos(
                    elegido: tiposRubro.keys.toList().indexOf(tipo),
                    color: colorRubro(context, tipo),
                    sobre: sobreDe(colorRubro(context, tipo)),
                    opciones: [for (final x in tiposRubro.values) (x.plural, null)],
                    alElegir: (i) => setState(() {
                      final claves = tiposRubro.keys.toList();
                      lado = i > claves.indexOf(tipo) ? 1 : -1;
                      tipo = claves[i];
                    }),
                  ),
                ),
                Expanded(
                  child: Desliza(
                    de: tipo,
                    lado: lado,
                    child: ListaViva(
                      margenes: const EdgeInsets.only(top: 8, bottom: 16),
                      arriba: Padding(
                        padding: const EdgeInsets.fromLTRB(margen, 8, margen, 8),
                        child: Text(
                          [
                            if (tipo == 'grupo') 'Un grupo junta gastos de varias categorías, por ejemplo un viaje o la casa.',
                            if (suyos.length > 1) 'Arrastra los puntos para acomodarl${tipo == 'grupo' ? 'os' : 'as'}.',
                          ].join(' '),
                          style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
                        ),
                      ),
                      alOrdenar: (l) {
                        final de = tipo;
                        app.hacer(() => Nativo.ordenarRubros(de, [for (final k in l) (k! as ValueKey<String>).value]));
                      },
                      children: [for (final r in suyos) _Fila(this, e, r, mueve: suyos.length > 1, key: ValueKey(r.id))],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
                  child: Builder(
                    builder: (boton) => FilledButton.icon(
                      key: const Key('agregar rubro'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                      onPressed: () => abrir(boton, e),
                      icon: const Icon(Iconos.agregar),
                      label: Text(textos.agregar, textAlign: TextAlign.center),
                    ),
                  ),
                ),
              ]),
            ),
          );
        },
      );
}

class _Fila extends StatelessWidget {
  final _PantallaCatalogosState lista;
  final Estado e;
  final Rubro r;

  /// Hay con qué cambiarla de lugar.
  final bool mueve;
  const _Fila(this.lista, this.e, this.r, {super.key, required this.mueve});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), n = e.usos(r);
    late BuildContext circulo;
    var destino = '';
    return MergeSemantics(
      child: Deslizable(
        derecha: Gesto(
          Iconos.borrar, 'Eliminar', Tonos.de(context).gastoTexto,
          confirma: () async {
            final d = await _preguntarBorrar(context, e, r);
            destino = d ?? '';
            return d != null;
          },
          hacer: (_) => lista.app.hacer(() => Nativo.borrarRubro(r, destino), _borrado(e, r, destino)),
        ),
        izquierda: Gesto(Iconos.editar, 'Editar', Tonos.de(context).ahorro, hacer: (_) async => lista.abrir(circulo, e, r)),
        child: ListTile(
          contentPadding: EdgeInsets.only(left: margen, right: mueve ? 4 : margen),
          minTileHeight: 64,
          leading: Builder(builder: (c) {
            circulo = c;
            return IconoCirculo(Iconos.de(r.icono), color: colorRubro(context, r.tipo));
          }),
          title: Text(r.nombre, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyLarge!.grosor(600)),
          subtitle: Text([
            if (r.revisar) 'Llegó de tu hoja',
            n == 0 ? 'Sin movimientos' : cuantos(n, 'movimiento'),
            if (r.grupo.isNotEmpty) r.grupo,
          ].join(', ')),
          trailing: mueve ? const Agarradera() : const Icon(Iconos.derecha, size: 20),
          onTap: () => lista.abrir(circulo, e, r),
        ),
      ),
    );
  }
}

Hecho _borrado(Estado e, Rubro r, String destino) {
  final a = e.rubros.where((x) => x.id == destino).firstOrNull;
  return Hecho(a == null ? 'Se eliminó ${r.nombre}' : 'Se eliminó ${r.nombre}. Todo pasó a ${a.nombre}', null, Tono.borrado);
}

/// Pregunta antes de eliminar y, si tiene movimientos, a dónde pasan. Devuelve el id del destino, vacío si no hace falta,
/// o null si se arrepintió.
Future<String?> _preguntarBorrar(BuildContext context, Estado e, Rubro r) async {
  final otros = [for (final x in e.rubros) if (x.tipo == r.tipo && x.id != r.id) x];
  if (otros.isEmpty && r.tipo != 'grupo') {
    avisar(context, Hecho('Necesitas al menos una categoría de ${r.tipo}', null, Tono.nota));
    return null;
  }
  final n = e.usos(r);
  if (n > 0) {
    return showModalBottomSheet<String>(context: context, isScrollControlled: true, builder: (_) => _Destino(r, n, otros));
  }
  final si = await confirmar(
    context,
    titulo: '¿Eliminar ${r.nombre}?',
    detalle: r.tipo == 'grupo' ? 'No tiene movimientos. Las categorías que lo usan quedan sin grupo.' : 'No tiene movimientos.'
        '${e.limites.containsKey(r.nombre) && r.tipo == 'egreso' ? ' También se quita su límite.' : ''}',
    accion: 'Eliminar',
  );
  return si ? '' : null;
}

/// A dónde pasan los movimientos de lo que se va a eliminar.
class _Destino extends StatefulWidget {
  final Rubro r;
  final int n;
  final List<Rubro> otros;
  const _Destino(this.r, this.n, this.otros);

  @override
  State<_Destino> createState() => _DestinoState();
}

class _DestinoState extends State<_Destino> {
  String? a;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), r = widget.r, color = Tonos.de(context).gastoTexto;
    final movs = cuantos(widget.n, 'movimiento');
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .7,
      maxChildSize: .92,
      builder: (_, s) => SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(controller: s, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 0, margen, 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('¿Eliminar ${r.nombre}?', style: t.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.n == 1 ? 'Tiene $movs. Elige a dónde pasa' : 'Tiene $movs. Elige a dónde pasan'} para no perder nada.',
                    style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
                  ),
                ]),
              ),
              for (final (id, nombre, icono) in [
                if (r.tipo == 'grupo') ('', 'Sin grupo', Iconos.cerrar),
                for (final x in widget.otros) (x.id, x.nombre, Iconos.de(x.icono)),
              ])
                ListTile(
                  selected: a == id,
                  contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                  leading: IconoCirculo(icono, color: colorRubro(context, r.tipo)),
                  title: Text(nombre),
                  trailing: a == id ? const Icon(Iconos.listo) : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => a = id);
                  },
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: color, foregroundColor: sobreDe(color)),
              onPressed: a == null ? null : () => Navigator.pop(context, a),
              child: Text(a == null ? 'Elige a dónde' : a!.isEmpty ? 'Dejar sin grupo y eliminar' : 'Pasar $movs y eliminar', textAlign: TextAlign.center),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Elige un grupo, o ninguno (vacío). Null si se cierra sin elegir.
Future<String?> elegirGrupo(BuildContext context, Estado e, String actual) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        maxChildSize: .9,
        builder: (_, s) => ListView(controller: s, children: [
          for (final n in {'', ...e.grupos, if (actual.isNotEmpty) actual})
            ListTile(
              leading: Icon(n.isEmpty ? Iconos.cerrar : Iconos.de(e.iconosGrupo[n])),
              title: Text(n.isEmpty ? 'Sin grupo' : n),
              trailing: n == actual ? const Icon(Iconos.listo) : null,
              onTap: () => Navigator.pop(c, n),
            ),
        ]),
      ),
    );

/// Crear o editar una categoría o un grupo. Devuelve un [Cambio].
class FormaRubro extends StatefulWidget {
  final Estado estado;
  final String tipo;
  final Rubro? rubro;
  const FormaRubro({super.key, required this.estado, required this.tipo, this.rubro});

  @override
  State<FormaRubro> createState() => _FormaRubroState();
}

class _FormaRubroState extends State<FormaRubro> {
  late final antes = widget.rubro;
  late final nombre = TextEditingController(text: antes?.nombre);
  late String icono = antes?.icono ?? '', grupo = antes?.grupo ?? '';
  bool guardando = false;

  Estado get e => widget.estado;

  @override
  void dispose() {
    nombre.dispose();
    super.dispose();
  }

  bool get repetido => e.rubros.any((r) =>
      r.tipo == widget.tipo && r.id != antes?.id && r.nombre.toLowerCase() == nombre.text.trim().toLowerCase());

  Future<void> hacer(Future<void> Function() f, Cambio c) async {
    setState(() => guardando = true);
    try {
      await f();
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, c);
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => guardando = false);
      avisar(context, Hecho(x.message ?? 'No se pudo guardar', null, Tono.falla));
    }
  }

  Future<void> guardar() {
    final r = Rubro(id: antes?.id ?? '', nombre: nombre.text.trim(), tipo: widget.tipo, icono: icono, grupo: grupo);
    return hacer(() => Nativo.guardarRubro(r), (nombre: r.nombre, hecho: Hecho('${r.nombre}: ${widget.tipo == 'grupo' ? 'guardado' : 'guardada'}')));
  }

  Future<void> borrar() async {
    final d = await _preguntarBorrar(context, e, antes!);
    if (d != null && mounted) await hacer(() => Nativo.borrarRubro(antes!, d), (nombre: null, hecho: _borrado(e, antes!, d)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), textos = tiposRubro[widget.tipo]!, color = colorRubro(context, widget.tipo);
    final vacio = nombre.text.trim().isEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text(antes == null ? textos.nueva : textos.editar),
        actions: [
          if (antes != null) IconButton(onPressed: guardando ? null : borrar, icon: const Icon(Iconos.borrar), tooltip: 'Eliminar'),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          // Siempre a la vista: se ve cómo queda aunque se baje entre los iconos.
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 6, margen, 12),
            child: Row(children: [
              ExcludeSemantics(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: AnimatedSwitcher(
                    duration: dura(context, media),
                    switchInCurve: Curves.easeOutBack,
                    transitionBuilder: (hijo, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: hijo)),
                    child: Icon(Iconos.de(icono), key: ValueKey(icono), size: 30, color: sobreDe(color)),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  key: const Key('nombre rubro'),
                  controller: nombre,
                  onChanged: (_) => setState(() {}),
                  maxLength: 40,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Nombre',
                    counterText: '',
                    errorText: !vacio && repetido ? 'Ya tienes ${widget.tipo == 'grupo' ? 'uno' : 'una'} con ese nombre' : null,
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(margen, 0, margen, 16), children: [
              if (widget.tipo == 'egreso')
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Icon(grupo.isEmpty ? Iconos.grupo : Iconos.de(e.iconosGrupo[grupo]), color: t.colorScheme.primary),
                  title: const Text('Grupo que se propone'),
                  subtitle: Text(grupo.isEmpty ? 'Sin grupo' : grupo),
                  trailing: const Icon(Iconos.derecha, size: 18),
                  onTap: () async {
                    final g = await elegirGrupo(context, e, grupo);
                    if (g != null && mounted) setState(() => grupo = g);
                  },
                ),
              EligeIcono(elegido: icono, color: color, alElegir: (k) => setState(() => icono = k)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
            child: FilledButton(
              key: const Key('guardar rubro'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: vacio || repetido || guardando ? null : guardar,
              child: Text(vacio ? 'Escribe un nombre' : 'Guardar ${nombre.text.trim()}', maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Todos los iconos, por tema.
class EligeIcono extends StatelessWidget {
  final String elegido;
  final Color color;
  final ValueChanged<String> alElegir;
  const EligeIcono({super.key, required this.elegido, required this.color, required this.alElegir});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final MapEntry(key: tema, value: suyos) in Iconos.temas.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
          child: Semantics(header: true, child: Text(tema, style: t.textTheme.titleMedium)),
        ),
        LayoutBuilder(builder: (context, c) {
          final n = (c.maxWidth / 58).floor();
          return Wrap(children: [
            for (final MapEntry(key: k, value: etiqueta) in suyos.entries)
              SizedBox(
                width: c.maxWidth / n,
                height: 56,
                child: Center(
                  child: Semantics(
                    button: true,
                    selected: k == elegido,
                    label: etiqueta,
                    child: InkResponse(
                      radius: 28,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        alElegir(k);
                      },
                      child: AnimatedContainer(
                        duration: dura(context, corta),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(color: k == elegido ? color : color.withValues(alpha: .1), shape: BoxShape.circle),
                        child: Icon(Iconos.de(k), size: 24, color: k == elegido ? sobreDe(color) : color),
                      ),
                    ),
                  ),
                ),
              ),
          ]);
        }),
      ],
    ]);
  }
}
