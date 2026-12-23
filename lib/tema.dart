import 'package:flutter/material.dart';

import 'iconos.dart';

/// Colores con significado propio, además de los de Material. Ver DESIGN.md.
/// Cada uno trae un tono de relleno (iconos, barras) y otro legible como texto.
class Tonos extends ThemeExtension<Tonos> {
  final Color gasto, gastoTexto, ahorro, ahorroTexto;

  /// Encabezado del saldo: su fondo, su texto y su texto secundario.
  final Color panel, enPanel, enPanelSuave;

  /// Del gasto más grande al más chico, para el mosaico. Es un solo color que se aclara.
  final List<Color> pasos;
  const Tonos({
    required this.gasto, required this.gastoTexto, required this.ahorro, required this.ahorroTexto,
    required this.panel, required this.enPanel, required this.enPanelSuave, required this.pasos,
  });

  static const claro = Tonos(
    gasto: Color(0xFFC98268), gastoTexto: Color(0xFF98492D), ahorro: Color(0xFFC8A030), ahorroTexto: Color(0xFF75590C),
    panel: Color(0xFF2D6B4A), enPanel: Colors.white, enPanelSuave: Color(0xFFDBE8DF),
    pasos: [Color(0xFF98492D), Color(0xFFAF6146), Color(0xFFD0917A), Color(0xFFDFAE9B), Color(0xFFECCBBE), Color(0xFFF3DDD4)],
  );
  static const oscuro = Tonos(
    gasto: Color(0xFFEBB19B), gastoTexto: Color(0xFFEBB19B), ahorro: Color(0xFFE3C467), ahorroTexto: Color(0xFFE3C467),
    panel: Color(0xFF1E3D2D), enPanel: Color(0xFFF1F5F2), enPanelSuave: Color(0xFFAFC9BA),
    pasos: [Color(0xFFEBB19B), Color(0xFFD0917A), Color(0xFF8F5642), Color(0xFF734435), Color(0xFF58362B), Color(0xFF432C25)],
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
          panel: Color.lerp(panel, o.panel, t)!,
          enPanel: Color.lerp(enPanel, o.enPanel, t)!,
          enPanelSuave: Color.lerp(enPanelSuave, o.enPanelSuave, t)!,
          pasos: [for (var i = 0; i < pasos.length; i++) Color.lerp(pasos[i], o.pasos[i], t)!],
        );
}

/// Colores para reconocer cada tarjeta. Sobre todos se lee el texto blanco.
const coloresTarjeta = {
  'azul': Color(0xFF274F7A),
  'verde': Color(0xFF2D6B4A),
  'morado': Color(0xFF5B3F80),
  'vino': Color(0xFF7D2E43),
  'terracota': Color(0xFF98492D),
  'mostaza': Color(0xFF75590C),
  'grafito': Color(0xFF353E3A),
};
Color colorTarjeta(String nombre) => coloresTarjeta[nombre] ?? coloresTarjeta['azul']!;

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

final _boton = ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
  shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
);

ThemeData tema(Brightness b) {
  final claro = b == Brightness.light;
  final c = ColorScheme.fromSeed(seedColor: const Color(0xFF2D6B4A), brightness: b).copyWith(
    primary: claro ? const Color(0xFF2D6B4A) : const Color(0xFF93CFAE),
    secondaryContainer: claro ? const Color(0xFFDBE8DF) : const Color(0xFF2B4537),
    onSecondaryContainer: claro ? const Color(0xFF1C4A32) : const Color(0xFFCFE8DA),
    surfaceContainer: claro ? const Color(0xFFF1EDE4) : const Color(0xFF1A221E),
    surfaceContainerLow: claro ? const Color(0xFFFDFCFA) : const Color(0xFF1A221E),
    surfaceContainerHigh: claro ? Colors.white : const Color(0xFF2B362F),
    onPrimary: claro ? Colors.white : const Color(0xFF0E2418),
    secondary: claro ? const Color(0xFF587C68) : const Color(0xFFA9C8B6),
    onSecondary: claro ? Colors.white : const Color(0xFF14241B),
    surface: claro ? const Color(0xFFFAF8F4) : const Color(0xFF141A17),
    onSurface: claro ? const Color(0xFF1E2421) : const Color(0xFFE9EEEA),
    onSurfaceVariant: claro ? const Color(0xFF525E58) : const Color(0xFFAEBBB3),
    surfaceContainerLowest: claro ? Colors.white : const Color(0xFF1D2521),
    surfaceContainerHighest: claro ? const Color(0xFFEBE6DB) : const Color(0xFF2A342E),
    outline: claro ? const Color(0xFF7C887F) : const Color(0xFF7D8B83),
    outlineVariant: claro ? const Color(0xFFE3DDD2) : const Color(0xFF313C36),
  );
  final base = Typography.englishLike2021.apply(fontFamily: 'Manrope', bodyColor: c.onSurface, displayColor: c.onSurface);
  TextStyle marca(TextStyle? s) => s!.copyWith(fontFamily: 'Quicksand', letterSpacing: -.015 * s.fontSize!).grosor(700);
  final letra = base.copyWith(
    displayMedium: base.displayMedium!.monto,
    headlineMedium: base.headlineMedium!.monto,
    headlineSmall: marca(base.headlineSmall),
    titleLarge: marca(base.titleLarge),
    titleMedium: base.titleMedium!.grosor(600),
    bodyLarge: base.bodyLarge!.grosor(400),
    bodyMedium: base.bodyMedium!.grosor(400),
    bodySmall: base.bodySmall!.copyWith(color: c.onSurfaceVariant).grosor(400),
    labelLarge: base.labelLarge!.grosor(600),
    labelMedium: base.labelMedium!.grosor(500),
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
    segmentedButtonTheme: SegmentedButtonThemeData(
      selectedIcon: const Icon(Iconos.listo),
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, 48)),
        shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        side: WidgetStatePropertyAll(BorderSide(color: c.outlineVariant)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(style: _boton),
    outlinedButtonTheme: OutlinedButtonThemeData(style: _boton),
    textButtonTheme: TextButtonThemeData(style: _boton),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: c.outlineVariant),
      backgroundColor: c.surfaceContainerLowest,
      selectedColor: c.secondaryContainer,
      labelStyle: letra.labelLarge,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: c.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surfaceContainer,
      indicatorColor: c.secondaryContainer,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => letra.labelMedium!.grosor(s.contains(WidgetState.selected) ? 700 : 500).copyWith(color: c.onSurface),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: c.surfaceContainerLow, showDragHandle: true),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dividerTheme: DividerThemeData(color: c.outlineVariant, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceContainerLowest,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.outlineVariant)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: c.primary, foregroundColor: c.onPrimary),
    extensions: [claro ? Tonos.claro : Tonos.oscuro],
  );
}
