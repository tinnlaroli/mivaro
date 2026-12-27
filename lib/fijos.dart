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

const _ideas = [
  ('Renta', 'mes'), ('Luz', 'mes'), ('Agua', 'mes'), ('Internet', 'mes'), ('Celular', 'mes'), ('Streaming', 'mes'),
];

/// Crear o editar un pago o ingreso que se repite.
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
  late bool ingreso = antes?.ingreso ?? false, activo = antes?.activo ?? true;
  late String cada = antes?.cada ?? 'mes', cuenta = antes?.cuenta ?? '', desde = antes?.fechas.firstOrNull ?? antes?.desde ?? iso(DateTime.now());
  late String? categoria = antes?.categoria;
  bool guardando = false;

  Estado get e => widget.estado;

  @override
  void dispose() {
    concepto.dispose();
    monto.dispose();
    super.dispose();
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
    final hoy = DateTime.now();
    final d = await showDatePicker(
      context: context, initialDate: DateTime.parse(desde), firstDate: DateTime(hoy.year - 2), lastDate: DateTime(hoy.year + 2, 12, 31),
      helpText: ingreso ? '¿Cuándo llega?' : '¿Cuándo toca pagar?',
      switchToInputEntryModeIcon: const Icon(Iconos.editar), switchToCalendarEntryModeIcon: const Icon(Iconos.calendario),
    );
    if (d != null && mounted) setState(() => desde = iso(d));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), n = centavosDe(monto.text), nombre = concepto.text.trim(), c = categoria;
    final color = ingreso ? t.colorScheme.primary : Tonos.de(context).gastoTexto, sobre = ingreso ? t.colorScheme.onPrimary : t.colorScheme.surface;
    final lista = ingreso ? e.ingresos : e.egresos;
    return Scaffold(
      appBar: AppBar(
        title: Text(antes == null ? 'Nuevo pago fijo' : 'Editar'),
        actions: [
          if (antes != null) IconButton(onPressed: guardando ? null : quitar, icon: const Icon(Iconos.borrar), tooltip: 'Eliminar'),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(margen, 4, margen, 16), children: [
              Segmentos(
                elegido: ingreso ? 1 : 0, color: color, sobre: sobre,
                opciones: const [('Egreso', Iconos.salio), ('Ingreso', Iconos.entro)],
                alElegir: (i) => setState(() { ingreso = i == 1; categoria = null; }),
              ),
              const SizedBox(height: 14),
              if (antes == null && !ingreso)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Wrap(spacing: 8, children: [
                    for (final (x, k) in _ideas)
                      ActionChip(label: Text(x), onPressed: () => setState(() { concepto.text = x; cada = k; })),
                  ]),
                ),
              TextField(
                key: const Key('concepto fijo'), controller: concepto, onChanged: (_) => setState(() {}), maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: ingreso ? '¿Qué te llega?' : '¿Qué pagas?', counterText: ''),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('monto fijo'), controller: monto, onChanged: (_) => setState(() {}),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                style: t.textTheme.titleLarge!.monto,
                decoration: const InputDecoration(prefixText: r'$ ', labelText: '¿Cuánto?', helperText: 'Si cambia, pon uno parecido: lo corriges al registrarlo.', helperMaxLines: 3),
              ),
              const SizedBox(height: 14),
              Text('¿Cada cuánto?', style: t.textTheme.titleMedium),
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final MapEntry(key: k, value: x) in cadaCuanto.entries)
                  ChoiceChip(label: Text(x.substring(5)[0].toUpperCase() + x.substring(6)), showCheckmark: false, selected: k == cada, onSelected: (_) => setState(() => cada = k)),
              ]),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: Icon(Iconos.calendario, color: t.colorScheme.primary),
                title: Text(diaBonito(desde)),
                subtitle: Text(ingreso ? 'Próxima vez que llega' : 'Próxima vez que toca'),
                trailing: const Icon(Iconos.derecha, size: 18),
                onTap: elegirFecha,
              ),
              const SizedBox(height: 6),
              Text('Categoría', style: t.textTheme.titleMedium),
              const SizedBox(height: 8),
              Funde(
                de: ingreso,
                child: LayoutBuilder(builder: (context, caja) {
                  final escala = MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.8), cuantas = (caja.maxWidth / (64 * escala)).floor().clamp(2, 8);
                  return Wrap(runSpacing: 6, children: [
                    for (final x in {...lista, ?c})
                      SizedBox(
                        width: caja.maxWidth / cuantas,
                        child: Opcion(
                          Iconos.de(e.iconoDe(x, ingreso: ingreso)), x, elegida: x == c, color: color, sobre: sobre,
                          alTocar: (_) { HapticFeedback.selectionClick(); setState(() => categoria = x); },
                        ),
                      ),
                  ]);
                }),
              ),
              if (e.cuentas.isNotEmpty) ...[
                const SizedBox(height: 10),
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
              if (antes != null)
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: const Text('Activo'), subtitle: const Text('En pausa no avisa ni se descuenta'),
                  value: activo, onChanged: (v) => setState(() => activo = v),
                ),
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
              child: Text(nombre.isEmpty ? 'Escribe qué es' : n == null ? 'Escribe el monto' : c == null ? 'Elige una categoría' : 'Guardar ${pesos(n)}'),
            ),
          ),
        ]),
      ),
    );
  }
}
