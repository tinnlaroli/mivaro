import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos.dart';
import 'graficas.dart';
import 'iconos.dart';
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
  static const _plazos = {30: '30 días', 90: '3 meses', 365: '1 año'};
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
              title: Text('MiVaro', style: TextStyle(color: tonos.enPanel)),
              systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
              actions: [
                IconButton(
                  onPressed: () => montosOcultos.value = !montosOcultos.value,
                  icon: Icon(montosOcultos.value ? Iconos.ocultar : Iconos.ver),
                  tooltip: montosOcultos.value ? 'Mostrar montos' : 'Ocultar montos',
                ),
                IconButton(onPressed: app.abrirAjustes, icon: const Icon(Iconos.ajustes), tooltip: 'Ajustes'),
                const SizedBox(width: 6),
              ],
            ),
            SliverList.list(children: [
              _panel(tonos, hoy, sinNada),
              if (!e.detecta) _preparar(),
              if (vales.isNotEmpty) ...[
                Seccion(e.pendientes.length == 1 ? '1 por aprobar' : '${e.pendientes.length} por aprobar'),
                for (final d in vales)
                  Vale(
                    key: ValueKey(d.id),
                    e: e,
                    d: d,
                    alRegistrar: d.dolares ? null : () => app.hacer(() => Nativo.aprobar(d.id), Hecho('Registrado: ${dinero(d.centavos)}')),
                    alEditar: () => app.anotar(aviso: d),
                    alIgnorar: () => app.ignorar(d),
                  ),
                if (vales.length < e.pendientes.length)
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => todosLosVales = true),
                      child: Text('Ver los ${e.pendientes.length}'),
                    ),
                  ),
              ],
              if (e.sinLeer.isNotEmpty) _sinLeer(),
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
                Seccion(mesBonito(hoy, anio: false), accion: 'Ver el mes', alTocar: () => app.ir(2)),
                _mes(mes, hoy),
                if (gastos.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final g in gastos)
                    FilaGasto(
                      nombre: g.key,
                      icono: Iconos.de(e.iconos[g.key]),
                      gastado: g.value,
                      mayor: gastos.first.value,
                      limite: e.limites[g.key],
                      alTocar: () => app.abrirCategoria(g.key, mes.mes),
                    ),
                ],
                Seccion('Lo último', accion: 'Ver todo', alTocar: () => app.ir(1)),
                for (final m in e.movimientos.take(5)) FilaMov(e, m, conFecha: true, alTocar: () => app.anotar(mov: m)),
              ],
              const SizedBox(height: 96),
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
      Estado(porSubir: 1) => (Iconos.nubeSubir, '1 movimiento por subir a la hoja'),
      Estado(:final porSubir) when porSubir > 0 => (Iconos.nubeSubir, '$porSubir movimientos por subir a la hoja'),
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
              child: TweenAnimationBuilder(
                tween: IntTween(begin: e.saldo, end: e.saldo),
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                builder: (_, v, _) => Text(
                  dinero(v),
                  semanticsLabel: dinero(e.saldo),
                  style: t.displayMedium!.copyWith(color: c.enPanel, height: 1.15),
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(children: [
              Icon(icono, size: 16, color: c.enPanelSuave),
              const SizedBox(width: 6),
              Expanded(child: Text(texto, style: t.bodySmall!.copyWith(color: c.enPanelSuave))),
            ]),
          ]),
        ),
        if (!sinNada) ...[
          const SizedBox(height: 12),
          LineaSaldo(puntos: saldos(e.movimientos, fin.subtract(Duration(days: plazo, hours: -12)).soloDia, fin)),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(children: [
              for (final MapEntry(key: dias, value: nombre) in _plazos.entries)
                Expanded(
                  child: Semantics(
                    selected: plazo == dias,
                    child: TextButton(
                      onPressed: () => setState(() => plazo = dias),
                      style: TextButton.styleFrom(
                        foregroundColor: plazo == dias ? c.enPanel : c.enPanelSuave,
                        backgroundColor: plazo == dias ? c.enPanel.withValues(alpha: .14) : null,
                      ),
                      child: Text(nombre),
                    ),
                  ),
                ),
            ]),
          ),
        ],
      ]),
    );
  }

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
            FittedBox(child: Text(dinero(monto), style: t.textTheme.headlineMedium)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: margen),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          dato('Gastado', mes.gastado, Iconos.salio, tonos.gastoTexto),
          const SizedBox(width: 16),
          dato('Entró', mes.entro, Iconos.entro, t.colorScheme.primary),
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
