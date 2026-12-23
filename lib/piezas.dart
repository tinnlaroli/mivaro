import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos.dart';
import 'graficas.dart';
import 'iconos.dart';
import 'tema.dart';
import 'vista.dart';

/// Margen de todas las pantallas.
const margen = 18.0;

/// Algo que se hizo y que quizá se pueda deshacer.
class Hecho {
  final String texto;
  final Future<void> Function()? deshacer;
  const Hecho(this.texto, [this.deshacer]);
}

/// Encabezado de sección, con una acción opcional a la derecha.
class Seccion extends StatelessWidget {
  final String titulo;
  final String? accion;
  final VoidCallback? alTocar;
  const Seccion(this.titulo, {super.key, this.accion, this.alTocar});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(margen, accion == null ? 26 : 14, accion == null ? margen : 6, accion == null ? 8 : 0),
        child: Row(children: [
          Expanded(child: Semantics(header: true, child: Text(titulo, style: Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 19)))),
          if (accion != null) TextButton(onPressed: alTocar, child: Text(accion!)),
        ]),
      );
}

class IconoCirculo extends StatelessWidget {
  final IconData icono;
  final Color? color;
  const IconoCirculo(this.icono, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: c.withValues(alpha: .14), shape: BoxShape.circle),
      child: Icon(icono, size: 22, color: c),
    );
  }
}

class FilaMov extends StatelessWidget {
  final Estado e;
  final Mov m;
  final VoidCallback alTocar;

  /// Con la fecha en vez de solo la categoría, para listas que no van separadas por día.
  final bool conFecha;

  /// Falso cuando la pantalla ya es de una sola categoría.
  final bool conCategoria;
  const FilaMov(this.e, this.m, {super.key, required this.alTocar, this.conFecha = false, this.conCategoria = true});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context);
    final color = m.ingreso ? t.colorScheme.primary : tonos.gastoTexto;
    final detalle = m.error.isNotEmpty
        ? 'No se subió: ${m.error}'
        : [if (conCategoria) m.categoria, if (conFecha) conCategoria ? diaBonito(m.fecha).toLowerCase() : diaBonito(m.fecha), if (m.porSubir && e.conectado) 'por subir'].where((s) => s.isNotEmpty).join(', ');
    final titulo = m.concepto.isNotEmpty ? m.concepto : 'Sin concepto';
    return MergeSemantics(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: margen),
        minTileHeight: 64,
        leading: IconoCirculo(Iconos.de(e.iconos[m.categoria]), color: color),
        title: Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyLarge!.grosor(600)),
        subtitle: Text(detalle, style: t.textTheme.bodySmall!.copyWith(color: m.error.isNotEmpty ? t.colorScheme.error : null)),
        trailing: Text(
          '${m.ingreso ? '+' : '−'}${dinero(m.centavos)}',
          semanticsLabel: '${m.ingreso ? 'entró' : 'gasto de'} ${dinero(m.centavos)}',
          style: t.textTheme.titleMedium!.monto.copyWith(color: color),
        ),
        onTap: alTocar,
      ),
    );
  }
}

/// Una categoría o un grupo con lo gastado. Si tiene límite, la barra muestra cuánto se ha usado.
class FilaGasto extends StatelessWidget {
  final String nombre;
  final IconData icono;
  final int gastado, mayor;
  final int? limite;
  final VoidCallback alTocar;
  const FilaGasto({
    super.key, required this.nombre, required this.icono, required this.gastado, required this.mayor, this.limite, required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context), l = limite;
    final pasado = l != null && gastado > l;
    return InkWell(
      onTap: alTocar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: margen, vertical: 10),
        child: Row(children: [
          IconoCirculo(icono, color: tonos.gastoTexto),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Expanded(child: Text(nombre, style: t.textTheme.bodyLarge!.grosor(600))),
                const SizedBox(width: 8),
                Text(dinero(gastado), style: t.textTheme.titleMedium!.monto),
              ]),
              const SizedBox(height: 6),
              Barra(gastado / math.max(l ?? mayor, 1), color: pasado ? tonos.gastoTexto : tonos.gasto),
              if (l != null) ...[
                const SizedBox(height: 4),
                Row(children: [
                  if (pasado) ...[Icon(Iconos.falta, size: 16, color: tonos.gastoTexto), const SizedBox(width: 4)],
                  Expanded(
                    child: Text(
                      pasado ? 'Te pasaste por ${dinero(gastado - l)}' : 'Te quedan ${dinero(l - gastado)} de ${dinero(l)}',
                      style: t.textTheme.bodySmall!.copyWith(color: pasado ? tonos.gastoTexto : null),
                    ),
                  ),
                ]),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Mensaje cuando no hay nada que mostrar, con lo que se puede hacer.
class Vacio extends StatelessWidget {
  final IconData icono;
  final String titulo, detalle;
  final List<Widget> acciones;
  const Vacio({super.key, required this.icono, required this.titulo, required this.detalle, this.acciones = const []});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(36, 36, 36, 24),
      child: Column(children: [
        Icon(icono, size: 44, color: t.colorScheme.primary),
        const SizedBox(height: 14),
        Text(titulo, textAlign: TextAlign.center, style: t.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(detalle, textAlign: TextAlign.center, style: t.textTheme.bodyMedium!.copyWith(color: t.colorScheme.onSurfaceVariant)),
        if (acciones.isNotEmpty) const SizedBox(height: 18),
        for (final a in acciones) Padding(padding: const EdgeInsets.only(bottom: 8), child: a),
      ]),
    );
  }
}

/// Movimiento que espera respuesta: talón de color, línea punteada y borde perforado. Al registrarlo se corta.
class Vale extends StatefulWidget {
  final Estado e;
  final Detectado d;
  final Future<void> Function()? alRegistrar;
  final VoidCallback alEditar, alIgnorar;
  const Vale({super.key, required this.e, required this.d, this.alRegistrar, required this.alEditar, required this.alIgnorar});

  @override
  State<Vale> createState() => _ValeState();
}

class _ValeState extends State<Vale> with SingleTickerProviderStateMixin {
  late final corte = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));

