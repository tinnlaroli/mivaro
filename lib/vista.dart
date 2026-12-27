import 'package:flutter/material.dart';

import 'datos.dart';

/// Preferencias que cambian cómo se ve toda la app.
final temaElegido = ValueNotifier(ThemeMode.system);
final montosOcultos = ValueNotifier(false);

/// Pide la huella o el PIN al abrir.
final candadoPuesto = ValueNotifier(false);

const temas = {'sistema': ThemeMode.system, 'claro': ThemeMode.light, 'oscuro': ThemeMode.dark};

/// Monto para mostrar, o puntos si se eligió ocultarlos.
String dinero(int centavos) => montosOcultos.value ? r'$ ••••' : pesos(centavos);

/// Monto corto para los ejes: $12 mil.
String corto(int centavos) {
  if (montosOcultos.value) return '••';
  final p = centavos.abs() / 100, signo = centavos < 0 ? '-' : '';
  String n(double x) => x >= 10 || x == x.roundToDouble() ? x.toStringAsFixed(0) : x.toStringAsFixed(1);
  if (p >= 999500) return '$signo\$${n(p / 1e6)} M';
  if (p >= 1000) return '$signo\$${n(p / 1000)} mil';
  return '$signo\$${p.toStringAsFixed(0)}';
}
