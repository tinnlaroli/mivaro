import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos.dart';
import 'iconos.dart';
import 'piezas.dart';
import 'tema.dart';

/// Formulario único: gasto nuevo, edición, o revisar un movimiento detectado.
/// Lo mínimo para guardar es el monto y tocar una categoría.
class Anotar extends StatefulWidget {
  final Estado estado;
  final Mov? mov;
  final Detectado? aviso;
  const Anotar({super.key, required this.estado, this.mov, this.aviso});

  @override
  State<Anotar> createState() => _AnotarState();
}

class _AnotarState extends State<Anotar> {
  final concepto = TextEditingController(), notas = TextEditingController();
  final enConcepto = FocusNode(), enNotas = FocusNode();

  /// Lo tecleado, sin comas: "1234.5".
  String monto = '';
  bool ingreso = false, guardando = false, mas = false, _grupoElegido = false;
  String? categoria;
  String grupo = '';
  DateTime fecha = DateTime.now();

  Estado get e => widget.estado;
  bool get escribiendo => enConcepto.hasFocus || enNotas.hasFocus;

  @override
  void initState() {
    super.initState();
    for (final f in [enConcepto, enNotas]) {
      f.addListener(() => setState(() {}));
    }
    final m = widget.mov, d = widget.aviso;
    String escrito(int c) => c % 100 == 0 ? '${c ~/ 100}' : (c / 100).toStringAsFixed(2);
    if (m != null) {
      monto = escrito(m.centavos);
      concepto.text = m.concepto;
      notas.text = m.notas;
      ingreso = m.ingreso;
      categoria = m.categoria;
      grupo = m.grupo;
      _grupoElegido = true;
      mas = m.notas.isNotEmpty || m.grupo.isNotEmpty;
      fecha = DateTime.parse(m.fecha);
    } else if (d != null) {
      if (!d.dolares && d.centavos > 0) monto = escrito(d.centavos);
      if (d.centavos > 0) concepto.text = d.titulo;
      notas.text = 'Detectado de ${d.app}${d.dolares ? ': ${pesos(d.centavos)} USD' : ''}';
      ingreso = d.ingreso;
      categoria = d.categoria.isEmpty ? null : d.categoria;
      grupo = d.grupo;
      fecha = d.momento;
    }
  }

  @override
  void dispose() {
    concepto.dispose();
    notas.dispose();
    enConcepto.dispose();
    enNotas.dispose();
    super.dispose();
  }

  void teclear(String c) {
    HapticFeedback.selectionClick();
    final n = c == '<' ? (monto.isEmpty ? '' : monto.substring(0, monto.length - 1)) : '$monto$c'.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (RegExp(r'^\d{0,8}(\.\d{0,2})?$').hasMatch(n)) setState(() => monto = n);
  }

  void elegir(String c) => setState(() {
        categoria = c;
        if (!_grupoElegido || ingreso) grupo = e.grupoDe[c] ?? '';
      });

