import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'avisos.dart';
import 'datos.dart';
import 'deslizar.dart';
import 'graficas.dart';
import 'iconos.dart';
import 'main.dart';
import 'menu.dart';
import 'tema.dart';
import 'vista.dart';

/// Margen de todas las pantallas.
const margen = 18.0;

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
          if (accion != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .6),
              child: TextButton(onPressed: alTocar, child: Text(accion!)),
            ),
        ]),
      );
}

/// Botones pegados de los que solo uno está elegido; el fondo se desliza hasta él.
class Segmentos extends StatelessWidget {
  final List<(String, IconData?)> opciones;
  final int elegido;
  final Color color, sobre;
  final ValueChanged<int> alElegir;
  const Segmentos({super.key, required this.opciones, required this.elegido, required this.color, required this.sobre, required this.alElegir});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), n = opciones.length;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: t.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(16)),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: dura(context, media),
            curve: entrada,
            alignment: Alignment(2 * elegido / (n - 1) - 1, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              child: AnimatedContainer(
                duration: dura(context, media),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
        Row(children: [
          for (final (i, (nombre, icono)) in opciones.indexed)
            Expanded(
              child: Semantics(
                selected: i == elegido,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: i == elegido ? sobre : t.colorScheme.onSurfaceVariant,
                    padding: icono == null || n > 2 ? const EdgeInsets.symmetric(horizontal: 4) : null,
                  ),
                  onPressed: () {
                    if (i != elegido) alElegir(i);
                  },
                  icon: icono == null ? null : Icon(icono, size: 20),
                  label: n > 2 ? FittedBox(fit: BoxFit.scaleDown, child: Text(nombre)) : Text(nombre),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// Cuánto tiempo abarca una gráfica. Va sobre el verde del panel y la marca se desliza hasta el elegido.
class Plazos extends StatelessWidget {
  final Map<int, String> opciones;
  final int plazo;
  final ValueChanged<int> alElegir;
  const Plazos({super.key, required this.plazo, required this.alElegir, this.opciones = const {30: '30 días', 90: '3 meses', 365: '1 año'}});

  @override
  Widget build(BuildContext context) {
    final c = Tonos.de(context);
    return Stack(children: [
      Positioned.fill(
        child: AnimatedAlign(
          duration: dura(context, media),
          curve: entrada,
          alignment: Alignment(-1 + 2 * opciones.keys.toList().indexOf(plazo) / (opciones.length - 1), 0),
          child: FractionallySizedBox(
            widthFactor: 1 / opciones.length,
            child: Container(decoration: BoxDecoration(color: c.enPanel.withValues(alpha: .14), borderRadius: BorderRadius.circular(12))),
          ),
        ),
      ),
      Row(children: [
        for (final MapEntry(key: dias, value: nombre) in opciones.entries)
          Expanded(
            child: Semantics(
              selected: plazo == dias,
              child: TextButton(
                onPressed: () => alElegir(dias),
                style: TextButton.styleFrom(foregroundColor: plazo == dias ? c.enPanel : c.enPanelSuave),
                child: Text(nombre),
              ),
            ),
          ),
      ]),
    ]);
  }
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

/// Icono en círculo con su nombre debajo, para elegir o hacer algo. Se llena al estar [elegida].
class Opcion extends StatelessWidget {
  final IconData icono;
  final String nombre;
  final bool elegida;

  /// Color del icono, y lo que se lee encima cuando se llena.
  final Color? color, sobre;
  /// Recibe el círculo, para abrir la siguiente pantalla desde él.
  final void Function(BuildContext) alTocar;
  const Opcion(this.icono, this.nombre, {super.key, this.elegida = false, this.color, this.sobre, required this.alTocar});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), escala = MediaQuery.textScalerOf(context).scale(1);
    final c = color ?? t.colorScheme.primary, s = sobre ?? t.colorScheme.onPrimary;
    late BuildContext circulo;
    return Semantics(
      selected: elegida,
      button: true,
      child: InkResponse(
        radius: 44,
        onTap: () => alTocar(circulo),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AnimatedScale(
            scale: elegida ? 1.1 : 1,
            duration: dura(context, media),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: dura(context, corta),
              width: 50,
              height: 50,
              decoration: BoxDecoration(color: elegida ? c : c.withValues(alpha: .13), shape: BoxShape.circle),
              child: Builder(builder: (context) {
                circulo = context;
                return Center(child: Icon(icono, size: 25, color: elegida ? s : c));
              }),
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 29 * escala,
            child: Text(
              nombre,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.labelMedium!
                  .copyWith(height: 1.15, fontSize: 11.5, letterSpacing: 0, color: elegida ? c : null)
                  .grosor(elegida ? 800 : 500),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Un movimiento. Tocarlo o llevarlo a la izquierda lo edita; a la derecha lo elimina.
class FilaMov extends StatelessWidget {
  final PrincipalState app;
  final Estado e;
  final Mov m;

  /// Con la fecha en vez de solo la categoría, para listas que no van separadas por día.
  final bool conFecha;

  /// Falso cuando la pantalla ya es de una sola categoría.
  final bool conCategoria;

  /// Falso cuando la pantalla ya es de una sola tarjeta.
  final bool conCuenta;
  const FilaMov(this.app, this.e, this.m,
      {super.key, this.conFecha = false, this.conCategoria = true, this.conCuenta = true});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context);
    final color = m.ingreso ? t.colorScheme.primary : tonos.gastoTexto;
    final detalle = m.error.isNotEmpty
        ? 'No se subió: ${m.error}'
        : [if (conCategoria) m.categoria, if (conFecha) conCategoria ? diaBonito(m.fecha).toLowerCase() : diaBonito(m.fecha), if (conCuenta) ?e.cuentas.where((c) => c.id == m.cuenta).firstOrNull?.nombre, if (m.porSubir && e.conectado) 'por subir'].where((s) => s.isNotEmpty).join(', ');
    final titulo = m.concepto.isNotEmpty ? m.concepto : 'Sin concepto';
    void editar() => app.anotar(mov: m, desde: context);
    return MergeSemantics(
      child: Deslizable(
        derecha: Gesto(
          Iconos.borrar, 'Eliminar', tonos.gastoTexto,
          confirma: () => confirmarBorrar(context, m, conHoja: e.conectado),
          hacer: (_) => app.borrar(m),
        ),
        izquierda: Gesto(Iconos.editar, 'Editar', tonos.ahorro, hacer: (_) async => editar()),
        child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: margen),
        minTileHeight: 64,
        leading: IconoCirculo(Iconos.de(e.iconoDe(m.categoria, ingreso: m.ingreso)), color: color),
        title: Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.textTheme.bodyLarge!.grosor(600)),
        subtitle: Text(detalle, style: t.textTheme.bodySmall!.copyWith(color: m.error.isNotEmpty ? t.colorScheme.error : null)),
        trailing: Text(
          '${m.ingreso ? '+' : '−'}${dinero(m.centavos)}',
          semanticsLabel: '${m.ingreso ? 'ingreso de' : 'egreso de'} ${dinero(m.centavos)}',
          style: t.textTheme.titleMedium!.monto.copyWith(color: color),
        ),
        onTap: editar,
        ),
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

  /// Recibe el icono, para abrir la siguiente pantalla desde él.
  final ValueChanged<BuildContext> alTocar;
  const FilaGasto({
    super.key, required this.nombre, required this.icono, required this.gastado, required this.mayor, this.limite, required this.alTocar,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context), l = limite;
    final pasado = l != null && gastado > l;
    late BuildContext circulo;
    return InkWell(
      onTap: () => alTocar(circulo),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: margen, vertical: 10),
        child: Row(children: [
          Builder(builder: (context) {
            circulo = context;
            return IconoCirculo(icono, color: tonos.gastoTexto);
          }),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Expanded(child: Text(nombre, style: t.textTheme.bodyLarge!.grosor(600))),
                const SizedBox(width: 8),
                Cifra(gastado, style: t.textTheme.titleMedium!.monto),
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
/// Llevarlo a la derecha lo registra y a la izquierda lo edita.
class Vale extends StatefulWidget {
  final Estado e;
  final Detectado d;
  final Future<void> Function()? alRegistrar;
  final ValueChanged<BuildContext> alEditar;
  final VoidCallback alIgnorar;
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
    // Si falló sigue aquí y se vuelve a unir; si no, ya se está cerrando su lugar.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !Pliegue.saliendo(context)) corte.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), tonos = Tonos.de(context), d = widget.d;
    final color = d.ingreso ? t.colorScheme.primary : tonos.gasto;
    final enTalon = sobreDe(color);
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
            FilledButton(onPressed: () => widget.alEditar(context), child: const Text('Poner en pesos')),
          if (widget.alRegistrar != null) TextButton(onPressed: () => widget.alEditar(context), child: const Text('Editar')),
          TextButton(onPressed: widget.alIgnorar, child: const Text('Ignorar')),
        ]),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(margen, 0, margen, 12),
      child: Deslizable(
        derecha: widget.alRegistrar == null ? null : Gesto(Iconos.listo, 'Registrar', t.colorScheme.primary, hacer: (_) => registrar()),
        izquierda: Gesto(Iconos.editar, 'Editar', tonos.ahorro, hacer: (_) async => widget.alEditar(context)),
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

/// Inicio mientras llegan los datos: mismos tamaños y lugares, para que nada brinque.
class EsqueletoInicio extends StatelessWidget {
  final bool conBarra;
  const EsqueletoInicio({super.key, this.conBarra = true});

  @override
  Widget build(BuildContext context) {
    final tonos = Tonos.de(context);
    final claro = tonos.enPanel.withValues(alpha: .18);
    return Scaffold(
      bottomNavigationBar: conBarra ? const Menu(actual: 0) : null,
      extendBody: true,
      body: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          DecoratedBox(
            decoration: BoxDecoration(color: tonos.panel, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28))),
            child: SafeArea(
              bottom: false,
              child: Esqueleto(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 18, margen, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Hueco(ancho: 135, alto: 28, color: claro),
                    const SizedBox(height: 24),
                    Hueco(ancho: 60, color: claro),
                    const SizedBox(height: 12),
                    Hueco(ancho: 190, alto: 42, radio: 12, color: claro),
                    const SizedBox(height: 14),
                    Hueco(ancho: 130, alto: 12, color: claro),
                    const SizedBox(height: 26),
                    Hueco(alto: 96, radio: 16, color: claro),
                    const SizedBox(height: 20),
                    Hueco(alto: 44, radio: 12, color: claro),
                  ]),
                ),
              ),
            ),
          ),
          const Esqueleto(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: EdgeInsets.fromLTRB(margen, 32, margen, 16), child: Hueco(ancho: 130, alto: 20)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: margen),
                child: Row(children: [Expanded(child: Hueco(alto: 56, radio: 12)), SizedBox(width: 16), Expanded(child: Hueco(alto: 56, radio: 12))]),
              ),
              SizedBox(height: 14),
              HuecoFilas(5),
            ]),
          ),
        ]),
      ),
    );
  }
}
