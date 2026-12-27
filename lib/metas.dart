import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'catalogos.dart';
import 'datos.dart';
import 'deslizar.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'tarjetas.dart';
import 'tema.dart';
import 'vista.dart';

/// El color elegido, aclarado en el tema oscuro para que se distinga del fondo.
Color colorMeta(BuildContext c, String nombre) =>
    Theme.of(c).brightness == Brightness.light ? colorTarjeta(nombre) : Color.lerp(colorTarjeta(nombre), Colors.white, .42)!;

String _porciento(Meta m) => m.objetivo == 0 ? '' : '${(m.progreso * 100).floor()} %';

/// Qué hacer para llegar, en una frase.
String consejo(Meta m, [DateTime? hoy]) {
  final h = hoy ?? DateTime.now();
  if (m.objetivo == 0) return m.lleva == 0 ? 'Aparta lo que puedas, sin prisa.' : 'Sin tope: cada peso cuenta.';
  if (m.completa) return '¡La juntaste! Ya puedes usar ese dinero.';
  if (m.limite.isEmpty) {
    final d = m.llegada(h);
    return d == null ? 'Te faltan ${dinero(m.falta)}.' : 'A este paso la completas en ${meses[d.month - 1]}${d.year == h.year ? '' : ' de ${d.year}'}.';
  }
  if (m.limite.compareTo(iso(h)) < 0) return 'La fecha ya pasó y faltan ${dinero(m.falta)}. Puedes cambiarla.';
  final toca = m.tocaEsteMes(h);
  if (toca == 0) return 'Este mes ya cumpliste. Vas a tiempo.';
  final ya = m.esteMes(h);
  return ya > 0 ? 'Aparta ${dinero(toca)} más este mes para ir a tiempo.' : 'Aparta ${dinero(toca)} este mes para ir a tiempo.';
}

/// Lo que se ve en Cartera, en la pestaña de metas.
class VistaMetas extends StatelessWidget {
  final PrincipalState app;
  final Estado e;
  const VistaMetas(this.app, this.e, {super.key});

