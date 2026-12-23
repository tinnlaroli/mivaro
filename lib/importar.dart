import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos.dart';
import 'iconos.dart';
import 'piezas.dart';
import 'tema.dart';

/// Elige un archivo, muestra lo que traería y lo guarda si se acepta.
Future<Hecho?> importarArchivo(BuildContext context, {bool yaElegido = false}) async {
  try {
    if (!yaElegido && !await Nativo.elegirArchivo()) return null;
    final a = await Nativo.leerArchivo();
    if (!context.mounted) return null;
    if (a.nuevos == 0) {
      return Hecho(a.total == 0 ? 'Ese archivo todavía no tiene movimientos' : 'Ya tenías los ${a.total} movimientos de ese archivo');
    }
    final si = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, builder: (_) => _Revisar(a));
    if (si != true) return null;
    final n = await Nativo.importar();
    return Hecho(n == 1 ? 'Se agregó 1 movimiento' : 'Se agregaron $n movimientos');
  } on PlatformException catch (x) {
    return Hecho(x.message ?? 'No pude leer el archivo');
  }
}

class _Revisar extends StatelessWidget {
  final Archivo a;
  const _Revisar(this.a);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), repetidos = a.total - a.nuevos;
    Widget renglon(String s, String monto, Color color) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(child: Text(s, style: t.textTheme.bodyLarge)),
            Text(monto, style: t.textTheme.titleMedium!.monto.copyWith(color: color)),
          ]),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(margen, 0, margen, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(a.nuevos == 1 ? 'Encontré 1 movimiento' : 'Encontré ${a.nuevos} movimientos', style: t.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text('Del ${diaBonito(a.desde).toLowerCase()} al ${diaBonito(a.hasta).toLowerCase()}.', style: t.textTheme.bodyMedium),
          const SizedBox(height: 12),
          renglon('Entró', '+${pesos(a.entro)}', t.colorScheme.primary),
          renglon('Gastado', '−${pesos(a.gastado)}', Tonos.de(context).gastoTexto),
          if (repetidos > 0)
            _nota(t, repetidos == 1 ? 'Uno ya lo tenías y no se repite.' : '$repetidos ya los tenías y no se repiten.'),
          if (a.inicial != 0)
            _nota(t, 'La hoja empieza con ${pesos(a.inicial)} de saldo inicial, que no es un movimiento. Anótalo como entrada para que el total coincida.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(a.nuevos == 1 ? 'Agregar 1 movimiento' : 'Agregar ${a.nuevos} movimientos'),
          ),
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        ]),
      ),
    );
  }

  Widget _nota(ThemeData t, String s) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Iconos.informacion, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(s, style: t.textTheme.bodyMedium)),
        ]),
      );
}
