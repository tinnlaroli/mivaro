import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'datos.dart';
import 'deslizar.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'tarjetas.dart';
import 'tema.dart';
import 'vista.dart';

const cadaCuanto = {'semana': 'Cada semana', 'quincena': 'Cada quincena', 'mes': 'Cada mes', 'anio': 'Cada año'};

/// "hoy", "mañana", "en 5 días" o "hace 2 días".
String faltaPara(String fecha, [DateTime? hoy]) {
  final h = hoy ?? DateTime.now(), f = DateTime.parse(fecha);
  // En UTC un cambio de horario no se come un día.
  final d = DateTime.utc(f.year, f.month, f.day).difference(DateTime.utc(h.year, h.month, h.day)).inDays;
  return switch (d) { 0 => 'hoy', 1 => 'mañana', -1 => 'ayer', > 0 => 'en $d días', _ => 'hace ${-d} días' };
}

/// Una fecha de un pago o ingreso fijo. Se registra con la palomita o a la derecha; a la izquierda se salta esa vez.
class FilaFijo extends StatelessWidget {
  final PrincipalState app;
  final Estado e;
  final Fijo f;
  final String fecha;
  const FilaFijo(this.app, this.e, this.f, this.fecha, {super.key});

  Future<void> registrar() async {
    HapticFeedback.mediumImpact();
    String? id;
    await app.hacer(() async => id = await Nativo.registrarFijo(f.id, fecha));
    if (id != null) app.decir(Hecho('Registrado: ${f.concepto}, ${dinero(f.centavos)}', () => Nativo.deshacerFijo(f.id, fecha, id!)));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context);
    final color = f.ingreso ? t.colorScheme.primary : tonos.gastoTexto, vencido = fecha.compareTo(iso(DateTime.now())) < 0;
    return Deslizable(
      derecha: Gesto(Iconos.listo, 'Registrar', t.colorScheme.primary, hacer: (_) => registrar()),
      izquierda: Gesto(
        Iconos.saltar, 'Saltar', tonos.ahorro,
        hacer: (_) => app.hacer(() => Nativo.saltarFijo(f.id, fecha), Hecho('${f.concepto}: esta vez no', () => Nativo.deshacerFijo(f.id, fecha, ''), Tono.nota)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: margen, right: 6),
        minTileHeight: 64,
        leading: IconoCirculo(Iconos.de(e.iconoDe(f.categoria, ingreso: f.ingreso)), color: color),
        title: Text(f.concepto, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyLarge!.grosor(600)),
        subtitle: Text(
          '${f.ingreso ? 'Llega' : 'Toca'} ${faltaPara(fecha)}',
          style: t.textTheme.bodySmall!.copyWith(color: vencido ? tonos.gastoTexto : null),
        ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('${f.ingreso ? '+' : '−'}${dinero(f.centavos)}', style: t.textTheme.titleMedium!.monto.copyWith(color: color)),
          IconButton(onPressed: registrar, icon: Icon(Iconos.listo, color: t.colorScheme.primary), tooltip: 'Registrar ${f.concepto}'),
        ]),
        // El recibo casi nunca llega igual: al tocarlo se puede corregir antes de guardar.
        onTap: () => app.anotar(desde: context, fijo: (f, fecha)),
      ),
    );
  }
}

/// Todos los pagos e ingresos que se repiten.
class PantallaFijos extends StatelessWidget {
  final PrincipalState app;
  const PantallaFijos(this.app, {super.key});

