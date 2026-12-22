import 'package:flutter/material.dart';

import 'iconos.dart';

/// Colores con significado propio, además de los de Material. Ver DESIGN.md.
/// Cada uno trae un tono de relleno (iconos, barras) y otro legible como texto.
class Tonos extends ThemeExtension<Tonos> {
  final Color gasto, gastoTexto, ahorro, ahorroTexto;
  const Tonos({required this.gasto, required this.gastoTexto, required this.ahorro, required this.ahorroTexto});

  static const claro = Tonos(
    gasto: Color(0xFFC98268), gastoTexto: Color(0xFF98492D), ahorro: Color(0xFFC8A030), ahorroTexto: Color(0xFF75590C),
  );
  static const oscuro = Tonos(
    gasto: Color(0xFFEBB19B), gastoTexto: Color(0xFFEBB19B), ahorro: Color(0xFFE3C467), ahorroTexto: Color(0xFFE3C467),
  );

  static Tonos de(BuildContext c) => Theme.of(c).extension<Tonos>()!;

  @override
  Tonos copyWith() => this;

  @override
  Tonos lerp(Tonos? o, double t) => o == null
      ? this
      : Tonos(
          gasto: Color.lerp(gasto, o.gasto, t)!,
          gastoTexto: Color.lerp(gastoTexto, o.gastoTexto, t)!,
          ahorro: Color.lerp(ahorro, o.ahorro, t)!,
          ahorroTexto: Color.lerp(ahorroTexto, o.ahorroTexto, t)!,
        );
}

/// Las letras son variables: el grosor se pide con el eje `wght`, no solo con fontWeight.
extension Letra on TextStyle {
  TextStyle grosor(int w) =>
      copyWith(fontWeight: FontWeight.values[w ~/ 100 - 1], fontVariations: [FontVariation('wght', w.toDouble())]);

  /// Montos: cifras del mismo ancho para que los decimales queden alineados.
  TextStyle get monto => copyWith(
        fontFamily: 'Manrope',
        letterSpacing: 0,
        fontFeatures: const [FontFeature.tabularFigures(), FontFeature.liningFigures()],
      ).grosor(700);
}

ThemeData tema(Brightness b) {
  final claro = b == Brightness.light;
  final c = ColorScheme.fromSeed(seedColor: const Color(0xFF2D6B4A), brightness: b).copyWith(
    primary: claro ? const Color(0xFF2D6B4A) : const Color(0xFF93CFAE),
    onPrimary: claro ? Colors.white : const Color(0xFF0E2418),
    secondary: claro ? const Color(0xFF587C68) : const Color(0xFFA9C8B6),
    onSecondary: claro ? Colors.white : const Color(0xFF14241B),
    surface: claro ? const Color(0xFFFAF8F4) : const Color(0xFF141A17),
    onSurface: claro ? const Color(0xFF1E2421) : const Color(0xFFE9EEEA),
    onSurfaceVariant: claro ? const Color(0xFF525E58) : const Color(0xFFAEBBB3),
    surfaceContainerLowest: claro ? Colors.white : const Color(0xFF1D2521),
    surfaceContainerHighest: claro ? Colors.white : const Color(0xFF1D2521),
    outline: claro ? const Color(0xFF7C887F) : const Color(0xFF7D8B83),
    outlineVariant: claro ? const Color(0xFFE3DDD2) : const Color(0xFF313C36),
  );
  final base = Typography.englishLike2021.apply(fontFamily: 'Manrope', bodyColor: c.onSurface, displayColor: c.onSurface);
  TextStyle marca(TextStyle? s) => s!.copyWith(fontFamily: 'Quicksand', letterSpacing: -.015 * s.fontSize!).grosor(700);
  final letra = base.copyWith(
    displayMedium: base.displayMedium!.monto,
    headlineSmall: marca(base.headlineSmall),
    titleLarge: marca(base.titleLarge),
    titleMedium: base.titleMedium!.grosor(600),
    bodyLarge: base.bodyLarge!.grosor(400),
    bodyMedium: base.bodyMedium!.grosor(400),
    bodySmall: base.bodySmall!.copyWith(color: c.onSurfaceVariant).grosor(400),
    labelLarge: base.labelLarge!.grosor(600),
  );
  return ThemeData(
    colorScheme: c,
    textTheme: letra,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: c.surface,
    appBarTheme: AppBarTheme(backgroundColor: c.surface, scrolledUnderElevation: 0, titleTextStyle: letra.titleLarge),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(Iconos.volver),
      closeButtonIconBuilder: (_) => const Icon(Iconos.cerrar),
    ),
    segmentedButtonTheme: const SegmentedButtonThemeData(selectedIcon: Icon(Iconos.listo)),
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: c.primary, foregroundColor: c.onPrimary),
    extensions: [claro ? Tonos.claro : Tonos.oscuro],
  );
}
