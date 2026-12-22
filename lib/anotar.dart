import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos.dart';
import 'iconos.dart';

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
  final monto = TextEditingController(), concepto = TextEditingController(), notas = TextEditingController();
  bool ingreso = false, guardando = false, _grupoElegido = false;
  String? categoria;
  String grupo = '';
  DateTime fecha = DateTime.now();

  Estado get e => widget.estado;

  @override
  void initState() {
    super.initState();
    final m = widget.mov, d = widget.aviso;
    String escrito(int c) => c % 100 == 0 ? '${c ~/ 100}' : (c / 100).toStringAsFixed(2);
    if (m != null) {
      monto.text = escrito(m.centavos);
      concepto.text = m.concepto;
      notas.text = m.notas;
      ingreso = m.ingreso;
      categoria = m.categoria;
      grupo = m.grupo;
      _grupoElegido = true;
      fecha = DateTime.parse(m.fecha);
    } else if (d != null) {
      if (!d.dolares && d.centavos > 0) monto.text = escrito(d.centavos);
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
    monto.dispose();
    concepto.dispose();
    notas.dispose();
    super.dispose();
  }

  void elegir(String c) => setState(() {
        categoria = c;
        if (!_grupoElegido || ingreso) grupo = e.grupoDe[c] ?? '';
      });

  void decir(String s) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(s)));

  Future<void> guardar() async {
    final centavos = centavosDe(monto.text), c = categoria;
    if (centavos == null) return decir('Escribe un monto válido');
    if (c == null) return decir('Elige una categoría');
    setState(() => guardando = true);
    final m = Mov(
      id: widget.mov?.id ?? '',
      fecha: iso(fecha),
      concepto: concepto.text.trim().isEmpty ? c : concepto.text.trim(),
      categoria: c,
      ingreso: ingreso,
      centavos: centavos,
      notas: notas.text.trim(),
      grupo: grupo,
    );
    try {
      if (widget.aviso != null) {
        if (!await Nativo.aprobar(widget.aviso!.id, m)) {
          if (mounted) Navigator.pop(context, 'Ese movimiento ya estaba registrado');
          return;
        }
      } else {
        await Nativo.guardar(m);
      }
      if (mounted) Navigator.pop(context, 'Guardado: ${pesos(centavos)}');
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => guardando = false);
      decir(x.message ?? 'No se pudo guardar');
    }
  }

  Future<void> borrar() async {
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('¿Borrar este movimiento?'),
        content: Text(e.conectado ? 'También se borra de la hoja de Google.' : 'No se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar')),
        ],
      ),
    );
    if (si != true) return;
    await Nativo.borrar(widget.mov!.id);
    if (mounted) Navigator.pop(context, 'Borrado');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final lista = ingreso ? e.ingresos : e.egresos;
    final categorias = [...lista, if (categoria != null && !lista.contains(categoria)) categoria!];
    final hoy = DateTime.now(), ayer = DateTime(hoy.year, hoy.month, hoy.day - 1);
    final esOtroDia = iso(fecha) != iso(hoy) && iso(fecha) != iso(ayer);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.aviso != null ? 'Revisar movimiento' : widget.mov != null ? 'Editar' : 'Anotar'),
        actions: [
          if (widget.mov != null) IconButton(onPressed: borrar, icon: const Icon(Iconos.borrar), tooltip: 'Borrar'),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          // El botón sube con el teclado para guardar sin cerrarlo.
          padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + MediaQuery.viewInsetsOf(context).bottom),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: guardando ? null : guardar,
            child: Text(widget.aviso != null ? 'Registrar' : 'Guardar'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Gasto')),
              ButtonSegment(value: true, label: Text('Entró dinero')),
            ],
            selected: {ingreso},
            onSelectionChanged: (s) => setState(() {
              ingreso = s.first;
              categoria = null;
              grupo = '';
              _grupoElegido = false;
            }),
          ),
          TextField(
            key: const Key('monto'),
            controller: monto,
            autofocus: widget.mov == null && monto.text.isEmpty,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
            style: t.textTheme.displayMedium,
            decoration: const InputDecoration(border: InputBorder.none, prefixText: '\$ ', hintText: '0'),
          ),
          if (widget.aviso != null && widget.aviso!.texto.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(widget.aviso!.texto, style: t.textTheme.bodySmall, maxLines: 5, overflow: TextOverflow.ellipsis),
            ),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final c in categorias)
              ChoiceChip(
                avatar: Icon(Iconos.de(e.iconos[c]), color: t.colorScheme.primary),
                label: Text(c),
                selected: c == categoria,
                showCheckmark: false,
                onSelected: (_) => elegir(c),
              ),
          ]),
          const SizedBox(height: 16),
          TextField(
            key: const Key('concepto'),
            controller: concepto,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: '¿En qué? (opcional)'),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('Hoy'), selected: iso(fecha) == iso(hoy), onSelected: (_) => setState(() => fecha = hoy)),
            ChoiceChip(label: const Text('Ayer'), selected: iso(fecha) == iso(ayer), onSelected: (_) => setState(() => fecha = ayer)),
            ChoiceChip(
              label: Text(esOtroDia ? diaBonito(iso(fecha)) : 'Otro día'),
              selected: esOtroDia,
              onSelected: (_) async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: fecha,
                  firstDate: DateTime(2026, 8),
                  lastDate: DateTime(hoy.year + 1, 12, 31),
                  switchToInputEntryModeIcon: const Icon(Iconos.editar),
                  switchToCalendarEntryModeIcon: const Icon(Iconos.calendario),
                );
                if (d != null) setState(() => fecha = d);
              },
            ),
          ]),
          if (!ingreso) ...[
            const SizedBox(height: 12),
            DropdownMenu<String>(
              key: ValueKey('grupo$grupo'),
              expandedInsets: EdgeInsets.zero,
              label: const Text('Grupo'),
              initialSelection: grupo,
              requestFocusOnTap: false,
              leadingIcon: grupo.isEmpty ? null : Icon(Iconos.de(e.iconosGrupo[grupo])),
              trailingIcon: const Icon(Iconos.abajo),
              selectedTrailingIcon: const Icon(Iconos.arriba),
              dropdownMenuEntries: [
                const DropdownMenuEntry(value: '', label: 'Sin grupo'),
                for (final g in {...e.grupos, if (grupo.isNotEmpty) grupo}) 
                  DropdownMenuEntry(value: g, label: g, leadingIcon: Icon(Iconos.de(e.iconosGrupo[g]))),
              ],
              onSelected: (g) => setState(() {
                grupo = g ?? '';
                _grupoElegido = true;
              }),
            ),
          ],
          const SizedBox(height: 12),
          TextField(controller: notas, decoration: const InputDecoration(labelText: 'Notas (opcional)'), maxLines: null),
        ],
      ),
    );
  }
}
