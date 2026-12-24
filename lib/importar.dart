import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'datos.dart';
import 'iconos.dart';
import 'piezas.dart';
import 'tema.dart';

/// Elige un archivo, muestra lo que traería y lo guarda si se acepta.
Future<Hecho?> importarArchivo(BuildContext context, {bool yaElegido = false}) async {
  try {
    if (!yaElegido && !await Nativo.elegirArchivo()) return null;
    if (!context.mounted) return null;
    return await showModalBottomSheet<Hecho>(context: context, isScrollControlled: true, builder: (_) => const _Hoja());
  } on PlatformException catch (x) {
    return Hecho(x.message ?? 'No pude leer el archivo', null, Tono.falla);
  }
}

/// Se abre de inmediato con un esqueleto y muestra lo que trae el archivo en cuanto se termina de leer.
class _Hoja extends StatefulWidget {
  const _Hoja();

  @override
  State<_Hoja> createState() => _HojaState();
}

class _HojaState extends State<_Hoja> {
  Archivo? a;
  bool guardando = false;

  @override
  void initState() {
    super.initState();
    leer();
  }

  void cerrar([Hecho? h]) {
    if (mounted) Navigator.pop(context, h);
  }

  Future<void> leer() async {
    try {
      final x = await Nativo.leerArchivo();
      if (x.nuevos == 0) {
        return cerrar(Hecho(x.total == 0 ? 'Ese archivo todavía no tiene movimientos' : 'Ya tenías los ${x.total} movimientos de ese archivo', null, Tono.nota));
      }
      if (mounted) setState(() => a = x);
    } on PlatformException catch (x) {
      cerrar(Hecho(x.message ?? 'No pude leer el archivo', null, Tono.falla));
    }
  }

  Future<void> agregar() async {
    setState(() => guardando = true);
    try {
      final n = await Nativo.importar();
      cerrar(Hecho(n == 1 ? 'Se agregó 1 movimiento' : 'Se agregaron $n movimientos'));
    } on PlatformException catch (x) {
      cerrar(Hecho(x.message ?? 'No pude guardar los movimientos', null, Tono.falla));
    }
  }

  @override
  Widget build(BuildContext context) => Funde(
        de: a != null,
        child: switch (a) {
          final a? => _Revisar(a, guardando ? null : agregar),
          null => const SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(margen, 4, margen, 20),
                child: Esqueleto(
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Hueco(ancho: 230, alto: 22),
                    SizedBox(height: 12),
                    Hueco(ancho: 180),
                    SizedBox(height: 26),
                    Hueco(),
                    SizedBox(height: 18),
                    Hueco(),
                    SizedBox(height: 28),
                    Hueco(alto: 48, radio: 12),
                  ]),
                ),
              ),
            ),
        },
      );
}

class _Revisar extends StatelessWidget {
  final Archivo a;

  /// Nulo mientras se guarda.
  final VoidCallback? alAgregar;
  const _Revisar(this.a, this.alAgregar);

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
          renglon('Ingresos', '+${pesos(a.entro)}', t.colorScheme.primary),
          renglon('Egresos', '−${pesos(a.gastado)}', Tonos.de(context).gastoTexto),
          if (repetidos > 0)
            _nota(t, repetidos == 1 ? 'Uno ya lo tenías y no se repite.' : '$repetidos ya los tenías y no se repiten.'),
          if (a.inicial != 0)
            _nota(t, 'La hoja empieza con ${pesos(a.inicial)} de saldo inicial, que no es un movimiento. Anótalo como entrada para que el total coincida.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: alAgregar,
            child: Text(alAgregar == null ? 'Agregando' : a.nuevos == 1 ? 'Agregar 1 movimiento' : 'Agregar ${a.nuevos} movimientos'),
          ),
          TextButton(onPressed: alAgregar == null ? null : () => Navigator.pop(context), child: const Text('Cancelar')),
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
