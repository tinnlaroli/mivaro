import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'catalogos.dart';
import 'datos.dart';
import 'graficas.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'resumen.dart';
import 'tema.dart';
import 'vista.dart';

/// Una categoría o un grupo: cuánto va, cómo ha cambiado y su límite del mes.
class PantallaCategoria extends StatefulWidget {
  final PrincipalState app;
  final String nombre;
  final DateTime mes;
  final bool esGrupo;
  const PantallaCategoria(this.app, {super.key, required this.nombre, required this.mes, this.esGrupo = false});

  @override
  State<PantallaCategoria> createState() => _PantallaCategoriaState();
}

class _PantallaCategoriaState extends State<PantallaCategoria> {
  /// Cambia si se le pone otro desde aquí.
  late String nombre = widget.nombre;
  late DateTime mes = widget.mes;
  int lado = 1;

  Future<void> cambiarLimite(int? actual) async {
    final n = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _Limite(nombre: nombre, actual: actual),
    );
    if (n == null) return;
    await widget.app.hacer(() => Nativo.limite(nombre, n));
  }

  Future<void> editar(BuildContext desde, Estado e, Rubro r) async {
    final c = await abrirEnCirculo<Cambio>(
      context, desde, FormaRubro(estado: e, tipo: r.tipo, rubro: r), color: colorRubro(context, r.tipo), icono: Iconos.editar,
    );
    if (c == null || !mounted) return;
    if (c.nombre case final n?) {
      setState(() => nombre = n);
    } else {
      Navigator.pop(context);
    }
    await widget.app.cargar();
    widget.app.decir(c.hecho);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: widget.app.estado,
        builder: (context, estado, _) {
          final seis = mesesHasta(widget.mes, mesesQueCaben(context));
          final e = estado!, t = Theme.of(context), tonos = Tonos.de(context);
          final suyos = [for (final m in e.movimientos) if (!m.ingreso && (widget.esGrupo ? m.grupo : m.categoria) == nombre) m];
          final porMes = [for (final m in seis) ResumenMes(suyos, m)];
          final este = porMes.firstWhere((r) => r.mes == mes);
          final con = porMes.where((r) => r.gastado > 0).toList();
          final promedio = con.isEmpty ? 0 : con.fold(0, (a, r) => a + r.gastado) ~/ con.length;
          final limite = widget.esGrupo ? null : e.limites[nombre];
          final pasado = limite != null && este.gastado > limite;
          final rubro = e.rubros.where((r) => r.nombre == nombre && r.tipo == (widget.esGrupo ? 'grupo' : 'egreso')).firstOrNull;
          return Scaffold(
            appBar: AppBar(
              title: Text(nombre.isNotEmpty ? nombre : widget.esGrupo ? 'Sin grupo' : 'Sin categoría'),
              actions: [
                if (rubro != null)
                  Builder(
                    builder: (boton) => IconButton(onPressed: () => editar(boton, e, rubro), icon: const Icon(Iconos.editar), tooltip: 'Editar'),
                  ),
                const SizedBox(width: 6),
              ],
            ),
            body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 4, margen, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Desliza(de: mes, lado: lado, child: Text('Gastado en ${mesBonito(mes).toLowerCase()}', style: t.textTheme.bodyLarge)),
                  FittedBox(child: Cifra(este.gastado, style: t.textTheme.displayMedium)),
                  if (con.length > 1)
                    Text(
                      'Tu promedio es ${dinero(promedio)} al mes.',
                      style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant),
                    ),
                  const SizedBox(height: 14),
                  Columnas(
                    colores: [tonos.gasto],
                    raya: limite,
                    elegida: porMes.indexOf(este),
                    alElegir: (i) => setState(() {
                      lado = seis[i].isBefore(mes) ? -1 : 1;
                      mes = seis[i];
                    }),
                    datos: [
                      for (final r in porMes)
                        Columna(mesBonito(r.mes).substring(0, 3), [r.gastado], '${mesBonito(r.mes)}: ${dinero(r.gastado)}'),
                    ],
                  ),
                ]),
              ),
              if (!widget.esGrupo && nombre.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 16, margen, 0),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                      leading: Icon(Iconos.limite, color: pasado ? tonos.gastoTexto : t.colorScheme.primary),
                      title: Text(limite == null ? 'Poner un límite al mes' : 'Límite: ${dinero(limite)} al mes'),
                      subtitle: Text(
                        limite == null
                            ? 'Verás cuánto te queda en cada categoría.'
                            : pasado
                                ? 'Te pasaste por ${dinero(este.gastado - limite)}'
                                : 'Te quedan ${dinero(limite - este.gastado)}',
                        style: TextStyle(color: pasado ? tonos.gastoTexto : null),
                      ),
                      trailing: const Icon(Iconos.derecha),
                      onTap: () => cambiarLimite(limite),
                    ),
                  ),
                ),
              Seccion(este.movimientos.length == 1 ? '1 movimiento' : '${este.movimientos.length} movimientos'),
              Funde(
                de: mes,
                child: ListaViva(children: [
                  for (final m in este.movimientos)
                    FilaMov(widget.app, e, m, key: ValueKey(m.id), conFecha: true, conCategoria: widget.esGrupo),
                ]),
              ),
            ]),
          );
        },
      );
}

class _Limite extends StatefulWidget {
  final String nombre;
  final int? actual;
  const _Limite({required this.nombre, this.actual});

  @override
  State<_Limite> createState() => _LimiteState();
}

class _LimiteState extends State<_Limite> {
  late final monto = TextEditingController(text: switch (widget.actual) {
    null => '',
    final a => escrito(a),
  });

  @override
  void dispose() {
    monto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), n = centavosDe(monto.text);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(margen, 0, margen, 12 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Límite para ${widget.nombre}', style: t.textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            key: const Key('limite'),
            controller: monto,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
            style: t.textTheme.headlineMedium,
            decoration: const InputDecoration(prefixText: r'$ ', labelText: 'Lo más que quieres gastar al mes'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: n == null ? null : () => Navigator.pop(context, n),
            child: Text(n == null ? 'Escribe un monto' : 'Guardar límite de ${pesos(n)}'),
          ),
          if (widget.actual != null) TextButton(onPressed: () => Navigator.pop(context, 0), child: const Text('Quitar límite')),
        ]),
      ),
    );
  }
}