  static Future<void> nueva(PrincipalState app, BuildContext desde, {String? color}) async {
    final h = await abrirEnCirculo<Hecho>(app.context, desde, const FormaMeta(), color: colorMeta(desde, 'mostaza'), icono: Iconos.meta);
    if (h == null) return;
    await app.cargar();
    app.decir(h);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), activas = [for (final m in e.metas) if (m.activa) m], hechas = [for (final m in e.metas) if (!m.activa) m];
    if (e.metas.isEmpty) {
      return SingleChildScrollView(
        child: Column(children: [
          const SizedBox(height: 28),
          const ExcludeSemantics(child: Bolsillo(nivel: .55, color: 'mostaza', icono: 'airplane', tam: 116)),
          Vacio(
            icono: Iconos.meta,
            titulo: '¿Para qué quieres ahorrar?',
            detalle: 'Un viaje, un celular o para emergencias. Aparta dinero de tus tarjetas sin moverlo y mira cómo se llena el bolsillo.',
            acciones: [
              Builder(
                builder: (c) => FilledButton.icon(
                  onPressed: () => nueva(app, c), icon: const Icon(Iconos.agregar), label: const Text('Crear mi primera meta'),
                ),
              ),
            ],
          ),
        ]),
      );
    }
    final pasadas = [for (final c in e.cuentas) if (e.apartadoEn(c.id) > 0 && e.libreEn(c) < 0) c];
    return ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(margen, 0, margen, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Apartado en tus metas', style: t.textTheme.bodyLarge),
          FittedBox(child: Cifra(e.apartado, style: t.textTheme.displayMedium!.copyWith(height: 1.15))),
          if (e.apartado > 0)
            Text(
              'Te quedan ${dinero(math.max(0, e.saldo - e.apartado))} para lo demás.',
              style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
        ]),
      ),
      for (final c in pasadas) _pasada(c),
      ListaViva(children: [for (final m in activas) _Fila(app, m, key: ValueKey(m.id))]),
      if (hechas.isNotEmpty) ...[
        const Seccion('Cumplidas'),
        ListaViva(children: [for (final m in hechas) _Fila(app, m, key: ValueKey(m.id))]),
      ],
    ]);
  }

  /// Se gastó dinero que ya tenía destino.
  Widget _pasada(Cuenta c) {
    final sobra = -e.libreEn(c);
    final suya = [for (final m in e.metas) if (m.activa && m.en(c.id) > 0) m]..sort((a, b) => b.en(c.id).compareTo(a.en(c.id)));
    return Padding(
      padding: const EdgeInsets.fromLTRB(margen, 0, margen, 10),
      child: Card(
        child: Builder(
          builder: (x) => ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
            leading: Icon(Iconos.falta, color: Tonos.de(x).ahorroTexto),
            title: Text('Gastaste ${dinero(sobra)} de lo apartado en ${c.nombre}'),
            subtitle: Text('Toca para sacarlo de ${suya.first.nombre}, o déjalo si lo vas a reponer.'),
            trailing: const Icon(Iconos.derecha),
            onTap: () => mover(app, suya.first, sacar: true, cuenta: c.id, centavos: math.min(sobra, suya.first.en(c.id))),
          ),
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final PrincipalState app;
  final Meta m;
  const _Fila(this.app, this.m, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), color = colorMeta(context, m.color);
    late BuildContext bolsillo;
    return MergeSemantics(
      child: InkWell(
        onTap: () => abrirEnCirculo<void>(context, bolsillo, PantallaMeta(app, m.id), color: color, icono: Iconos.de(m.icono)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: margen, vertical: 10),
          child: Row(children: [
            Builder(builder: (c) {
              bolsillo = c;
              return Bolsillo(nivel: m.nivel, color: m.color, icono: m.icono, tam: 66);
            }),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(m.nombre, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.textTheme.titleMedium),
                Text.rich(TextSpan(children: [
                  TextSpan(text: dinero(m.lleva), style: t.textTheme.bodyLarge!.monto),
                  if (m.objetivo > 0) TextSpan(text: ' de ${dinero(m.objetivo)}', style: t.textTheme.bodyMedium),
                ])),
                Text(
                  m.activa ? consejo(m) : 'Cumplida',
                  style: t.textTheme.bodySmall!.copyWith(color: m.activa && !m.completa ? null : t.colorScheme.primary),
                ),
              ]),
            ),
            if (m.objetivo > 0 && m.activa) ...[
              const SizedBox(width: 10),
              Text(_porciento(m), style: t.textTheme.titleMedium!.monto.copyWith(color: color)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Una meta de cerca: el bolsillo, lo que toca apartar y de dónde salió el dinero.
class PantallaMeta extends StatefulWidget {
  final PrincipalState app;
  final String id;
  const PantallaMeta(this.app, this.id, {super.key});

  @override
  State<PantallaMeta> createState() => _PantallaMetaState();
}

class _PantallaMetaState extends State<PantallaMeta> with SingleTickerProviderStateMixin {
  late final fiesta = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
  late bool _completa = _meta?.completa ?? false;

  PrincipalState get app => widget.app;
  Meta? get _meta => app.estado.value?.metas.where((m) => m.id == widget.id).firstOrNull;

  @override
  void initState() {
    super.initState();
    app.estado.addListener(_revisar);
  }

  @override
  void dispose() {
    app.estado.removeListener(_revisar);
    fiesta.dispose();
    super.dispose();
  }

  /// Festeja solo el momento en que se completa.
  void _revisar() {
    final ahora = _meta?.completa ?? false;
    if (ahora && !_completa && (_meta?.activa ?? false)) {
      HapticFeedback.heavyImpact();
      if (!quieto(context)) fiesta.forward(from: 0);
    }
    _completa = ahora;
  }

  Future<void> editar(BuildContext desde, Meta m) async {
    final h = await abrirEnCirculo<Hecho>(context, desde, FormaMeta(meta: m), color: colorMeta(context, m.color), icono: Iconos.editar);
    if (h == null) return;
    await app.cargar();
    app.decir(h);
    if (_meta == null && mounted) Navigator.pop(context);
  }

  /// Al cumplirla su dinero queda libre. Si ya se gastó, de una vez se anota.
  Future<void> terminar(Meta m, {required bool gastado}) async {
    await app.hacer(() => Nativo.terminarMeta(m.id, true));
    if (!gastado || !mounted) {
      app.decir(Hecho('${m.nombre}: cumplida', () => Nativo.terminarMeta(m.id, false)));
      return;
    }
    final e = app.estado.value!;
    final donde = [...e.cuentas]..sort((a, b) => m.en(b.id).compareTo(m.en(a.id)));
    await app.anotar(
      mov: Mov(
        fecha: iso(DateTime.now()), concepto: m.nombre, categoria: '', ingreso: false, centavos: m.lleva,
        cuenta: donde.isEmpty ? '' : donde.first.id,
      ),
    );
  }

  Future<void> preguntarFin(Meta m) async {
    final gastado = await showModalBottomSheet<bool>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const IconoCirculo(Iconos.salio),
            title: const Text('Ya lo gasté'),
            subtitle: const Text('Termina la meta y anota el egreso'),
            onTap: () => Navigator.pop(c, true),
          ),
          ListTile(
            leading: const IconoCirculo(Iconos.fin),
            title: const Text('Solo terminarla'),
            subtitle: Text('${dinero(m.lleva)} quedan libres en tus tarjetas'),
            onTap: () => Navigator.pop(c, false),
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (gastado != null) await terminar(m, gastado: gastado);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: app.estado,
        builder: (context, e, _) {
          final m = _meta;
          if (e == null || m == null) return const Scaffold();
          final t = Theme.of(context), color = colorMeta(context, m.color);
          final donde = [for (final c in e.cuentas) if (m.en(c.id) != 0) c];
          return Scaffold(
            appBar: AppBar(title: Text(m.nombre)),
            body: Stack(children: [
              ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
                const SizedBox(height: 26),
                Center(child: Bolsillo(nivel: m.nivel, color: m.color, icono: m.icono, tam: 176)),
                const SizedBox(height: 18),
                Center(child: Cifra(m.lleva, style: t.textTheme.displaySmall!.monto)),
                if (m.objetivo > 0)
                  Text(
                    '${_porciento(m)} de ${dinero(m.objetivo)}',
                    textAlign: TextAlign.center,
                    style: t.textTheme.titleMedium!.copyWith(color: color),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(36, 8, 36, 14),
                  child: Text(m.activa ? consejo(m) : 'Meta cumplida. Este dinero ya está libre.', textAlign: TextAlign.center, style: t.textTheme.bodyLarge),
                ),
                if (m.activa && m.completa)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(margen, 0, margen, 14),
                    child: FilledButton.icon(onPressed: () => preguntarFin(m), icon: const Icon(Iconos.fin), label: const Text('Usar este dinero')),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: margen),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (final (i, n, f) in [
                      if (m.activa) (Iconos.apartar, 'Apartar', (BuildContext _) => mover(app, m)),
                      if (m.activa && m.lleva > 0) (Iconos.sacar, 'Sacar', (BuildContext _) => mover(app, m, sacar: true)),
                      if (m.activa) (Iconos.fin, 'Terminar', (BuildContext _) => preguntarFin(m))
                      else (Iconos.actualizar, 'Retomar', (BuildContext _) => app.hacer(() => Nativo.terminarMeta(m.id, false))),
                      (Iconos.editar, 'Editar', (BuildContext x) => editar(x, m)),
                    ])
                      Flexible(child: SizedBox(width: 92, child: Opcion(i, n, color: color, sobre: sobreDe(color), alTocar: f))),
                  ]),
                ),
                if (m.limite.isNotEmpty)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                    leading: IconoCirculo(Iconos.calendario, color: color),
                    title: Text(diaBonito(m.limite)),
                    subtitle: Text(m.completa || m.cuota(DateTime.now()) == 0 ? 'Fecha deseada' : 'Son ${dinero(m.cuota(DateTime.now()))} al mes'),
                  ),
                if (donde.isNotEmpty) ...[
                  const Seccion('Dónde está'),
                  for (final c in donde)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                      leading: IconoCirculo(tiposCuenta[c.tipo]?.$2 ?? Iconos.tarjeta, color: colorMeta(context, c.color)),
                      title: Text(c.nombre),
                      trailing: Text(dinero(m.en(c.id)), style: t.textTheme.titleMedium!.monto),
                    ),
                ],
                if (m.aportes.isNotEmpty) ...[
                  const Seccion('Historial'),
                  ListaViva(children: [for (final a in m.aportes.take(60)) _aporte(e, m, a)]),
                ],
              ]),
              Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Lluvia(fiesta, Tonos.de(context).ahorro)))),
            ]),
          );
        },
      );

  Widget _aporte(Estado e, Meta m, Aporte a) {
    final t = Theme.of(context), entra = a.centavos > 0, color = entra ? t.colorScheme.primary : Tonos.de(context).gastoTexto;
    final cuenta = e.cuentas.where((c) => c.id == a.cuenta).firstOrNull;
    return Deslizable(
      key: ValueKey(a.id),
      derecha: Gesto(
        Iconos.borrar, 'Quitar', Tonos.de(context).gastoTexto,
        confirma: () => confirmar(
          context, titulo: '¿Quitar este registro?',
          detalle: '${entra ? 'Apartaste' : 'Sacaste'} ${dinero(a.centavos.abs())}, ${diaBonito(a.fecha).toLowerCase()}. El dinero de tu tarjeta no cambia.', accion: 'Quitar',
        ),
        hacer: (_) => app.hacer(() => Nativo.quitarAporte(a.id), const Hecho('Se quitó', null, Tono.borrado)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: margen),
        leading: IconoCirculo(entra ? Iconos.entro : Iconos.salio, color: color),
        title: Text('${entra ? 'Apartaste de' : 'Sacaste a'} ${cuenta?.nombre ?? 'una tarjeta'}'),
        subtitle: Text(diaBonito(a.fecha)),
        trailing: Text('${entra ? '+' : '−'}${dinero(a.centavos.abs())}', style: t.textTheme.titleMedium!.monto.copyWith(color: color)),
      ),
    );
  }
}

