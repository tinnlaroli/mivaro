import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos.dart';
import 'iconos.dart';
import 'tema.dart';
import 'vista.dart';

void _escribir(Canvas c, String s, Offset donde, TextStyle e, {double ancho = 200, Alignment desde = Alignment.topCenter}) {
  final p = TextPainter(text: TextSpan(text: s, style: e), textDirection: TextDirection.ltr, maxLines: 1)..layout(maxWidth: ancho);
  p.paint(c, donde - desde.alongSize(p.size));
}

/// Saldo a lo largo del tiempo. Una moneda marca hoy y sigue al dedo para ver cualquier día.
class LineaSaldo extends StatefulWidget {
  final List<(DateTime, int)> puntos;
  final double alto;
  const LineaSaldo({super.key, required this.puntos, this.alto = 132});

  @override
  State<LineaSaldo> createState() => _LineaSaldoState();
}

class _LineaSaldoState extends State<LineaSaldo> {
  int? tocado;

  void tocar(double x, double ancho) {
    final n = widget.puntos.length;
    final i = n < 2 ? 0 : ((x - _PintorLinea.margen) / (ancho - 2 * _PintorLinea.margen) * (n - 1)).round().clamp(0, n - 1);
    if (i == tocado) return;
    HapticFeedback.selectionClick();
    setState(() => tocado = i);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.puntos, t = Tonos.de(context);
    final v = [for (final x in p) x.$2];
    return Semantics(
      label: 'Gráfica del saldo. Empezó en ${dinero(v.first)}, lo más bajo fue ${dinero(v.reduce(math.min))}, '
          'lo más alto ${dinero(v.reduce(math.max))} y termina en ${dinero(v.last)}.',
      child: LayoutBuilder(
        builder: (context, c) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => tocar(d.localPosition.dx, c.maxWidth),
          onHorizontalDragStart: (d) => tocar(d.localPosition.dx, c.maxWidth),
          onHorizontalDragUpdate: (d) => tocar(d.localPosition.dx, c.maxWidth),
          onTapUp: (_) => setState(() => tocado = null),
          onTapCancel: () => setState(() => tocado = null),
          onHorizontalDragEnd: (_) => setState(() => tocado = null),
          child: CustomPaint(
            size: Size(c.maxWidth, widget.alto),
            painter: _PintorLinea(p, tocado, t, Theme.of(context).textTheme.labelMedium!, MediaQuery.textScalerOf(context)),
          ),
        ),
      ),
    );
  }
}

class _PintorLinea extends CustomPainter {
  static const margen = 12.0;
  final List<(DateTime, int)> puntos;
  final int? tocado;
  final Tonos t;
  final TextStyle letra;
  final TextScaler escala;
  _PintorLinea(this.puntos, this.tocado, this.t, this.letra, this.escala);

  @override
  void paint(Canvas canvas, Size s) {
    final e = letra.copyWith(color: t.enPanelSuave, fontSize: math.min(escala.scale(12), 18));
    final alto = e.fontSize! * 1.6, arriba = alto + 10, abajo = s.height - alto - 4;
    var min = puntos.first.$2, max = min;
    for (final (_, v) in puntos) {
      min = math.min(min, v);
      max = math.max(max, v);
    }
    // El cero solo entra si el saldo lo cruza; así se nota el movimiento sin esconder los negativos.
    final rango = math.max(max - min, 1);
    double y(int v) => max == min ? (arriba + abajo) / 2 : abajo - (v - min) / rango * (abajo - arriba);
    double x(int i) => puntos.length < 2 ? s.width / 2 : margen + i / (puntos.length - 1) * (s.width - 2 * margen);

    if (min < 0 && max > 0) {
      final raya = Paint()
        ..color = t.enPanel.withValues(alpha: .35)
        ..strokeWidth = 1;
      for (var a = 0.0; a < s.width; a += 8) {
        canvas.drawLine(Offset(a, y(0)), Offset(a + 4, y(0)), raya);
      }
    }
    final linea = Path()..moveTo(x(0), y(puntos.first.$2));
    for (var i = 1; i < puntos.length; i++) {
      linea.lineTo(x(i), y(puntos[i].$2));
    }
    final area = Path.from(linea)
      ..lineTo(x(puntos.length - 1), abajo + 6)
      ..lineTo(x(0), abajo + 6)
      ..close();
    canvas
      ..drawPath(
        area,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, arriba), Offset(0, abajo + 6), [t.enPanel.withValues(alpha: .22), t.enPanel.withValues(alpha: 0)]),
      )
      ..drawPath(
        linea,
        Paint()
          ..color = t.enPanel
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );

    String dia(DateTime d) => '${d.day} ${meses[d.month - 1].substring(0, 3)}';
    _escribir(canvas, dia(puntos.first.$1), Offset(margen, s.height), e, desde: Alignment.bottomLeft);
    _escribir(canvas, dia(puntos.last.$1), Offset(s.width - margen, s.height), e, desde: Alignment.bottomRight);

    final i = tocado?.clamp(0, puntos.length - 1) ?? puntos.length - 1;
    final p = Offset(x(i), y(puntos[i].$2));
    if (tocado != null) {
      canvas.drawLine(Offset(p.dx, arriba - 4), Offset(p.dx, abajo + 6), Paint()..color = t.enPanel.withValues(alpha: .5));
      final fuerte = e.copyWith(color: t.enPanel).grosor(700);
      final texto = '${dia(puntos[i].$1)}: ${dinero(puntos[i].$2)}';
      final mitad = (TextPainter(text: TextSpan(text: texto, style: fuerte), textDirection: TextDirection.ltr)..layout()).width / 2;
      _escribir(canvas, texto, Offset(p.dx.clamp(mitad, math.max(mitad, s.width - mitad)), 0), fuerte, ancho: s.width);
    }
    canvas
      ..drawCircle(p, 9, Paint()..color = t.panel)
      ..drawCircle(p, 6.5, Paint()..color = const Color(0xFFE3B94A));
  }

  @override
  bool shouldRepaint(_PintorLinea o) => o.puntos != puntos || o.tocado != tocado || o.t != t || o.letra != letra;
}

