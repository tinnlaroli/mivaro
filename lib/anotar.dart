import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'datos.dart';
import 'iconos.dart';
import 'piezas.dart';
import 'tarjetas.dart';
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

  /// Id de la tarjeta; al anotar algo nuevo se propone la del frente de la cartera.
  late String cuenta = widget.mov?.cuenta ?? widget.aviso?.cuenta ?? e.cuentas.firstOrNull?.id ?? '';
  DateTime fecha = DateTime.now();

  Estado get e => widget.estado;

  /// Un movimiento sin id todavía no existe: solo trae datos para empezar.
  bool get editando => widget.mov != null && widget.mov!.id.isNotEmpty;
  bool get escribiendo => enConcepto.hasFocus || enNotas.hasFocus;

  @override
  void initState() {
    super.initState();
    for (final f in [enConcepto, enNotas]) {
      f.addListener(() => setState(() {}));
    }
    final m = widget.mov, d = widget.aviso;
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

  void cambiarTipo(bool v) {
    HapticFeedback.selectionClick();
    setState(() {
      ingreso = v;
      categoria = null;
      grupo = '';
      _grupoElegido = false;
    });
  }

  void decir(String s) => avisar(context, Hecho(s, null, Tono.falla));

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
      cuenta: cuenta,
    );
    try {
      if (widget.aviso != null) {
        if (!await Nativo.aprobar(widget.aviso!.id, m)) {
          if (mounted) Navigator.pop(context, const Hecho('Ese movimiento ya estaba registrado', null, Tono.nota));
          return;
        }
      } else {
        await Nativo.guardar(m);
      }
      HapticFeedback.mediumImpact();
      final antes = editando ? widget.mov : null;
      if (mounted) Navigator.pop(context, Hecho('Guardado: ${pesos(centavos)}', antes == null ? null : () => Nativo.guardar(antes)));
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => guardando = false);
      decir(x.message ?? 'No se pudo guardar');
    }
  }

  Future<void> borrar() async {
    final m = widget.mov!;
    if (!await confirmarBorrar(context, m, conHoja: widget.estado.conectado)) return;
    try {
      await Nativo.borrar(m.id);
      if (mounted) Navigator.pop(context, Hecho('Se eliminó ${m.concepto}', () => Nativo.guardar(m), Tono.borrado));
    } on PlatformException catch (x) {
      decir(x.message ?? 'No se pudo eliminar');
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
    final que = ingreso ? 'ingreso' : 'egreso';
    final boton = centavos == null
        ? 'Escribe el monto'
        : c == null
            ? 'Elige una categoría'
            : '${widget.aviso != null ? 'Registrar' : 'Guardar'} $que de ${pesos(centavos)}';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.aviso != null ? 'Revisar aviso' : editando ? 'Editar' : 'Anotar'),
        actions: [
          if (editando) IconButton(onPressed: borrar, icon: const Icon(Iconos.borrar), tooltip: 'Eliminar'),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(margen, 4, margen, 16), children: [
              _tipo(t),
              Semantics(
                label: 'Monto: ${centavos == null ? 'vacío' : pesos(centavos)}',
                liveRegion: true,
                excludeSemantics: true,
                child: GestureDetector(
                  key: const Key('monto'),
                  behavior: HitTestBehavior.opaque,
                  onTap: FocusScope.of(context).unfocus,
                  child: Container(
                    height: 74,
                    alignment: Alignment.center,
                    child: FittedBox(
                      child: _Monto(
                        '\$${_conComas(monto)}',
                        t.textTheme.displayMedium!.copyWith(
                          color: monto.isEmpty
                              ? t.colorScheme.onSurfaceVariant.withValues(alpha: .5)
                              : _tono(t).$1,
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
              Funde(de: ingreso, child: _categorias(categorias, t)),
              if (e.cuentas.isNotEmpty) ..._tarjetas(t),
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
              Funde(
                de: (mas, ingreso),
                child: !mas ? Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => setState(() => mas = true),
                    icon: const Icon(Iconos.abajo),
                    label: Text(ingreso ? 'Agregar nota' : 'Grupo y nota'),
                  ),
                ) : Column(children: [
                if (!ingreso) _dato(t, Iconos.de(e.iconosGrupo[grupo]), 'Grupo', grupo.isEmpty ? 'Sin grupo' : grupo, elegirGrupo),
                const SizedBox(height: 6),
                TextField(
                  controller: notas,
                  focusNode: enNotas,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Nota (opcional)'),
                  maxLines: null,
                ),
              ])),
            ]),
          ),
          Ajusta(
            duration: const Duration(milliseconds: 220),
            alignment: Alignment.topCenter,
            child: escribiendo ? const SizedBox(width: double.infinity) : _Teclado(teclear),
          ),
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

  List<Widget> _tarjetas(ThemeData t) {
    final suya = e.cuentas.where((c) => c.id == cuenta).firstOrNull;
    return [
      const SizedBox(height: 10),
      Text(suya == null ? 'Sin tarjeta' : ingreso ? 'Llega a ${suya.nombre}' : 'Sale de ${suya.nombre}', style: t.textTheme.titleMedium),
      const SizedBox(height: 6),
      // Llega hasta las orillas de la pantalla para que se note que sigue.
      SizedBox(
        height: 36 + 34 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
        child: OverflowBox(
          maxWidth: MediaQuery.sizeOf(context).width,
          child: EligeTarjeta(cuentas: e.cuentas, elegida: cuenta, alElegir: (c) => setState(() => cuenta = c)),
        ),
      ),
    ];
  }

  /// Todas las categorías a la vista, sin cajas: el icono es el botón y se llena al elegirlo.
  Widget _categorias(List<String> l, ThemeData t) => LayoutBuilder(builder: (context, c) {
        final escala = MediaQuery.textScalerOf(context).scale(1);
        final n = (c.maxWidth / (64 * escala.clamp(1, 1.8))).floor().clamp(2, 8);
        final (color, sobre) = _tono(t);
        return Wrap(runSpacing: 6, children: [
          for (final x in l)
            SizedBox(
              width: c.maxWidth / n,
              child: Opcion(
                Iconos.de(e.iconos[x]),
                x,
                elegida: x == categoria,
                color: color,
                sobre: sobre,
                alTocar: (_) {
                  HapticFeedback.selectionClick();
                  elegir(x);
                },
              ),
            ),
        ]);
      });

  /// Terracota si sale, verde si entra, y lo que se lee encima.
  (Color, Color) _tono(ThemeData t) => ingreso ? (t.colorScheme.primary, t.colorScheme.onPrimary) : (Tonos.de(context).gastoTexto, t.colorScheme.surface);

  Widget _tipo(ThemeData t) {
    final (color, sobre) = _tono(t);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: t.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: dura(context, media),
            curve: entrada,
            alignment: Alignment(ingreso ? 1 : -1, 0),
            child: FractionallySizedBox(
              widthFactor: .5,
              child: AnimatedContainer(
                duration: dura(context, media),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
        Row(children: [
          for (final (v, n, i) in const [(false, 'Egreso', Iconos.salio), (true, 'Ingreso', Iconos.entro)])
            Expanded(
              child: Semantics(
                selected: v == ingreso,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: v == ingreso ? sobre : t.colorScheme.onSurfaceVariant),
                  onPressed: v == ingreso ? () {} : () => cambiarTipo(v),
                  icon: Icon(i, size: 20),
                  label: Text(n),
                ),
              ),
            ),
        ]),
      ]),
    );
  }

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

/// Lo tecleado: cada cifra nueva sube a su lugar y el resto se recorre.
class _Monto extends StatelessWidget {
  final String texto;
  final TextStyle estilo;
  const _Monto(this.texto, this.estilo);

  @override
  Widget build(BuildContext context) {
    var cifra = 0;
    final comas = ','.allMatches(texto).length;
    var coma = 0;
    return Ajusta(
      duration: corta,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final c in texto.split(''))
          // Las comas se cuentan desde la derecha: así siguen siendo la misma al recorrerse.
          _Sube(key: ValueKey(c == ',' ? 'coma ${comas - coma++}' : '$c ${cifra++}'), child: Text(c, style: estilo)),
      ]),
    );
  }
}

class _Sube extends StatelessWidget {
  final Widget child;
  const _Sube({super.key, required this.child});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
        tween: Tween(begin: quieto(context) ? 1.0 : 0.0, end: 1.0),
        duration: dura(context, corta),
        curve: Curves.easeOutCubic,
        builder: (_, v, hijo) => Opacity(
          opacity: v,
          child: Transform.translate(offset: Offset(0, 22 * (1 - v)), child: hijo),
        ),
        child: child,
      );
}