/// Apartar o sacar dinero de una meta.
Future<void> mover(PrincipalState app, Meta m, {bool sacar = false, String? cuenta, int? centavos}) async {
  final h = await showModalBottomSheet<Hecho>(
    context: app.context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => _Mover(app.estado.value!, m, sacar: sacar, cuenta: cuenta, centavos: centavos),
  );
  if (h == null) return;
  await app.cargar();
  app.decir(h);
}

class _Mover extends StatefulWidget {
  final Estado e;
  final Meta m;
  final bool sacar;
  final String? cuenta;
  final int? centavos;
  const _Mover(this.e, this.m, {required this.sacar, this.cuenta, this.centavos});

  @override
  State<_Mover> createState() => _MoverState();
}

class _MoverState extends State<_Mover> {
  late final monto = TextEditingController(text: widget.centavos == null ? '' : escrito(widget.centavos!));
  String? falla;

  /// Cada tarjeta con lo que se puede mover, en vez de su saldo.
  late final cuentas = [
    for (final c in widget.e.cuentas)
      if (widget.sacar ? widget.m.en(c.id) > 0 : c.tipo != 'credito' && widget.e.libreEn(c) > 0)
        Cuenta(id: c.id, nombre: c.nombre, tipo: c.tipo, color: c.color, diseno: c.diseno, centavos: widget.sacar ? widget.m.en(c.id) : widget.e.libreEn(c)),
  ];
  late String cuenta = widget.cuenta ?? cuentas.firstOrNull?.id ?? '';