  Future<void> abrir(BuildContext context, BuildContext desde, Estado e, [Fijo? f]) async {
    final h = await abrirEnCirculo<Hecho>(context, desde, FormaFijo(estado: e, fijo: f), icono: f == null ? Iconos.agregar : Iconos.repetir);
    if (h == null) return;
    await app.cargar();
    app.decir(h);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: app.estado,
        builder: (context, e, _) {
          if (e == null) return const Scaffold();
          final t = Theme.of(context), porMes = [for (final f in e.fijos) if (f.activo && !f.ingreso) f].fold(0, (a, f) => a + f.alMes);
          final vienen = e.vienen;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Pagos fijos'),
              actions: [
                if (e.fijos.isNotEmpty)
                  Builder(builder: (c) => IconButton(onPressed: () => abrir(context, c, e), icon: const Icon(Iconos.agregar), tooltip: 'Agregar pago fijo')),
                const SizedBox(width: 6),
              ],
            ),
            body: e.fijos.isEmpty
                ? SingleChildScrollView(
                    child: Vacio(
                      icono: Iconos.repetir,
                      titulo: 'Que no te agarren de sorpresa',
                      detalle: 'Agrega la renta, la luz o tus suscripciones. Te aviso un día antes, y al pagar lo registras con un toque.',
                      acciones: [
                        Builder(
                          builder: (c) => FilledButton.icon(
                            onPressed: () => abrir(context, c, e), icon: const Icon(Iconos.agregar), label: const Text('Agregar el primero'),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView(padding: const EdgeInsets.only(bottom: 32), children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(margen, 4, margen, 0),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Al mes se te van cerca de', style: t.textTheme.bodyLarge),
                        FittedBox(child: Cifra(porMes, style: t.textTheme.displayMedium!.copyWith(height: 1.15))),
                      ]),
                    ),
                    if (vienen.isNotEmpty) const Seccion('Lo que viene'),
                    ListaViva(children: [for (final (f, d) in vienen) FilaFijo(app, e, f, d, key: ValueKey('${f.id} $d'))]),
                    const Seccion('Todos'),
                    ListaViva(children: [
                      for (final f in e.fijos)
                        Builder(
                          key: ValueKey(f.id),
                          builder: (c) => ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                            leading: IconoCirculo(
                              Iconos.de(e.iconoDe(f.categoria, ingreso: f.ingreso)),
                              color: !f.activo ? t.colorScheme.outline : f.ingreso ? t.colorScheme.primary : Tonos.de(context).gastoTexto,
                            ),
                            title: Text(f.concepto),
                            subtitle: Text(f.activo ? '${cadaCuanto[f.cada]}${f.fechas.isEmpty ? '' : ', sigue ${diaBonito(f.fechas.first).toLowerCase()}'}' : 'En pausa'),
                            trailing: Text(dinero(f.centavos), style: t.textTheme.titleMedium!.monto),
                            onTap: () => abrir(context, c, e, f),
                          ),
                        ),
                    ]),
                    SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                      secondary: const IconoCirculo(Iconos.aviso),
                      title: const Text('Avisarme de los pagos'),
                      subtitle: Text(e.permisoAvisar ? 'Un día antes y el mismo día, por la mañana' : 'Falta permitir las notificaciones'),
                      value: e.recordarFijos && e.permisoAvisar,
                      onChanged: (v) => app.hacer(() async {
                        await Nativo.recordarFijos(v);
                        if (v && !e.permisoAvisar) await Nativo.hacer('pedirAvisar');
                        return null;
                      }),
                    ),
                  ]),
          );
        },
      );
}

/// Un punto de partida: qué es, cada cuánto suele tocar y en qué categoría de inicio cae.
typedef _Idea = ({String nombre, String icono, String cada, String categoria, bool ingreso});

