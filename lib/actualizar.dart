import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'datos.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';

/// Qué trae la versión nueva y el botón para ponerla. Si no se conoce ninguna, la busca.
Future<void> abrirVersion(BuildContext context, PrincipalState app) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _Version(app),
    );

class _Version extends StatefulWidget {
  final PrincipalState app;
  const _Version(this.app);

  @override
  State<_Version> createState() => _VersionState();
}

class _VersionState extends State<_Version> {
  late bool buscando = widget.app.estado.value?.nueva == null;
  bool bajando = false;
  String? mensaje;

  @override
  void initState() {
    super.initState();
    Nativo.instalacion
      ..value = null
      ..addListener(_termino);
    if (buscando) _buscar();
  }

  @override
  void dispose() {
    Nativo.instalacion.removeListener(_termino);
    super.dispose();
  }

  void _termino() {
    final m = Nativo.instalacion.value;
    if (m == null || !mounted) return;
    setState(() {
      bajando = false;
      mensaje = m.isEmpty ? null : m;
    });
  }

  Future<void> _buscar() async {
    try {
      await Nativo.buscarVersion(forzar: true);
      await widget.app.cargar();
    } on PlatformException catch (x) {
      mensaje = x.message ?? 'No se pudo buscar';
    }
    if (mounted) setState(() => buscando = false);
  }

  Future<void> _instalar() async {
    Nativo.avance.value = null;
    setState(() {
      bajando = true;
      mensaje = null;
    });
    try {
      if (await Nativo.actualizar()) return; // sigue la confirmación de Android
      mensaje = 'Da permiso para que MiVaro instale sus actualizaciones y vuelve a tocar el botón.';
    } on PlatformException catch (x) {
      mensaje = x.message ?? 'No se pudo descargar';
    }
    if (mounted) setState(() => bajando = false);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: widget.app.estado,
        builder: (context, e, _) {
          final t = Theme.of(context), v = e?.nueva;
          final suave = t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant);
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(margen, 0, margen, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Funde(
                  de: (buscando, v?.numero),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(
                      buscando ? 'Buscando una versión nueva' : v != null ? 'MiVaro ${v.numero}' : mensaje != null ? 'No pude buscar' : 'Ya tienes la más reciente',
                      style: t.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 6),
                    if (buscando)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator())
                    else if (v == null)
                      Text(mensaje ?? 'MiVaro ${e?.version ?? ''}', style: suave)
                    else ...[
                      if (v.notas.isNotEmpty)
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .4),
                          child: SingleChildScrollView(child: Text(v.notas, style: t.textTheme.bodyMedium)),
                        ),
                      const SizedBox(height: 8),
                      Text('Tienes la ${e!.version}. Tus datos se conservan.', style: suave),
                    ],
                  ]),
                ),
                if (v != null && !buscando) ...[
                  const SizedBox(height: 14),
                  if (mensaje != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Icon(Iconos.falta, size: 20, color: t.colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(child: Text(mensaje!, style: t.textTheme.bodyMedium)),
                      ]),
                    ),
                  if (bajando)
                    ValueListenableBuilder(
                      valueListenable: Nativo.avance,
                      builder: (_, p, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TweenAnimationBuilder(
                          tween: Tween(end: (p ?? 0) / 100),
                          duration: dura(context, media),
                          builder: (_, x, _) => LinearProgressIndicator(value: x, minHeight: 8, borderRadius: BorderRadius.circular(4)),
                        ),
                        const SizedBox(height: 8),
                        Text(p == 100 ? 'Confirma en la ventana de Android' : 'Descargando ${p ?? 0}%', style: suave),
                      ]),
                    )
                  else
                    FilledButton.icon(
                      onPressed: _instalar,
                      icon: const Icon(Iconos.bajar),
                      label: Text('Descargar e instalar (${(v.bytes / 1e6).toStringAsFixed(0)} MB)'),
                    ),
                ],
              ]),
            ),
          );
        },
      );
}