  @override
  void dispose() {
    monto.dispose();
    super.dispose();
  }

  Cuenta get suya => cuentas.firstWhere((c) => c.id == cuenta);

  Future<void> hacer(int n) async {
    final m = widget.m;
    try {
      final id = await Nativo.apartar(m.id, cuenta, widget.sacar ? -n : n);
      HapticFeedback.mediumImpact();
      if (mounted) {
        Navigator.pop(context, Hecho(
          widget.sacar ? 'Sacaste ${pesos(n)} de ${m.nombre}' : 'Apartaste ${pesos(n)} para ${m.nombre}', id == null ? null : () => Nativo.quitarAporte(id),
        ));
      }
    } on PlatformException catch (x) {
      if (mounted) setState(() => falla = x.message ?? 'No se pudo');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), m = widget.m, suave = t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant);
    if (cuentas.isEmpty) {
      return const SafeArea(
        child: Vacio(
          icono: Iconos.tarjetas,
          titulo: 'No hay dinero libre para apartar',
          detalle: 'Pon cuánto tienes en tu efectivo o en una tarjeta, en Cartera. De ahí sale lo que apartes; las de crédito no cuentan.',
        ),
      );
    }
    final n = centavosDe(monto.text), tope = suya.centavos;
    final toca = widget.sacar ? 0 : m.tocaEsteMes(DateTime.now());
    // Montos que tienen sentido para esta meta, sin repetir y sin pasarse de lo que hay.
    final ideas = <int, String>{
      if (!widget.sacar && toca > 0 && toca <= tope) toca: 'Lo de este mes',
      if (!widget.sacar && m.objetivo > 0 && m.falta > 0 && m.falta <= tope) m.falta: 'Lo que falta',
      if (!widget.sacar) for (final x in const [10000, 20000, 50000]) if (x <= tope && (m.objetivo == 0 || x < m.falta)) x: pesos(x),
      if (widget.sacar) tope: 'Todo',
    };
    final pasado = n != null && n > tope;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.only(bottom: 12 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 0, margen, 4),
            child: Text(widget.sacar ? 'Sacar de ${m.nombre}' : 'Apartar para ${m.nombre}', style: t.textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 0, margen, 14),
            child: Text(
              widget.sacar ? 'Vuelve a estar libre en tu tarjeta. ¿De cuál?' : 'No se mueve de tu tarjeta: solo se separa. Esto es lo que tienes libre en cada una.',
              style: suave,
            ),
          ),
          EligeTarjeta(cuentas: cuentas, elegida: cuenta, opcional: false, alElegir: (x) => setState(() { cuenta = x; falla = null; })),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
              TextField(
                key: const Key('apartar'),
                controller: monto,
                autofocus: widget.centavos == null,
                onChanged: (_) => setState(() => falla = null),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                style: t.textTheme.headlineMedium,
                decoration: InputDecoration(
                  prefixText: r'$ ', labelText: '¿Cuánto?',
                  errorText: falla ?? (pasado ? 'Ahí solo hay ${pesos(tope)}${widget.sacar ? ' de esta meta' : ' libres'}' : null),
                ),
              ),
              if (ideas.isNotEmpty)
                Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final MapEntry(key: x, value: nombre) in ideas.entries)
                    ActionChip(
                      label: Text(nombre == pesos(x) ? nombre : '$nombre: ${pesos(x)}'),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setState(() { monto.text = escrito(x); falla = null; });
                      },
                    ),
                ]),
              FilledButton(
                key: const Key('mover meta'),
                onPressed: n == null || pasado ? null : () => hacer(n),
                child: Text(n == null ? 'Escribe un monto' : '${widget.sacar ? 'Sacar' : 'Apartar'} ${pesos(n)}'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

const _ideas = [
  ('Emergencias', 'umbrella', 'verde'), ('Viaje', 'airplane', 'azul'), ('Celular', 'device-mobile', 'grafito'),
  ('Fiesta', 'confetti', 'morado'), ('Casa', 'house-line', 'terracota'), ('Escuela', 'graduation-cap', 'vino'),
];

/// Crear o editar una meta, viéndola cambiar mientras se escribe.
class FormaMeta extends StatefulWidget {
  final Meta? meta;
  const FormaMeta({super.key, this.meta});

  @override
  State<FormaMeta> createState() => _FormaMetaState();
}

class _FormaMetaState extends State<FormaMeta> {
  late final antes = widget.meta;
  late final nombre = TextEditingController(text: antes?.nombre);
  late final objetivo = TextEditingController(text: (antes?.objetivo ?? 0) == 0 ? '' : escrito(antes!.objetivo));
  late String icono = antes?.icono ?? 'piggy-bank', color = antes?.color ?? 'mostaza', limite = antes?.limite ?? '';
  bool guardando = false;

  @override
  void dispose() {
    nombre.dispose();
    objetivo.dispose();
    super.dispose();
  }

  /// 0 si se deja vacío; null si lo escrito no es un monto.
  int? get centavos => objetivo.text.trim().isEmpty ? 0 : centavosDe(objetivo.text);

  Meta get actual => Meta(
        id: antes?.id ?? '', nombre: nombre.text.trim(), icono: icono, color: color, objetivo: centavos ?? 0, limite: limite, aportes: antes?.aportes ?? const [],
      );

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
      context, titulo: '¿Eliminar ${antes!.nombre}?',
      detalle: antes!.lleva > 0 && antes!.activa ? 'Los ${dinero(antes!.lleva)} apartados quedan libres en tus tarjetas. No se puede deshacer.' : 'Se borra también su historial. No se puede deshacer.',
      accion: 'Eliminar meta',
    );
    if (si && mounted) await hacer(() => Nativo.quitarMeta(antes!.id), Hecho('Se eliminó ${antes!.nombre}', null, Tono.borrado));
  }

  Future<void> elegirFecha() async {
    final hoy = DateTime.now(), ya = DateTime.tryParse(limite);
    final d = await showDatePicker(
      context: context,
      initialDate: ya != null && ya.isAfter(hoy) ? ya : DateTime(hoy.year, hoy.month + 6, hoy.day),
      firstDate: hoy,
      lastDate: DateTime(hoy.year + 30),
      helpText: '¿Para cuándo la quieres?',
      switchToInputEntryModeIcon: const Icon(Iconos.editar),
      switchToCalendarEntryModeIcon: const Icon(Iconos.calendario),
    );
    if (d != null && mounted) setState(() => limite = iso(d));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tinta = colorMeta(context, color), vacio = nombre.text.trim().isEmpty, m = actual;
    return Scaffold(
      appBar: AppBar(
        title: Text(antes == null ? 'Nueva meta' : 'Editar meta'),
        actions: [
          if (antes != null) IconButton(onPressed: guardando ? null : quitar, icon: const Icon(Iconos.borrar), tooltip: 'Eliminar meta'),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(margen, 4, margen, 16), children: [
              const SizedBox(height: 14),
              Center(child: ExcludeSemantics(child: Bolsillo(nivel: antes == null ? .5 : m.nivel, color: color, icono: icono, tam: 104))),
              const SizedBox(height: 14),
              if (antes == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                    for (final (n, i, c) in _ideas)
                      ActionChip(
                        avatar: Icon(Iconos.de(i), size: 18, color: colorMeta(context, c)),
                        label: Text(n),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() { nombre.text = n; icono = i; color = c; });
                        },
                      ),
                  ]),
                ),
              TextField(
                key: const Key('nombre meta'),
                controller: nombre,
                onChanged: (_) => setState(() {}),
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: '¿Para qué ahorras?', counterText: ''),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('objetivo'),
                controller: objetivo,
                onChanged: (_) => setState(() {}),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                style: t.textTheme.titleLarge!.monto,
                decoration: InputDecoration(
                  prefixText: r'$ ', labelText: '¿Cuánto necesitas? (opcional)',
                  errorText: centavos == null ? 'Escribe un monto, por ejemplo 8000' : null,
                ),
              ),
              ListTile(
                contentPadding: const EdgeInsets.only(left: 4),
                leading: Icon(Iconos.calendario, color: tinta),
                title: Text(limite.isEmpty ? 'Sin fecha' : diaBonito(limite)),
                subtitle: Text(limite.isEmpty ? 'Ponle una y te digo cuánto apartar' : 'Fecha deseada'),
                trailing: limite.isEmpty
                    ? const Padding(padding: EdgeInsets.only(right: 12), child: Icon(Iconos.derecha, size: 18))
                    : IconButton(onPressed: () => setState(() => limite = ''), icon: const Icon(Iconos.cerrar), tooltip: 'Quitar fecha'),
                onTap: elegirFecha,
              ),
              Funde(
                de: m.objetivo > 0 && limite.isNotEmpty && !m.completa,
                child: m.objetivo > 0 && limite.isNotEmpty && !m.completa
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: tinta.withValues(alpha: .13), borderRadius: BorderRadius.circular(14)),
                        child: Text('Son ${dinero(m.cuota(DateTime.now()))} al mes.', style: t.textTheme.titleMedium),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 14),
              Text('Color', style: t.textTheme.titleMedium),
              EligeColor(elegido: color, alElegir: (k) => setState(() => color = k)),
              EligeIcono(elegido: icono, color: tinta, alElegir: (k) => setState(() => icono = k)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
            child: FilledButton(
              key: const Key('guardar meta'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
              onPressed: vacio || centavos == null || guardando
                  ? null
                  : () => hacer(() => Nativo.guardarMeta(m), Hecho(antes == null ? '${m.nombre}: a juntar' : '${m.nombre}: guardada')),
              child: Text(vacio ? 'Escribe para qué es' : 'Guardar ${m.nombre}', maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ]),
      ),
    );
  }
}