const _pagos = <_Idea>[
  (nombre: 'Renta', icono: 'key', cada: 'mes', categoria: 'Casa y servicios', ingreso: false),
  (nombre: 'Luz', icono: 'lightning', cada: 'mes', categoria: 'Casa y servicios', ingreso: false),
  (nombre: 'Agua', icono: 'drop', cada: 'mes', categoria: 'Casa y servicios', ingreso: false),
  (nombre: 'Internet', icono: 'wifi-high', cada: 'mes', categoria: 'Casa y servicios', ingreso: false),
  (nombre: 'Celular', icono: 'device-mobile', cada: 'mes', categoria: 'Saldo y recargas', ingreso: false),
  (nombre: 'Streaming', icono: 'television', cada: 'mes', categoria: 'Reparación y tecnología', ingreso: false),
  (nombre: 'Escuela', icono: 'graduation-cap', cada: 'mes', categoria: 'Escuela y trámites', ingreso: false),
  (nombre: 'Gimnasio', icono: 'barbell', cada: 'mes', categoria: 'Salud', ingreso: false),
  (nombre: 'Seguro', icono: 'shield-check', cada: 'anio', categoria: '', ingreso: false),
  (nombre: '', icono: 'receipt', cada: 'mes', categoria: '', ingreso: false),
];
const _llegan = <_Idea>[
  (nombre: 'Sueldo', icono: 'briefcase', cada: 'quincena', categoria: 'Sueldo', ingreso: true),
  (nombre: 'Beca', icono: 'books', cada: 'mes', categoria: 'Regalos y apoyos', ingreso: true),
  (nombre: '', icono: 'coins', cada: 'mes', categoria: '', ingreso: true),
];

/// Crear o editar un pago o ingreso que se repite. Al crear, primero se toca qué es: de ahí sale si es pago o ingreso.
class FormaFijo extends StatefulWidget {
  final Estado estado;
  final Fijo? fijo;
  const FormaFijo({super.key, required this.estado, this.fijo});

  @override
  State<FormaFijo> createState() => _FormaFijoState();
}

class _FormaFijoState extends State<FormaFijo> {
  late final antes = widget.fijo;
  late final concepto = TextEditingController(text: antes?.concepto);
  late final monto = TextEditingController(text: antes == null ? '' : escrito(antes!.centavos));
  final enConcepto = FocusNode(), enMonto = FocusNode();
  late bool ingreso = antes?.ingreso ?? false, activo = antes?.activo ?? true;
  late String cada = antes?.cada ?? 'mes', cuenta = antes?.cuenta ?? '', desde = antes?.fechas.firstOrNull ?? antes?.desde ?? iso(DateTime.now());
  late String? categoria = antes?.categoria;

  /// [eligiendo]: falta decir qué es. [abierta]: se ven todas las categorías.
  late bool eligiendo = antes == null, abierta = antes == null;
  bool guardando = false;

  Estado get e => widget.estado;

  @override
  void dispose() {
    for (final x in [concepto, monto, enConcepto, enMonto]) {
      x.dispose();
    }
    super.dispose();
  }

