import 'package:flutter/material.dart';

import 'animar.dart';
import 'datos.dart';
import 'graficas.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'resumen.dart';
import 'tema.dart';
import 'vista.dart';

/// La cuenta completa de un mes y en qué se fue el dinero.
class SeccionMes extends StatefulWidget {
  final PrincipalState app;
  final Estado e;
  const SeccionMes(this.app, this.e, {super.key});

  @override
  State<SeccionMes> createState() => _SeccionMesState();
}

class _SeccionMesState extends State<SeccionMes> {
  DateTime mes = primero(DateTime.now());
  bool porGrupo = false;
  int? dia;

  /// Hacia dónde se movió el mes: 1 adelante, -1 atrás.
  int lado = 1;

  Estado get e => widget.e;

  void elegir(DateTime m) => setState(() {
        lado = m.isBefore(mes) ? -1 : 1;
        mes = m;
        dia = null;
      });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context);
    final hoy = primero(DateTime.now());
    // Los movimientos vienen del más nuevo al más viejo.
    final ultimo = e.movimientos.isEmpty ? hoy : [hoy, mesDe(e.movimientos.first.fecha)].reduce((a, b) => a.isAfter(b) ? a : b);
    final r = ResumenMes(e.movimientos, mes, flujos: e.flujos);
    final gastos = r.gastos(porGrupo: porGrupo);
    final fin = [ultimo, DateTime(mes.year, mes.month + 2)].reduce((a, b) => a.isBefore(b) ? a : b);
    final seis = [for (final m in mesesHasta(fin, mesesQueCaben(context))) ResumenMes(e.movimientos, m)];
    final hayGrupos = r.movimientos.any((m) => !m.ingreso && m.grupo.isNotEmpty);
    String nombre(String s) => s.isNotEmpty ? s : porGrupo ? 'Sin grupo' : 'Sin categoría';
    IconData icono(String s) => Iconos.de((porGrupo ? e.iconosGrupo : e.iconos)[s]);
    void abrir(BuildContext c, String s, [Color? color]) => widget.app.abrirCategoria(s, mes, esGrupo: porGrupo, desde: c, color: color);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        titleSpacing: margen,
        title: Desliza(de: mes, lado: lado, child: Text(mesBonito(mes))),
        actions: [
          IconButton(
            onPressed: () => elegir(DateTime(mes.year, mes.month - 1)),
            icon: const Icon(Iconos.izquierda),
            tooltip: 'Mes anterior',
          ),
          IconButton(
            onPressed: mes.isBefore(ultimo) ? () => elegir(DateTime(mes.year, mes.month + 1)) : null,
            icon: const Icon(Iconos.derecha),
            tooltip: 'Mes siguiente',
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(padding: EdgeInsets.only(bottom: 84 + MediaQuery.paddingOf(context).bottom), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(margen, 4, margen, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Leyenda({'Ingresos': t.colorScheme.primary, 'Egresos': tonos.gasto}),
            const SizedBox(height: 4),
            Columnas(
              colores: [t.colorScheme.primary, tonos.gasto],
              elegida: seis.indexWhere((x) => x.mes == mes),
              alElegir: (i) => elegir(seis[i].mes),
              datos: [
                for (final x in seis)
                  Columna(
                    mesBonito(x.mes).substring(0, 3),
                    [x.entro, x.gastado],
                    '${mesBonito(x.mes)}: entró ${dinero(x.entro)}, gastado ${dinero(x.gastado)}',
                  ),
              ],
            ),
            const SizedBox(height: 18),
            _renglon('Empezó con', r.empezo),
            _renglon('Ingresos', r.entro, color: t.colorScheme.primary, signo: '+'),
            _renglon('Egresos', r.gastado, color: tonos.gastoTexto, signo: '−'),
            if (r.invertido != 0) _renglon(r.invertido > 0 ? 'Invertido' : 'De inversiones', r.invertido.abs(), signo: r.invertido > 0 ? '−' : '+'),
            Divider(color: t.colorScheme.onSurface, height: 14, thickness: 1.5),
            _renglon(mes == hoy ? 'Quedan' : 'Quedaron', r.quedo, fuerte: true),
          ]),
        ),
        if (gastos.isEmpty)
          const Vacio(icono: Iconos.mes, titulo: 'Sin gastos este mes', detalle: 'Cuando anotes alguno, aquí verás en qué se fue.')
        else ...[
          const Seccion('En qué se fue'),
          if (hayGrupos || porGrupo)
            Padding(
              padding: const EdgeInsets.fromLTRB(margen, 0, margen, 12),
              child: SegmentedButton<bool>(
                expandedInsets: EdgeInsets.zero,
                segments: const [
                  ButtonSegment(value: false, label: Text('Por categoría')),
                  ButtonSegment(value: true, label: Text('Por grupo')),
                ],
                selected: {porGrupo},
                onSelectionChanged: (s) => setState(() => porGrupo = s.first),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: margen),
            child: Mosaico(partes: gastos, icono: icono, nombre: nombre, alTocar: (c, s, color) => abrir(c, s, color)),
          ),
          const SizedBox(height: 10),
          for (final g in gastos)
            FilaGasto(
              key: ValueKey((porGrupo, g.key)),
              nombre: nombre(g.key),
              icono: icono(g.key),
              gastado: g.value,
              mayor: gastos.first.value,
              limite: porGrupo ? null : e.limites[g.key],
              alTocar: (c) => abrir(c, g.key),
            ),
          const Seccion('Día por día'),
          Padding(padding: const EdgeInsets.symmetric(horizontal: margen), child: _dias(r, t, tonos)),
          Funde(
            de: (mes, dia),
            child: Column(children: [
              if (dia case final d?)
                for (final m in r.movimientos.where((m) => !m.ingreso && int.parse(m.fecha.substring(8, 10)) == d + 1))
                  FilaMov(widget.app, e, m, key: ValueKey(m.id)),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _renglon(String s, int monto, {Color? color, String signo = '', bool fuerte = false}) {
    final t = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(s, style: fuerte ? t.titleMedium!.grosor(700) : t.bodyLarge)),
          const SizedBox(width: 12),
          Flexible(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(child: Cifra(monto, signo: signo, style: (fuerte ? t.headlineSmall! : t.titleMedium!).monto.copyWith(color: color))),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _dias(ResumenMes r, ThemeData t, Tonos tonos) {
    final dias = r.porDia, conGasto = dias.where((x) => x > 0).length;
    final mayor = dias.indexed.reduce((a, b) => b.$2 > a.$2 ? b : a);
    String fecha(int i) => '${i + 1} de ${meses[mes.month - 1]}';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        dia != null
            ? '${fecha(dia!)}: ${dinero(dias[dia!])}'
            : 'Gastaste en $conGasto ${conGasto == 1 ? 'día' : 'días'}. El más fuerte fue el ${fecha(mayor.$1)}, con ${dinero(mayor.$2)}.',
        style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 4),
      Columnas(
        alto: 128,
        cada: 7,
        colores: [tonos.gasto],
        elegida: dia,
        alElegir: (i) => setState(() => dia = dia == i ? null : i),
        datos: [for (final (i, v) in dias.indexed) Columna('${i + 1}', [v], '${fecha(i)}: ${dinero(v)}')],
      ),
    ]);
  }
}