/// El bolsillo del logo, lleno hasta [nivel] (de 0 a 1). Cuando sube, cae una moneda y el dinero se mece hasta quedar quieto.
class Bolsillo extends StatefulWidget {
  final double nivel, tam;
  final String color, icono;
  const Bolsillo({super.key, required this.nivel, required this.color, required this.icono, required this.tam});

  @override
  State<Bolsillo> createState() => _BolsilloState();
}

class _BolsilloState extends State<Bolsillo> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  double _de = 0;
  bool _moneda = false, _listo = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_listo) return;
    _listo = true;
    quieto(context) ? a.value = 1 : a.forward();
  }

  @override
  void didUpdateWidget(Bolsillo o) {
    super.didUpdateWidget(o);
    if (o.nivel == widget.nivel) return;
    _de = _en(a.value, o.nivel);
    _moneda = widget.nivel > o.nivel;
    a.duration = Duration(milliseconds: _moneda ? 1500 : 900);
    quieto(context) ? a.value = 1 : a.forward(from: 0);
  }

  /// La moneda tarda este tramo en caer; hasta entonces no sube nada.
  double get _cae => _moneda ? .3 : 0;
  double _en(double v, double a) => _de + (a - _de) * Curves.easeOutCubic.transform(tramo(v, _cae, .85));

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = colorMeta(context, widget.color);
    return Semantics(
      label: widget.nivel >= 1 ? 'Lleno' : 'Va al ${(widget.nivel * 100).floor()} por ciento',
      child: TweenAnimationBuilder(
        tween: ColorTween(end: color),
        duration: dura(context, media),
        builder: (_, tinta, _) => AnimatedBuilder(
          animation: a,
          builder: (_, _) => CustomPaint(
            size: Size(widget.tam, widget.tam * 1.06),
            painter: _PintorBolsillo(
              nivel: _en(a.value, widget.nivel),
              ola: (1 - tramo(a.value, _cae, 1)) * (a.value >= _cae ? 1 : 0),
              fase: a.value * 14,
              cae: _moneda && a.value < _cae ? a.value / _cae : null,
              color: tinta!, moneda: Tonos.de(context).ahorro, icono: Iconos.de(widget.icono),
            ),
          ),
        ),
      ),
    );
  }
}