  void empezar(_Idea i) {
    HapticFeedback.selectionClick();
    final c = e.sugeridas[i.categoria] ?? i.categoria;
    setState(() {
      if (i.nombre.isNotEmpty || ingreso != i.ingreso || [..._pagos, ..._llegan].any((x) => x.nombre == concepto.text)) concepto.text = i.nombre;
      ingreso = i.ingreso;
      cada = i.cada;
      categoria = (ingreso ? e.ingresos : e.egresos).contains(c) ? c : null;
      abierta = categoria == null;
      eligiendo = false;
    });
    // Sigue lo único que falta por escribir.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !eligiendo) (concepto.text.isEmpty ? enConcepto : enMonto).requestFocus();
    });
  }

  void regresar() {
    FocusScope.of(context).unfocus();
    setState(() => eligiendo = true);
  }

  Future<void> hacer(Future<Object?> Function() f, Hecho h) async {
    setState(() => guardando = true);
    try {
      await f();
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context, h);
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => guardando = false);
      avisar(context, Hecho(x.message ?? 'No se pudo guardar', null, Tono.falla));
    }
  }

  Future<void> quitar() async {
    final si = await confirmar(
      context, titulo: '¿Eliminar ${antes!.concepto}?', detalle: 'Lo que ya registraste se conserva. Solo deja de repetirse.', accion: 'Eliminar',
    );
    if (si && mounted) await hacer(() => Nativo.quitarFijo(antes!.id), Hecho('Se eliminó ${antes!.concepto}', null, Tono.borrado));
  }

  Future<void> elegirFecha() async {
    FocusScope.of(context).unfocus();
    final hoy = DateTime.now();
    final d = await showDatePicker(
      context: context, initialDate: DateTime.parse(desde), firstDate: DateTime(hoy.year - 2), lastDate: DateTime(hoy.year + 2, 12, 31),
      helpText: ingreso ? '¿Cuándo llega?' : '¿Cuándo toca pagar?',
      switchToInputEntryModeIcon: const Icon(Iconos.editar), switchToCalendarEntryModeIcon: const Icon(Iconos.calendario),
    );
    if (d != null && mounted) setState(() => desde = iso(d));
  }

  (Color, Color) get _tono => _tonoDe(ingreso);
  (Color, Color) _tonoDe(bool ingreso) {
    final t = Theme.of(context);
    return ingreso ? (t.colorScheme.primary, t.colorScheme.onPrimary) : (Tonos.de(context).gastoTexto, t.colorScheme.surface);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // Atrás regresa a elegir qué es, sin perder lo escrito.
        canPop: antes != null || eligiendo,
        onPopInvokedWithResult: (salio, _) {
          if (!salio) regresar();
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(antes != null ? 'Editar' : eligiendo ? '¿Qué se repite?' : ingreso ? 'Nuevo ingreso fijo' : 'Nuevo pago fijo'),
            actions: [
              if (antes != null) IconButton(onPressed: guardando ? null : quitar, icon: const Icon(Iconos.borrar), tooltip: 'Eliminar'),
              const SizedBox(width: 6),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Desliza(de: eligiendo, lado: eligiendo ? -1 : 1, alinea: Alignment.topCenter, child: eligiendo ? _elegir() : _forma()),
          ),
        ),
      );

  Widget _elegir() => ListView(padding: const EdgeInsets.fromLTRB(margen, 8, margen, 24), children: [
        for (final (titulo, l) in const [('Lo que pagas', _pagos), ('Lo que te llega', _llegan)]) ...[
          Padding(padding: const EdgeInsets.only(top: 8, bottom: 14), child: Text(titulo, style: Theme.of(context).textTheme.titleLarge)),
          _rejilla(84, [
            for (final i in l)
              Opcion(
                Iconos.de(i.icono), i.nombre.isNotEmpty ? i.nombre : i.ingreso ? 'Otro ingreso' : 'Otro pago',
                color: _tonoDe(i.ingreso).$1, alTocar: (_) => empezar(i),
              ),
          ]),
          const SizedBox(height: 18),
        ],
      ]);

  Widget _rejilla(double ancho, List<Widget> l) => LayoutBuilder(builder: (context, caja) {
        final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.8), n = (caja.maxWidth / (ancho * escala)).floor().clamp(2, 8);
        return Wrap(runSpacing: ancho > 70 ? 16 : 6, children: [for (final x in l) SizedBox(width: caja.maxWidth / n, child: x)]);
      });

  Widget _forma() {
    final t = Theme.of(context), n = centavosDe(monto.text), nombre = concepto.text.trim(), c = categoria;
    final (color, sobre) = _tono;
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(margen, 0, margen, 16), children: [
          _cifra(t, color),
          Text(
            'Si cambia cada vez, pon uno parecido.', textAlign: TextAlign.center,
            style: t.textTheme.bodySmall!.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          TextField(
            key: const Key('concepto fijo'), controller: concepto, focusNode: enConcepto, onChanged: (_) => setState(() {}), maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: ingreso ? '¿Qué te llega?' : '¿Qué pagas?', counterText: ''),
          ),
          const SizedBox(height: 18),
          Segmentos(
            elegido: cadaCuanto.keys.toList().indexOf(cada), color: color, sobre: sobre,
            opciones: const [('Semana', null), ('Quincena', null), ('Mes', null), ('Año', null)],
            alElegir: (i) {
              HapticFeedback.selectionClick();
              setState(() => cada = cadaCuanto.keys.elementAt(i));
            },
          ),
          const SizedBox(height: 4),
          _dato(IconoCirculo(Iconos.calendario, color: color), cuandoSeRepite(cada, desde), '${ingreso ? 'Llega' : 'Toca'} ${_siguiente()}', elegirFecha),
          Funde(
            de: (ingreso, abierta || c == null),
            child: c != null && !abierta
                ? _dato(
                    IconoCirculo(Iconos.de(e.iconoDe(c, ingreso: ingreso)), color: color), c, 'Categoría',
                    () { FocusScope.of(context).unfocus(); setState(() => abierta = true); },
                  )
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 8),
                    Text('¿En qué categoría va?', style: t.textTheme.titleMedium),
                    const SizedBox(height: 10),
                    _rejilla(64, [
                      for (final x in {...ingreso ? e.ingresos : e.egresos, ?c})
                        Opcion(
                          Iconos.de(e.iconoDe(x, ingreso: ingreso)), x, elegida: x == c, color: color, sobre: sobre,
                          alTocar: (_) { HapticFeedback.selectionClick(); setState(() { categoria = x; abierta = false; }); },
                        ),
                    ]),
                  ]),
          ),
          if (e.cuentas.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(ingreso ? 'Llega a' : 'Sale de', style: t.textTheme.titleMedium),
            const SizedBox(height: 6),
            SizedBox(
              height: 36 + 34 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 2),
              child: OverflowBox(
                maxWidth: MediaQuery.sizeOf(context).width,
                child: EligeTarjeta(cuentas: e.cuentas, elegida: cuenta, alElegir: (x) => setState(() => cuenta = x)),
              ),
            ),
          ],
          if (antes != null) ...[
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: const Text('Activo'), subtitle: const Text('En pausa no avisa ni se descuenta'),
              value: activo, onChanged: (v) => setState(() => activo = v),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() { ingreso = !ingreso; categoria = null; abierta = true; }),
                icon: const Icon(Iconos.pasar), label: Text(ingreso ? 'En realidad es un pago' : 'En realidad es un ingreso'),
              ),
            ),
          ],
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
        child: FilledButton(
          key: const Key('guardar fijo'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
          onPressed: nombre.isEmpty || n == null || c == null || guardando
              ? null
              : () => hacer(
                    () => Nativo.guardarFijo(Fijo(
                      id: antes?.id ?? '', concepto: nombre, ingreso: ingreso, categoria: c, cuenta: cuenta, centavos: n, cada: cada, desde: desde, activo: activo,
                    )),
                    Hecho('$nombre: guardado'),
                  ),
          child: Text(n == null ? 'Escribe el monto' : nombre.isEmpty ? 'Escribe qué es' : c == null ? 'Elige una categoría' : 'Guardar ${pesos(n)}'),
        ),
      ),
    ]);
  }

  /// "hoy", o "el lunes 5 de enero, en 8 días".
  String _siguiente() {
    final falta = faltaPara(desde);
    return const ['hoy', 'mañana', 'ayer'].contains(falta) ? falta : 'el ${diaBonito(desde).toLowerCase()}, $falta';
  }

  /// El monto, grande y al centro como en Anotar. Tocar cualquier parte abre el teclado.
  Widget _cifra(ThemeData t, Color color) {
    final estilo = t.textTheme.displayMedium!.monto.copyWith(color: monto.text.isEmpty ? t.colorScheme.onSurfaceVariant.withValues(alpha: .5) : color);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enMonto.requestFocus,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          ExcludeSemantics(child: Text(r'$', style: estilo)),
          Flexible(
            child: IntrinsicWidth(
              child: Semantics(
                label: '¿Cuánto?',
                child: TextField(
                  key: const Key('monto fijo'), controller: monto, focusNode: enMonto, onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')), LengthLimitingTextInputFormatter(12)],
                  style: estilo, cursorColor: color,
                  decoration: InputDecoration(
                    hintText: '0', hintStyle: estilo, filled: false, isDense: true, contentPadding: EdgeInsets.zero,
                    border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _dato(Widget icono, String titulo, String detalle, VoidCallback f) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: icono, title: Text(titulo, style: Theme.of(context).textTheme.bodyLarge!.grosor(600)), subtitle: Text(detalle),
        trailing: const Icon(Iconos.derecha, size: 18), onTap: f,
      );
}
