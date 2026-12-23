import 'package:flutter/material.dart';

import 'datos.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'resumen.dart';
import 'tema.dart';
import 'vista.dart';

enum Tipo { todo, gastos, entro }

/// Todo lo anotado, por día, con búsqueda y filtros.
class SeccionMovimientos extends StatefulWidget {
  final PrincipalState app;
  final Estado e;
  const SeccionMovimientos(this.app, this.e, {super.key});

  @override
  State<SeccionMovimientos> createState() => _SeccionMovimientosState();
}

class _SeccionMovimientosState extends State<SeccionMovimientos> {
  final buscar = TextEditingController();
  Tipo tipo = Tipo.todo;
  String? categoria;

  Estado get e => widget.e;
  bool get filtrado => tipo != Tipo.todo || categoria != null || buscar.text.trim().isNotEmpty;

  @override
  void dispose() {
    buscar.dispose();
    super.dispose();
  }

  void limpiar() => setState(() {
        buscar.clear();
        tipo = Tipo.todo;
        categoria = null;
      });

  Future<void> elegirCategoria() async {
    final usadas = {for (final m in e.movimientos) m.categoria}.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final c = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .6,
        maxChildSize: .9,
        builder: (_, s) => ListView(controller: s, children: [
          for (final n in usadas)
            ListTile(
              leading: Icon(Iconos.de(e.iconos[n])),
              title: Text(n.isEmpty ? 'Sin categoría' : n),
              trailing: n == categoria ? const Icon(Iconos.listo) : null,
              onTap: () => Navigator.pop(c, n),
            ),
        ]),
      ),
    );
    if (c != null && mounted) setState(() => categoria = c);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final l = [
      for (final m in e.movimientos)
        if ((tipo == Tipo.todo || m.ingreso == (tipo == Tipo.entro)) &&
            (categoria == null || m.categoria == categoria) &&
            coincide(m, buscar.text))
          m,
    ];
    int suma(bool ingreso) => l.where((m) => m.ingreso == ingreso).fold(0, (a, m) => a + m.centavos);
    // Una sola lista de encabezados y filas, para dibujar solo lo que se ve.
    final filas = <Object>[];
    String? dia;
    for (final m in l) {
      if (m.fecha != dia) filas.add(dia = m.fecha);
      filas.add(m);
    }
    final gastoDia = <String, int>{};
    for (final m in l) {
      if (!m.ingreso) gastoDia.update(m.fecha, (v) => v + m.centavos, ifAbsent: () => m.centavos);
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Movimientos'), titleSpacing: margen),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(margen, 4, margen, 8),
          child: TextField(
            controller: buscar,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Concepto, monto o categoría',
              prefixIcon: const Icon(Iconos.buscar),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              suffixIcon: buscar.text.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Iconos.cerrar), tooltip: 'Borrar búsqueda', onPressed: () => setState(buscar.clear)),
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: margen),
          child: Row(spacing: 8, children: [
            for (final (x, n) in const [(Tipo.todo, 'Todo'), (Tipo.gastos, 'Gastos'), (Tipo.entro, 'Entró')])
              ChoiceChip(label: Text(n), selected: tipo == x, showCheckmark: false, onSelected: (_) => setState(() => tipo = x)),
            InputChip(
              avatar: Icon(categoria == null ? Iconos.filtro : Iconos.de(e.iconos[categoria]), size: 18, color: t.colorScheme.primary),
              label: Text(categoria == null ? 'Categoría' : categoria!.isEmpty ? 'Sin categoría' : categoria!),
              selected: categoria != null,
              showCheckmark: false,
              onPressed: elegirCategoria,
              deleteIcon: const Icon(Iconos.cerrar, size: 18),
              deleteButtonTooltipMessage: 'Quitar filtro',
              onDeleted: categoria == null ? null : () => setState(() => categoria = null),
            ),
          ]),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: l.isEmpty
              ? SingleChildScrollView(
                  child: filtrado
                      ? Vacio(
                          icono: Iconos.buscar,
                          titulo: 'Nada coincide',
                          detalle: 'Prueba con otra palabra o quita los filtros.',
                          acciones: [OutlinedButton(onPressed: limpiar, child: const Text('Quitar filtros'))],
                        )
                      : Vacio(
                          icono: Iconos.movimientos,
                          titulo: 'Todavía no hay movimientos',
                          detalle: 'Lo que anotes o apruebes aparece aquí, ordenado por día.',
                          acciones: [
                            OutlinedButton.icon(
                                onPressed: widget.app.importar, icon: const Icon(Iconos.excel), label: const Text('Traer mi hoja')),
                          ],
                        ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: filas.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      if (!filtrado) return const SizedBox();
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(margen, 8, margen, 0),
                        child: Text(
                          [
                            l.length == 1 ? '1 movimiento' : '${l.length} movimientos',
                            if (suma(false) > 0) 'gastado ${dinero(suma(false))}',
                            if (suma(true) > 0) 'entró ${dinero(suma(true))}',
                          ].join(', '),
                          style: t.textTheme.bodyMedium!.grosor(600),
                        ),
                      );
                    }
                    final f = filas[i - 1];
                    if (f is Mov) return FilaMov(e, f, alTocar: () => widget.app.anotar(mov: f));
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(margen, 18, margen, 2),
                      child: Row(children: [
                        Expanded(child: Text(diaBonito(f as String), style: t.textTheme.labelLarge)),
                        if (gastoDia[f] case final g?) Text('−${dinero(g)}', style: t.textTheme.bodySmall!.monto),
                      ]),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