class _PintorBolsillo extends CustomPainter {
  final double nivel, ola, fase;
  final double? cae;
  final Color color, moneda;
  final IconData icono;
  _PintorBolsillo({required this.nivel, required this.ola, required this.fase, required this.cae, required this.color, required this.moneda, required this.icono});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    // Boca ancha, lados rectos y fondo redondo, como el del logo.
    final forma = Path()
      ..moveTo(w * .1, 0)
      ..lineTo(w * .9, 0)
      ..quadraticBezierTo(w, 0, w, h * .1)
      ..lineTo(w, h * .55)
      ..cubicTo(w, h * .86, w * .78, h, w * .5, h)
      ..cubicTo(w * .22, h, 0, h * .86, 0, h * .55)
      ..lineTo(0, h * .1)
      ..quadraticBezierTo(0, 0, w * .1, 0)
      ..close();

    if (cae case final c?) {
      final r = w * .11, y = -h * .12 + (h * (1 - nivel * .92) + h * .12) * Curves.easeIn.transform(c);
      final giro = math.cos(c * math.pi * 3).abs().clamp(.18, 1.0);
      canvas.drawOval(Rect.fromCenter(center: Offset(w / 2, y), width: 2 * r * giro, height: 2 * r), Paint()..color = moneda);
    }
    canvas.drawPath(forma, Paint()..color = color.withValues(alpha: .2));