/// Meses que caben con columnas de 48dp, que es lo mínimo para tocarlas bien.
int mesesQueCaben(BuildContext c) => ((MediaQuery.sizeOf(c).width - 36) / 48).floor().clamp(3, 6);

class Columna {
  final String nombre, descripcion;
  final List<int> valores;
  const Columna(this.nombre, this.valores, this.descripcion);
}

/// Columnas que se tocan para elegir. Con dos valores compara lo que entró con lo que salió.
class Columnas extends StatelessWidget {
  final List<Columna> datos;
  final List<Color> colores;
  final int? elegida;
  final ValueChanged<int>? alElegir;
  final double alto;

  /// Cuántas etiquetas se saltan abajo; en 31 días no caben todas.
  final int cada;

  /// Raya horizontal, por ejemplo un límite.
  final int? raya;
  const Columnas({
    super.key, required this.datos, required this.colores, this.elegida, this.alElegir, this.alto = 150, this.cada = 1, this.raya,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), c = t.colorScheme;
    final tope = [raya ?? 0, 1, for (final d in datos) ...d.valores].reduce(math.max);
    final etiquetas = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    final pie = etiquetas.scale(12) * 1.7;
    final angosta = datos.length > 12;
    return SizedBox(
      height: alto,
      child: Stack(children: [
        for (final v in [if (raya != null) raya! else tope])
          Positioned(
            left: 0, right: 0, bottom: pie + (alto - pie - 18) * v / tope,
            child: Row(children: [
              Expanded(child: Container(height: 1, color: raya != null ? c.onSurfaceVariant : c.outlineVariant)),
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text('${raya != null ? 'Límite ' : ''}${corto(v)}', textScaler: etiquetas, style: t.textTheme.bodySmall),
              ),
            ]),
          ),
        Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (i, d) in datos.indexed)
            Expanded(
              child: Semantics(
                label: d.descripcion,
                selected: i == elegida,
                button: alElegir != null,
                onTap: alElegir == null ? null : () => alElegir!(i),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: alElegir == null
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          alElegir!(i);
                        },
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                      for (final (j, v) in d.valores.indexed) ...[
                        if (j > 0) const SizedBox(width: 2),
                        Flexible(
                          child: AnimatedContainer(
                            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            margin: EdgeInsets.symmetric(horizontal: angosta ? 1 : 0),
                            width: angosta ? 8 : 18,
                            // Un gasto chico deja al menos una marca; el cero no.
                            height: v == 0 ? 0 : math.max(3, (alto - pie - 18) * v / tope),
                            decoration: BoxDecoration(
                              color: colores[j].withValues(alpha: elegida == null || elegida == i ? 1 : .38),
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                            ),
                          ),
                        ),
                      ],
                    ]),
                    Container(height: 1, color: c.outline),
                    SizedBox(
                      height: pie - 1,
                      child: i % cada == 0 || i == elegida && angosta
                          ? OverflowBox(
                              maxWidth: 60,
                              child: Text(
                                angosta && elegida != null && i != elegida && (i - elegida!).abs() < 3 ? '' : d.nombre,
                                textScaler: etiquetas,
                                softWrap: false,
                                style: t.textTheme.bodySmall!
                                    .copyWith(color: i == elegida ? c.onSurface : null)
                                    .grosor(i == elegida ? 700 : 400),
                              ),
                            )
                          : null,
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// Punto de color y nombre, para saber qué es cada columna.
class Leyenda extends StatelessWidget {
  final Map<String, Color> series;
  const Leyenda(this.series, {super.key});

  @override
  Widget build(BuildContext context) => Wrap(spacing: 16, runSpacing: 4, children: [
        for (final MapEntry(key: nombre, value: color) in series.entries)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(nombre, style: Theme.of(context).textTheme.bodySmall),
          ]),
      ]);
}

/// Mosaico del gasto: entre más se gastó, más grande y más intenso el cuadro.
class Mosaico extends StatelessWidget {
  final List<MapEntry<String, int>> partes;
  final IconData Function(String) icono;
  final String Function(String) nombre;
  final ValueChanged<String> alTocar;
  final double alto;
  const Mosaico({
    super.key, required this.partes, required this.icono, required this.nombre, required this.alTocar, this.alto = 224,
  });