  void decir(String s) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(s)));

  Future<void> guardar(int centavos, String c) async {
    setState(() => guardando = true);
    final m = Mov(
      id: widget.mov?.id ?? '',
      fecha: iso(fecha),
      concepto: concepto.text.trim().isEmpty ? c : concepto.text.trim(),
      categoria: c,
      ingreso: ingreso,
      centavos: centavos,
      notas: notas.text.trim(),
      grupo: ingreso ? '' : grupo,
    );
    try {
      if (widget.aviso != null) {
        if (!await Nativo.aprobar(widget.aviso!.id, m)) {
          if (mounted) Navigator.pop(context, const Hecho('Ese movimiento ya estaba registrado'));
          return;
        }
      } else {
        await Nativo.guardar(m);
      }
      HapticFeedback.mediumImpact();
      final antes = widget.mov;
      if (mounted) Navigator.pop(context, Hecho('Guardado: ${pesos(centavos)}', antes == null ? null : () => Nativo.guardar(antes)));
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => guardando = false);
      decir(x.message ?? 'No se pudo guardar');
    }
  }

  Future<void> borrar() async {
    final m = widget.mov!;
    try {
      await Nativo.borrar(m.id);
      if (mounted) Navigator.pop(context, Hecho('Se borró ${m.concepto}', () => Nativo.guardar(m)));
    } on PlatformException catch (x) {
      decir(x.message ?? 'No se pudo borrar');
    }
  }

  Future<void> elegirFecha() async {
    final hoy = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: fecha,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoy.year + 1, 12, 31),
      switchToInputEntryModeIcon: const Icon(Iconos.editar),
      switchToCalendarEntryModeIcon: const Icon(Iconos.calendario),
    );
    if (d != null && mounted) setState(() => fecha = d);
  }

  Future<void> elegirGrupo() async {
    final g = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        maxChildSize: .9,
        builder: (_, s) => ListView(controller: s, children: [
          for (final n in {'', ...e.grupos, if (grupo.isNotEmpty) grupo})
            ListTile(
              leading: Icon(n.isEmpty ? Iconos.cerrar : Iconos.de(e.iconosGrupo[n])),
              title: Text(n.isEmpty ? 'Sin grupo' : n),
              trailing: n == grupo ? const Icon(Iconos.listo) : null,
              onTap: () => Navigator.pop(c, n),
            ),
        ]),
      ),
    );
    if (g == null || !mounted) return;
    setState(() {
      grupo = g;
      _grupoElegido = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final lista = ingreso ? e.ingresos : e.egresos;
    final categorias = [...lista, if (categoria != null && categoria!.isNotEmpty && !lista.contains(categoria)) categoria!];
    final centavos = centavosDe(monto), c = categoria;
    final que = ingreso ? 'entrada' : 'gasto';
    final boton = centavos == null
        ? 'Escribe el monto'
        : c == null
            ? 'Elige una categoría'
            : '${widget.aviso != null ? 'Registrar' : 'Guardar'} $que de ${pesos(centavos)}';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.aviso != null ? 'Revisar aviso' : widget.mov != null ? 'Editar' : 'Anotar'),
        actions: [
          if (widget.mov != null) IconButton(onPressed: borrar, icon: const Icon(Iconos.borrar), tooltip: 'Borrar'),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(margen, 4, margen, 16), children: [
              SegmentedButton<bool>(
                expandedInsets: EdgeInsets.zero,
                segments: const [
                  ButtonSegment(value: false, icon: Icon(Iconos.salio), label: Text('Gasto')),
                  ButtonSegment(value: true, icon: Icon(Iconos.entro), label: Text('Entró')),
                ],
                selected: {ingreso},
                onSelectionChanged: (s) => setState(() {
                  ingreso = s.first;
                  categoria = null;
                  grupo = '';
                  _grupoElegido = false;
                }),
              ),
              Semantics(
                label: 'Monto: ${centavos == null ? 'vacío' : pesos(centavos)}',
                liveRegion: true,
                excludeSemantics: true,
                child: GestureDetector(
                  key: const Key('monto'),
                  behavior: HitTestBehavior.opaque,
                  onTap: FocusScope.of(context).unfocus,
                  child: Container(
                    height: 84,
                    alignment: Alignment.center,
                    child: FittedBox(
                      child: Text(
                        '\$${_conComas(monto)}',
                        style: t.textTheme.displayMedium!.copyWith(
                          color: monto.isEmpty
                              ? t.colorScheme.onSurfaceVariant.withValues(alpha: .5)
                              : ingreso
                                  ? t.colorScheme.primary
                                  : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.aviso != null && widget.aviso!.texto.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(widget.aviso!.texto, style: t.textTheme.bodySmall, maxLines: 5, overflow: TextOverflow.ellipsis),
                ),
              _categorias(categorias, t),
              const SizedBox(height: 14),
              TextField(
                key: const Key('concepto'),
                controller: concepto,
                focusNode: enConcepto,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: '¿En qué? (opcional)'),
              ),
              const SizedBox(height: 6),
              _dato(t, Iconos.calendario, 'Fecha', diaBonito(iso(fecha)), elegirFecha),
              if (!mas)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => mas = true),
                    icon: const Icon(Iconos.abajo),
                    label: Text(ingreso ? 'Agregar nota' : 'Grupo y nota'),
                  ),
                )
              else ...[
                if (!ingreso) _dato(t, Iconos.de(e.iconosGrupo[grupo]), 'Grupo', grupo.isEmpty ? 'Sin grupo' : grupo, elegirGrupo),
                const SizedBox(height: 6),
                TextField(
                  controller: notas,
                  focusNode: enNotas,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Nota (opcional)'),
                  maxLines: null,
                ),
              ],
            ]),
          ),
          if (!escribiendo) _Teclado(teclear),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
            child: FilledButton(
              key: const Key('guardar'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: guardando || centavos == null || c == null ? null : () => guardar(centavos, c),
              child: Text(boton, textAlign: TextAlign.center),
            ),
          ),
        ]),
      ),
    );
  }

  static String _conComas(String s) {
    if (s.isEmpty) return '0';
    final [enteros, ...resto] = s.split('.');
    final n = (enteros.isEmpty ? '0' : enteros).replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
    return [n, ...resto].join('.');
  }

  /// Cuadrícula: todas las categorías a la vista, al alcance del pulgar.
  Widget _categorias(List<String> l, ThemeData t) => LayoutBuilder(builder: (context, c) {
        final escala = MediaQuery.textScalerOf(context).scale(1);
        final n = (c.maxWidth / (112 * escala.clamp(1, 1.6))).floor().clamp(2, 6);
        final ancho = (c.maxWidth - 8 * (n - 1)) / n;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final x in l)
            SizedBox(
              width: ancho,
              child: Semantics(
                selected: x == categoria,
                button: true,
                child: Material(
                  color: x == categoria ? t.colorScheme.secondaryContainer : t.colorScheme.surfaceContainerLowest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: x == categoria ? t.colorScheme.primary : t.colorScheme.outlineVariant,
                      width: x == categoria ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => elegir(x),
                    child: Container(
                      height: 40 + 34 * escala,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Iconos.de(e.iconos[x]), size: 24, color: t.colorScheme.primary),
                        const SizedBox(height: 3),
                        Text(
                          x,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.textTheme.labelMedium!.copyWith(height: 1.15).grosor(x == categoria ? 700 : 500),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
        ]);
      });

  Widget _dato(ThemeData t, IconData icono, String nombre, String valor, VoidCallback f) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: Icon(icono, color: t.colorScheme.primary),
        title: Text(nombre),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(valor, style: t.textTheme.bodyLarge!.grosor(600)),
          const SizedBox(width: 4),
          const Icon(Iconos.derecha, size: 18),
        ]),
        onTap: f,
      );
}

class _Teclado extends StatelessWidget {
  final ValueChanged<String> alTeclear;
  const _Teclado(this.alTeclear);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final alto = MediaQuery.sizeOf(context).height < 680 ? 48.0 : 54.0;
    Widget tecla(String c) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Material(
              color: c == '<' || c == '.' ? Colors.transparent : t.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => alTeclear(c),
                onLongPress: c == '<' ? () { for (var i = 0; i < 11; i++) { alTeclear('<'); } } : null,
                child: SizedBox(
                  height: alto - 6,
                  child: Center(
                    child: c == '<'
                        ? const Icon(Iconos.borrarCifra, semanticLabel: 'Borrar cifra')
                        : Text(
                            c,
                            semanticsLabel: c == '.' ? 'punto' : c,
                            textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                            style: t.textTheme.titleLarge!.monto.grosor(600),
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
    return Container(
      color: t.colorScheme.surfaceContainer,
      padding: const EdgeInsets.fromLTRB(margen - 3, 6, margen - 3, 6),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final f in const ['123', '456', '789', '.0<']) Row(children: [for (final c in f.split('')) tecla(c)]),
      ]),
    );
  }
}