    final n = nivel.clamp(0.0, 1.0), y = h * (1 - n * .92), alto = w * .05 * ola;
    final dinero = Path()..moveTo(0, h);
    if (n >= 1 && ola == 0) {
      dinero.addRect(Offset.zero & s);
    } else {
      for (var i = 0; i <= 24; i++) {
        final x = w * i / 24;
        dinero.lineTo(x, y + math.sin(i / 24 * math.pi * 2.4 + fase) * alto);
      }
      dinero
        ..lineTo(w, h)
        ..close();
    }
    canvas
      ..save()
      ..clipPath(forma);
    if (n > 0) canvas.drawPath(dinero, Paint()..color = color);
    // Costura.
    final hilo = Paint()
      ..color = (n > .9 ? sobreDe(color) : color).withValues(alpha: .45)
      ..strokeWidth = math.max(1, w * .014)
      ..strokeCap = StrokeCap.round;
    final paso = w * .075;
    for (var x = w * .1; x < w * .88; x += paso) {
      canvas.drawLine(Offset(x, h * .11), Offset(x + paso * .5, h * .11), hilo);
    }
    canvas.restore();

    // El icono cambia de color justo donde llega el dinero.
    void dibujar(Color c) {
      final p = TextPainter(
        text: TextSpan(text: String.fromCharCode(icono.codePoint), style: TextStyle(fontFamily: icono.fontFamily, fontSize: w * .4, color: c, height: 1)),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, Offset((w - p.width) / 2, h * .53 - p.height / 2));
      p.dispose();
    }

