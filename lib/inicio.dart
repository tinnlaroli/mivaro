import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ajustes.dart';
import 'animar.dart';
import 'avisos.dart';
import 'carga.dart';
import 'datos.dart';
import 'fijos.dart';
import 'graficas.dart';
import 'iconos.dart';
import 'inversiones.dart';
import 'main.dart';
import 'piezas.dart';
import 'resumen.dart';
import 'tema.dart';
import 'vista.dart';

/// Cuánto queda, qué espera respuesta y cómo va el mes.
class SeccionInicio extends StatefulWidget {
  final PrincipalState app;
  final Estado e;
  const SeccionInicio(this.app, this.e, {super.key});

  @override
  State<SeccionInicio> createState() => _SeccionInicioState();
}

class _SeccionInicioState extends State<SeccionInicio> {
  int plazo = 30;
  bool todosLosVales = false;

  PrincipalState get app => widget.app;
  Estado get e => widget.e;

  @override
  Widget build(BuildContext context) {
    final tonos = Tonos.de(context), hoy = DateTime.now();
    final mes = ResumenMes(e.movimientos, hoy);
    final vales = todosLosVales ? e.pendientes : e.pendientes.take(3).toList();
    final gastos = mes.gastos().take(4).toList();
    final sinNada = e.movimientos.isEmpty;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: RefreshIndicator(
        onRefresh: () => app.hacer(() => Nativo.hacer('sincronizar')),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: tonos.panel,
              foregroundColor: tonos.enPanel,
              surfaceTintColor: Colors.transparent,
              titleSpacing: margen,
              // Al anotar algo cambia el saldo y las monedas saltan.
              title: LogoTitulo(color: tonos.enPanel, pulso: e.saldo),
              systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
              actions: [
                IconButton(
                  onPressed: () => montosOcultos.value = !montosOcultos.value,
                  icon: AnimatedSwitcher(
                    duration: dura(context, corta),
                    transitionBuilder: (w, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: w)),
                    child: Icon(montosOcultos.value ? Iconos.ocultar : Iconos.ver, key: ValueKey(montosOcultos.value)),
                  ),
                  tooltip: montosOcultos.value ? 'Mostrar montos' : 'Ocultar montos',
                ),
                IconButton(onPressed: app.abrirAjustes, icon: const Icon(Iconos.ajustes), tooltip: 'Ajustes'),
                const SizedBox(width: 6),
              ],
            ),
            SliverList.list(children: [
              _panel(tonos, hoy, sinNada),
              if (e.nueva case final v?) _version(v),
              if (!e.detecta) _preparar() else if (e.cortada) Reconectar(app),
              ListaViva(children: [
                if (vales.isNotEmpty) Seccion(e.pendientes.length == 1 ? '1 por aprobar' : '${e.pendientes.length} por aprobar', key: const ValueKey('por aprobar')),
                for (final d in vales)
                  Vale(
                    key: ValueKey(d.id),
                    e: e,
                    d: d,
                    alRegistrar: d.dolares ? null : () => app.hacer(() => Nativo.aprobar(d.id), Hecho('Registrado: ${dinero(d.centavos)}')),
                    alEditar: (c) => app.anotar(aviso: d, desde: c),
                    alIgnorar: () => app.ignorar(d),
                  ),
                if (vales.length < e.pendientes.length)
                  Center(
                    key: const ValueKey('ver todos'),
                    child: TextButton(
                      onPressed: () => setState(() => todosLosVales = true),
                      child: Text('Ver los ${e.pendientes.length}'),
                    ),
                  ),
              ]),
              if (e.sinLeer.isNotEmpty) _sinLeer(),
              ..._fijos(),
              if (sinNada)
                Vacio(
                  icono: Iconos.movimientos,
                  titulo: 'Aquí verás a dónde se va tu dinero',
                  detalle: 'Anota tu primer gasto, o trae los que ya tengas en una hoja de Excel o Google Sheets.',
                  acciones: [
                    OutlinedButton.icon(onPressed: app.importar, icon: const Icon(Iconos.excel), label: const Text('Traer mi hoja')),
                  ],
                )
              else ...[
                Seccion(mesBonito(hoy, anio: false), accion: 'Ver el mes', alTocar: () => app.ir(3)),
                _mes(mes, hoy),
                if (gastos.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ListaViva(children: [
                    for (final g in gastos)
                    FilaGasto(
                      key: ValueKey(g.key),
                      nombre: g.key,
                      icono: Iconos.de(e.iconos[g.key]),
                      gastado: g.value,
                      mayor: gastos.first.value,
                      limite: e.limites[g.key],
                      alTocar: (c) => app.abrirCategoria(g.key, mes.mes, desde: c),
                    ),
                  ]),
                ],
                if (e.verInversiones && e.inversiones.any((i) => i.cantidad > 0)) _inversiones(),
                Seccion('Lo último', accion: 'Ver todo', alTocar: () => app.ir(1)),
                ListaViva(children: [
                  for (final m in e.movimientos.take(5))
                    FilaMov(app, e, m, key: ValueKey(m.id), conFecha: true),
                ]),
              ],
              SizedBox(height: 84 + MediaQuery.paddingOf(context).bottom),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _panel(Tonos c, DateTime hoy, bool sinNada) {
    final t = Theme.of(context).textTheme;
    final (icono, texto) = switch (e) {
      Estado(conectado: false) => (Iconos.telefono, 'Guardado en el teléfono'),
      Estado(:final error) when error.isNotEmpty => (Iconos.nubeFalla, error),
      Estado(porSubir: 1) => (Iconos.nubeSubir, '1 cambio por subir a la hoja'),
      Estado(:final porSubir) when porSubir > 0 => (Iconos.nubeSubir, '$porSubir cambios por subir a la hoja'),
      _ => (Iconos.nubeLista, 'Al día con la hoja'),
    };
    final fin = DateTime(hoy.year, hoy.month, hoy.day);
    return Container(
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        // Tapa la rendija de medio pixel que queda con la barra superior.
        boxShadow: [BoxShadow(color: c.panel, offset: const Offset(0, -1))],
      ),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: margen),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Quedan', style: t.bodyLarge!.copyWith(color: c.enPanelSuave)),
            FittedBox(
              child: Cifra(e.saldo, style: t.displayMedium!.copyWith(color: c.enPanel, height: 1.15)),
            ),
            if (e.libre != e.saldo) _libre(c),
            const SizedBox(height: 2),
            Desliza(
              de: texto,
              child: Row(children: [
                Icon(icono, size: 16, color: c.enPanelSuave),
                const SizedBox(width: 6),
                Expanded(child: Text(texto, style: t.bodySmall!.copyWith(color: c.enPanelSuave))),
              ]),
            ),
          ]),
        ),
        if (!sinNada) ...[
          const SizedBox(height: 12),
          LineaSaldo(puntos: saldos(e.movimientos, fin.subtract(Duration(days: plazo, hours: -12)).soloDia, fin, flujos: e.flujos)),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Plazos(plazo: plazo, alElegir: (p) => setState(() => plazo = p)),
          ),
        ],
      ]),
    );
  }

  /// Lo que se puede gastar sin tocar las metas ni quedarse sin para los pagos. Al tocarlo dice de dónde sale.
  Widget _libre(Tonos c) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: _desglose,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text(
                e.libre < 0 ? 'Te faltan ${dinero(-e.libre)} para lo que viene' : 'Libres de verdad: ${dinero(e.libre)}',
                style: t.titleMedium!.copyWith(color: c.enPanel),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Iconos.derecha, size: 18, color: c.enPanelSuave),
          ]),
        ),
      ),
    );
  }

  void _desglose() {
    final t = Theme.of(context), i = e.proximoIngreso;
    Widget renglon(IconData icono, String nombre, String detalle, int monto, [VoidCallback? f]) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: margen),
          leading: IconoCirculo(icono),
          title: Text(nombre),
          subtitle: detalle.isEmpty ? null : Text(detalle),
          trailing: Text(dinero(monto), style: t.textTheme.titleMedium!.monto),
          onTap: f == null ? null : () { Navigator.pop(context); f(); },
        );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            renglon(Iconos.efectivo, 'Quedan', 'Todo lo que tienes', e.saldo),
            if (e.apartado > 0) renglon(Iconos.meta, 'Apartado en metas', 'Sigue en tus tarjetas', -e.apartado, () { app.cartera.value = 2; app.ir(2); }),
            if (e.porPagar > 0)
              renglon(
                Iconos.repetir, 'Pagos que vienen',
                i == null ? 'De los próximos 30 días' : 'Antes de tu ingreso, ${diaBonito(i).toLowerCase()}', -e.porPagar, app.abrirFijos,
              ),
            const Divider(indent: margen, endIndent: margen),
            renglon(Iconos.listo, 'Libres de verdad', '', e.libre),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
  }

  /// Los vencidos y los de esta semana. Sin ninguno, una invitación que se puede cerrar.
  List<Widget> _fijos() {
    if (!e.verFijos) return const [];
    if (e.fijos.isEmpty) {
      if (e.movimientos.length < 10) return const [];
      return [
        Padding(
          padding: const EdgeInsets.fromLTRB(margen, 18, margen, 0),
          child: Card(
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
              leading: Icon(Iconos.repetir, color: Theme.of(context).colorScheme.primary),
              title: const Text('¿Pagas renta, luz o internet?'),
              subtitle: const Text('Agrégalos: te aviso antes y ves cuánto te queda de verdad.'),
              trailing: IconButton(
                icon: const Icon(Iconos.cerrar), tooltip: 'No mostrar',
                onPressed: () => app.hacer(() => Nativo.verFijos(false), Hecho('Puedes activarlos en Ajustes', () => Nativo.verFijos(true), Tono.nota)),
              ),
              onTap: app.abrirFijos,
            ),
          ),
        ),
      ];
    }
    final h = DateTime.now(), hasta = iso(DateTime(h.year, h.month, h.day + 7));
    final pronto = [for (final x in e.vienen) if (x.$2.compareTo(hasta) <= 0) x].take(4);
    return [
      if (pronto.isNotEmpty) Seccion('Lo que viene', accion: 'Pagos fijos', alTocar: app.abrirFijos),
      ListaViva(children: [for (final (f, d) in pronto) FilaFijo(app, e, f, d, key: ValueKey('${f.id} $d'))]),
    ];
  }

  Widget _version(VersionNueva v) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 18, margen, 0),
        child: Card(
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
            leading: Icon(Iconos.actualizar, color: Theme.of(context).colorScheme.primary),
            title: Text('Ya salió MiVaro ${v.numero}'),
            subtitle: const Text('Mira qué trae y actualiza desde aquí.'),
            trailing: const Icon(Iconos.derecha),
            onTap: app.verVersion,
          ),
        ),
      );

  Widget _preparar() {
    final t = Theme.of(context);
    final listos = [e.numApps > 0, e.permisoAvisar, e.permisoLeer].where((x) => x).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(margen, 18, margen, 0),
      child: Card(
        color: t.colorScheme.secondaryContainer,
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
          leading: Icon(Iconos.aviso, color: t.colorScheme.onSecondaryContainer),
          title: const Text('Detecta tus gastos solos'),
          subtitle: Text(listos == 0 ? 'Lee los avisos de tu banco. Son 3 pasos.' : 'Llevas $listos de 3 pasos.'),
          trailing: const Icon(Iconos.derecha),
          onTap: app.abrirAjustes,
        ),
      ),
    );
  }

  Widget _mes(ResumenMes mes, DateTime hoy) {
    final t = Theme.of(context), tonos = Tonos.de(context);
    final antes = ResumenMes(e.movimientos, DateTime(hoy.year, hoy.month - 1));
    final igual = antes.gastadoHasta(hoy.day), dif = mes.gastado - igual;
    Widget dato(String nombre, int monto, IconData icono, Color color) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icono, size: 18, color: color),
              const SizedBox(width: 6),
              Flexible(child: Text(nombre, style: t.textTheme.bodyMedium)),
            ]),
            FittedBox(child: Cifra(monto, style: t.textTheme.headlineMedium)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: margen),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          dato('Egresos', mes.gastado, Iconos.salio, tonos.gastoTexto),
          const SizedBox(width: 16),
          dato('Ingresos', mes.entro, Iconos.entro, t.colorScheme.primary),
        ]),
        if (igual > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              dif == 0
                  ? 'Vas igual que en ${meses[antes.mes.month - 1]} a estas fechas.'
                  : 'Llevas ${dinero(dif.abs())} ${dif > 0 ? 'más' : 'menos'} de gasto que en ${meses[antes.mes.month - 1]} a estas fechas.',
              style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
            ),
          ),
      ]),
    );
  }

  /// Aparte y sin sumarse a lo que queda: no es dinero para gastar.
  Widget _inversiones() {
    final t = Theme.of(context), tengo = e.inversiones.where((i) => i.cantidad > 0);
    final valor = tengo.fold(0, (a, i) => a + i.valor), costo = tengo.fold(0, (a, i) => a + i.costo);
    return Padding(
      padding: const EdgeInsets.fromLTRB(margen, 14, margen, 0),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          leading: Icon(Iconos.accion, color: t.colorScheme.primary),
          title: const Text('Inversiones, aprox.'),
          subtitle: Text(resultado(valor, costo)),
          trailing: Text(dinero(valor), style: t.textTheme.titleMedium!.monto),
          onTap: () {
            app.cartera.value = 1;
            app.ir(2);
          },
        ),
      ),
    );
  }

  Widget _sinLeer() => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: margen),
          shape: const Border(),
          leading: const Icon(Iconos.falta),
          title: Text(e.sinLeer.length == 1 ? '1 aviso que no entendí' : '${e.sinLeer.length} avisos que no entendí'),
          subtitle: const Text('Traen un monto. Dime si fueron gastos.'),
          children: [
            for (final d in e.sinLeer)
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(margen, 0, 6, 0),
                title: Text(d.texto, maxLines: 4, overflow: TextOverflow.ellipsis),
                subtitle: Text('${d.app}, ${diaBonito(iso(d.momento)).toLowerCase()}'),
                onTap: () => app.anotar(aviso: d),
                trailing: IconButton(icon: const Icon(Iconos.cerrar), tooltip: 'Ignorar', onPressed: () => app.ignorar(d)),
              ),
          ],
        ),
      );
}

extension on DateTime {
  DateTime get soloDia => DateTime(year, month, day);
}