  static const _otros = '\u0000';

  /// Reparte el espacio partiendo siempre el lado más largo.
  static List<Rect> repartir(List<int> v, Rect r) {
    if (v.isEmpty) return const [];
    if (v.length == 1) return [r];
    final total = v.fold<int>(0, (a, b) => a + b);
    var corte = 1, suma = v.first;
    while (corte < v.length - 1 && suma + v[corte] / 2 < total / 2) {
      suma += v[corte++];
    }
    final f = suma / total;
    final (a, b) = r.width >= r.height
        ? (Rect.fromLTWH(r.left, r.top, r.width * f, r.height), Rect.fromLTRB(r.left + r.width * f, r.top, r.right, r.bottom))
        : (Rect.fromLTWH(r.left, r.top, r.width, r.height * f), Rect.fromLTRB(r.left, r.top + r.height * f, r.right, r.bottom));
    return [...repartir(v.sublist(0, corte), a), ...repartir(v.sublist(corte), b)];
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), pasos = Tonos.de(context).pasos;
    final total = partes.fold<int>(0, (a, b) => a + b.value);
    // Lo que no alcanza para leerse va junto.
    var l = partes.take(5).where((p) => p.value > total * .035).toList();
    final resto = total - l.fold<int>(0, (a, b) => a + b.value);
    if (resto > 0) l = [...l, MapEntry(_otros, resto)];
    return LayoutBuilder(builder: (context, c) {
      final cuadros = repartir([for (final p in l) p.value], Rect.fromLTWH(0, 0, c.maxWidth, alto));
      return SizedBox(
        height: alto,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(children: [
            for (final (i, p) in l.indexed)
              Positioned.fromRect(
                rect: cuadros[i],
                child: Padding(
                  padding: const EdgeInsets.all(1),
                  child: _cuadro(t, p, pasos[p.key == _otros ? 5 : i], cuadros[i].size, (p.value * 100 / total).round()),
                ),
              ),
          ]),
        ),
      );
    });
  }

  Widget _cuadro(ThemeData t, MapEntry<String, int> p, Color fondo, Size s, int parte) {
    final otros = p.key == _otros;
    final tinta = fondo.computeLuminance() > .28 ? const Color(0xFF1E2421) : const Color(0xFFFFFFFF);
    final n = otros ? 'Lo demás' : nombre(p.key);
    return Semantics(
      label: '$n, ${dinero(p.value)}, $parte por ciento',
      button: !otros,
      excludeSemantics: true,
      onTap: otros ? null : () => alTocar(p.key),
      child: Material(
        color: fondo,
        child: InkWell(
          onTap: otros ? null : () => alTocar(p.key),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: LayoutBuilder(builder: (context, c) {
              final escala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);
              final linea = escala.scale(14) * 1.5;
              final cabeTexto = c.maxWidth >= 54 && c.maxHeight >= linea * 2;
              final icono = Icon(otros ? Iconos.grupo : this.icono(p.key), size: 22, color: tinta);
              if (!cabeTexto) return c.maxWidth < 20 || c.maxHeight < 20 ? const SizedBox() : Center(child: FittedBox(child: icono));
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (c.maxHeight >= linea * 2 + 26) icono,
                const Spacer(),
                Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, textScaler: escala, style: t.textTheme.bodyMedium!.copyWith(color: tinta).grosor(600)),
                FittedBox(
                  child: Text('${dinero(p.value)}  $parte%', textScaler: escala, style: t.textTheme.bodyMedium!.monto.copyWith(color: tinta)),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

/// Barra horizontal de avance.
class Barra extends StatelessWidget {
  final double avance;
  final Color color;
  const Barra(this.avance, {super.key, required this.color});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Container(
          height: 8,
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: avance.clamp(.015, 1),
            child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
          ),
        ),
      );
}