    dibujar(color);
    if (n > 0) {
      canvas
        ..save()
        ..clipPath(dinero);
      dibujar(sobreDe(color));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PintorBolsillo o) =>
      o.nivel != nivel || o.ola != ola || o.fase != fase || o.cae != cae || o.color != color || o.moneda != moneda || o.icono != icono;
}

/// Monedas que caen al completar una meta.
class _Lluvia extends CustomPainter {
  final Animation<double> a;
  final Color color;
  _Lluvia(this.a, this.color) : super(repaint: a);

  @override
  void paint(Canvas canvas, Size s) {
    if (a.value == 0 || a.value == 1) return;
    final z = math.Random(7), borde = Color.lerp(color, Colors.black, .22)!;
    for (var i = 0; i < 34; i++) {
      final x = z.nextDouble() * s.width, espera = z.nextDouble() * .4, r = 7 + z.nextDouble() * 8, giros = 2 + z.nextInt(4), lado = z.nextDouble() - .5;
      final t = ((a.value - espera) / .6).clamp(0.0, 1.0);
      if (t == 0 || t == 1) continue;
      final centro = Offset(x + lado * 60 * t, -20 + (s.height + 40) * (t * t * .55 + t * .45));
      final ancho = math.max(.15, math.cos(t * math.pi * giros).abs());
      final m = Rect.fromCenter(center: centro, width: 2 * r * ancho, height: 2 * r);
      canvas
        ..drawOval(m, Paint()..color = color)
        ..drawOval(
          m.deflate(r * .28 * ancho),
          Paint()
            ..color = borde
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
    }
  }

  @override
  bool shouldRepaint(_Lluvia o) => o.color != color;
}