  @override
  void dispose() {
    corte.dispose();
    super.dispose();
  }

  Future<void> registrar() async {
    if (corte.isAnimating) return;
    HapticFeedback.mediumImpact();
    if (!MediaQuery.disableAnimationsOf(context)) await corte.forward();
    await widget.alRegistrar!();
    if (mounted) corte.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context), d = widget.d;
    final color = d.ingreso ? t.colorScheme.primary : tonos.gasto;
    final enTalon = color.computeLuminance() > .28 ? const Color(0xFF1E2421) : Colors.white;
    final cuerpo = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 18, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          '${d.ingreso ? '+' : ''}${dinero(d.centavos)}${d.dolares ? ' USD' : ''}',
          style: t.textTheme.headlineSmall!.monto,
        ),
        Text(d.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.textTheme.titleMedium),
        Text(
          [d.categoria, d.app, diaBonito(iso(d.momento)).toLowerCase()].where((s) => s.isNotEmpty).join(', '),
          style: t.textTheme.bodySmall,
        ),
        if (d.aviso.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Iconos.falta, size: 18, color: tonos.ahorroTexto),
              const SizedBox(width: 6),
              Expanded(child: Text(d.aviso, style: t.textTheme.bodySmall!.copyWith(color: tonos.ahorroTexto).grosor(600))),
            ]),
          ),
        const SizedBox(height: 8),
        Wrap(spacing: 4, runSpacing: 4, children: [
          if (widget.alRegistrar != null)
            FilledButton(onPressed: registrar, child: const Text('Registrar'))
          else
            FilledButton(onPressed: widget.alEditar, child: const Text('Poner en pesos')),
          if (widget.alRegistrar != null) TextButton(onPressed: widget.alEditar, child: const Text('Editar')),
          TextButton(onPressed: widget.alIgnorar, child: const Text('Ignorar')),
        ]),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(margen, 0, margen, 12),
      child: AnimatedBuilder(
        animation: corte,
        builder: (context, _) {
          final u = Curves.easeInOutCubic.transform(corte.value);
          return IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Transform(
                alignment: Alignment.bottomLeft,
                transform: Matrix4.translationValues(-18 * u, 10 * u, 0)..rotateZ(-.16 * u),
                child: Opacity(
                  opacity: 1 - u,
                  child: Container(width: 48, color: color, child: Icon(Iconos.de(widget.e.iconos[d.categoria]), color: enTalon)),
                ),
              ),
              Expanded(
                child: Transform.translate(
                  offset: Offset(28 * u, 0),
                  child: Opacity(
                    opacity: 1 - u * .9,
                    child: CustomPaint(
                      foregroundPainter: _Puntos(t.colorScheme.surface),
                      child: ClipPath(
                        clipper: const _Perforado(),
                        child: ColoredBox(color: t.colorScheme.surfaceContainerLowest, child: cuerpo),
                      ),
                    ),
                  ),
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

class _Perforado extends CustomClipper<Path> {
  const _Perforado();

  @override
  Path getClip(Size s) {
    final p = Path()..lineTo(s.width, 0);
    final n = math.max(1, (s.height / 12).floor()), paso = s.height / n;
    for (var i = 0; i < n; i++) {
      final y = i * paso;
      p
        ..lineTo(s.width, y + paso / 2 - 3)
        ..arcToPoint(Offset(s.width, y + paso / 2 + 3), radius: const Radius.circular(3), clockwise: false)
        ..lineTo(s.width, y + paso);
    }
    return p
      ..lineTo(0, s.height)
      ..close();
  }

  @override
  bool shouldReclip(_Perforado o) => false;
}

/// Agujeros por donde se corta el talón.
class _Puntos extends CustomPainter {
  final Color color;
  const _Puntos(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    for (var y = 5.0; y < s.height; y += 9) {
      canvas.drawCircle(Offset(0, y), 2, p);
    }
  }

  @override
  bool shouldRepaint(_Puntos o) => o.color != color;
}
