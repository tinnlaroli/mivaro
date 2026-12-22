import 'package:flutter/widgets.dart';

/// Phosphor Fill, el único paquete de iconos de la app. Códigos de https://phosphoricons.com (versión 2.1).
/// Al compilar solo se incluyen los que aparecen aquí.
abstract final class Iconos {
  static const _p = 'Phosphor';

  static const ajustes = IconData(0xe270, fontFamily: _p);
  static const agregar = IconData(0xe3d6, fontFamily: _p);
  static const editar = IconData(0xe3b4, fontFamily: _p);
  static const borrar = IconData(0xe4a6, fontFamily: _p);
  static const cerrar = IconData(0xe4f8, fontFamily: _p);
  static const listo = IconData(0xe184, fontFamily: _p);
  static const falta = IconData(0xe4e2, fontFamily: _p);
  static const volver = IconData(0xe058, fontFamily: _p, matchTextDirection: true);
  static const izquierda = IconData(0xe138, fontFamily: _p);
  static const derecha = IconData(0xe13a, fontFamily: _p);
  static const abajo = IconData(0xe136, fontFamily: _p);
  static const arriba = IconData(0xe13c, fontFamily: _p);
  static const calendario = IconData(0xe10a, fontFamily: _p);
  static const sinAvisos = IconData(0xe0d4, fontFamily: _p);
  static const hoja = IconData(0xe476, fontFamily: _p);
  static const telefono = IconData(0xe1e0, fontFamily: _p);
  static const nubeLista = IconData(0xe1b0, fontFamily: _p);
  static const nubeSubir = IconData(0xe1ae, fontFamily: _p);
  static const nubeFalla = IconData(0xea96, fontFamily: _p);
  static const etiqueta = IconData(0xe478, fontFamily: _p);

  /// Nombres que se guardan en la base para categorías y grupos.
  static const porNombre = {
    'backpack': IconData(0xe922, fontFamily: _p),
    'briefcase': IconData(0xe0ee, fontFamily: _p),
    'bus': IconData(0xe106, fontFamily: _p),
    'coins': IconData(0xe78e, fontFamily: _p),
    'confetti': IconData(0xe81a, fontFamily: _p),
    'device-mobile': telefono,
    'fork-knife': IconData(0xe262, fontFamily: _p),
    'gift': IconData(0xe276, fontFamily: _p),
    'graduation-cap': IconData(0xe62c, fontFamily: _p),
    'house-line': IconData(0xe2c4, fontFamily: _p),
    'money': IconData(0xe588, fontFamily: _p),
    'package': IconData(0xe390, fontFamily: _p),
    'pill': IconData(0xe700, fontFamily: _p),
    'shopping-cart': IconData(0xe41e, fontFamily: _p),
    'storefront': IconData(0xe470, fontFamily: _p),
    'taxi': IconData(0xe902, fontFamily: _p),
    'trend-up': IconData(0xe4ae, fontFamily: _p),
    'wrench': IconData(0xe5d4, fontFamily: _p),
  };

  /// Lo que no tiene icono propio, como una categoría que llegó de la hoja, usa una etiqueta.
  static IconData de(String? nombre) => porNombre[nombre] ?? etiqueta;
}
