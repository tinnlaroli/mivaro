import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'avisos.dart';
import 'datos.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'vista.dart';

/// Guardar todo en un archivo con contraseña, recuperarlo, o sacar los movimientos para Excel.
class PantallaRespaldo extends StatelessWidget {
  final PrincipalState app;
  const PantallaRespaldo(this.app, {super.key});

  static Future<void> guardar(BuildContext context, PrincipalState app) async {
    final clave = await showModalBottomSheet<String>(context: context, isScrollControlled: true, builder: (_) => const _Clave(nueva: true));
    if (clave == null) return;
    await app.hacer(() async {
      if (!await Nativo.crearArchivo('MiVaro ${iso(DateTime.now())}.mivaro')) return null;
      await Nativo.texto('respaldar', clave);
      app.decir(const Hecho('Respaldo guardado. No olvides la contraseña'));
      return null;
    });
  }

  /// `true` si se cambió todo por lo del archivo.
  static Future<bool> recuperar(BuildContext context, PrincipalState app) async {
    try {
      if (!await Nativo.elegirArchivo() || !context.mounted) return false;
      final r = await showModalBottomSheet<Respaldo>(context: context, isScrollControlled: true, builder: (_) => const _Clave(nueva: false));
      if (r == null || !context.mounted) return false;
      final e = app.estado.value!, trae = [
        r.movimientos == 1 ? '1 movimiento' : '${r.movimientos} movimientos',
        r.cuentas == 1 ? '1 tarjeta' : '${r.cuentas} tarjetas',
        if (r.metas > 0) r.metas == 1 ? '1 meta' : '${r.metas} metas',
      ].join(', ');
      if (e.movimientos.isNotEmpty) {
        final si = await confirmar(
          context, titulo: '¿Cambiar todo por el respaldo?',
          detalle: 'Es del ${diaBonito(r.fecha).toLowerCase()} y trae $trae. Lo que tienes ahora en el teléfono se borra y no se puede deshacer.',
          accion: 'Cambiar todo',
        );
        if (!si) return false;
      }
      final modo = await Nativo.restaurar();
      temaElegido.value = temas[modo] ?? ThemeMode.system;
      await app.cargar();
      app.decir(Hecho('Listo: $trae'));
      return true;
    } on PlatformException catch (x) {
      app.decir(Hecho(x.message ?? 'No se pudo recuperar', null, Tono.falla));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    Widget renglon(IconData i, String titulo, String detalle, VoidCallback f) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: margen),
          minTileHeight: 72,
          leading: IconoCirculo(i),
          title: Text(titulo),
          subtitle: Text(detalle),
          trailing: const Icon(Iconos.derecha, size: 20),
          onTap: f,
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Respaldo en un archivo')),
      body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(margen, 0, margen, 10),
          child: Text(
            'Una copia de todo: movimientos, tarjetas, metas, pagos fijos e inversiones. Va cerrada con una contraseña, así que puedes guardarla en tu Drive o en una USB.',
            style: t.textTheme.bodyLarge,
          ),
        ),
        renglon(Iconos.guardar, 'Guardar un respaldo', 'Eliges la contraseña y dónde guardarlo', () => guardar(context, app)),
        renglon(Iconos.bajar, 'Recuperar un respaldo', 'Cambia todo lo que hay por lo del archivo', () => recuperar(context, app)),
        const Seccion('Para verlo en Excel'),
        renglon(Iconos.csv, 'Exportar movimientos', 'Archivo .csv, sin contraseña: cualquiera que lo tenga puede leerlo', () => app.hacer(() async {
              if (!await Nativo.crearArchivo('MiVaro movimientos ${iso(DateTime.now())}.csv')) return null;
              await Nativo.hacer('exportar');
              app.decir(const Hecho('Movimientos exportados'));
              return null;
            })),
      ]),
    );
  }
}

/// Pide la contraseña: dos veces al crearla, una al abrir. Al abrir devuelve lo que trae el archivo.
class _Clave extends StatefulWidget {
  final bool nueva;
  const _Clave({required this.nueva});

  @override
  State<_Clave> createState() => _ClaveState();
}

class _ClaveState extends State<_Clave> {
  final clave = TextEditingController(), otra = TextEditingController();
  bool ver = false, abriendo = false;
  String? falla;

  @override
  void dispose() {
    clave.dispose();
    otra.dispose();
    super.dispose();
  }

  Future<void> abrir() async {
    setState(() => abriendo = true);
    try {
      final r = await Nativo.abrirRespaldo(clave.text);
      if (mounted) Navigator.pop(context, r);
    } on PlatformException catch (x) {
      if (mounted) setState(() { abriendo = false; falla = x.message ?? 'No se pudo abrir'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), nueva = widget.nueva, corta = clave.text.length < 8;
    final lista = nueva ? !corta && clave.text == otra.text : clave.text.isNotEmpty;
    Widget campo(TextEditingController c, String nombre, Key k, {String? error, String? ayuda}) => TextField(
          key: k, controller: c, obscureText: !ver, autofocus: c == clave, enableSuggestions: false, autocorrect: false, enableIMEPersonalizedLearning: false,
          enabled: !abriendo,
          onChanged: (_) => setState(() => falla = null),
          onSubmitted: (_) { if (!nueva && lista) abrir(); },
          decoration: InputDecoration(
            labelText: nombre, errorText: error, errorMaxLines: 3, helperText: ayuda, helperMaxLines: 3,
            suffixIcon: c != clave ? null : IconButton(
              onPressed: () => setState(() => ver = !ver), icon: Icon(ver ? Iconos.ocultar : Iconos.ver), tooltip: ver ? 'Ocultar contraseña' : 'Ver contraseña',
            ),
          ),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(margen, 0, margen, 12 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          Text(nueva ? 'Ponle una contraseña' : 'Contraseña del respaldo', style: t.textTheme.titleLarge),
          if (nueva)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Iconos.falta, size: 20, color: t.colorScheme.primary),
              const SizedBox(width: 8),
              const Expanded(child: Text('Guárdala bien: si la olvidas, nadie puede abrir el respaldo.')),
            ]),
          campo(clave, 'Contraseña', const Key('clave'), error: falla, ayuda: nueva ? 'Al menos 8. Tres o cuatro palabras juntas funcionan muy bien.' : null),
          if (nueva) campo(otra, 'Otra vez', const Key('clave otra'), error: otra.text.isNotEmpty && otra.text != clave.text ? 'No son iguales' : null),
          FilledButton(
            key: const Key('usar clave'),
            onPressed: !lista || abriendo ? null : nueva ? () => Navigator.pop(context, clave.text) : abrir,
            child: Text(nueva ? 'Elegir dónde guardarlo' : abriendo ? 'Abriendo' : 'Abrir'),
          ),
        ]),
      ),
    );
  }
}
