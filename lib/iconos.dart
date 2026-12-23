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
  static const inicio = IconData(0xe2c2, fontFamily: _p);
  static const movimientos = IconData(0xe3ec, fontFamily: _p);
  static const mes = IconData(0xe150, fontFamily: _p);
  static const ver = IconData(0xe220, fontFamily: _p);
  static const ocultar = IconData(0xe224, fontFamily: _p);
  static const buscar = IconData(0xe30c, fontFamily: _p);
  static const filtro = IconData(0xe266, fontFamily: _p);
  static const claro = IconData(0xe472, fontFamily: _p);
  static const oscuro = IconData(0xe330, fontFamily: _p);
  static const borrarCifra = IconData(0xe0ae, fontFamily: _p, matchTextDirection: true);
  static const aviso = IconData(0xe0ce, fontFamily: _p);
  static const banco = IconData(0xe0b4, fontFamily: _p);
  static const excel = IconData(0xeb6c, fontFamily: _p);
  static const bajar = IconData(0xe20c, fontFamily: _p);
  static const informacion = IconData(0xe2ce, fontFamily: _p);
  static const codigo = IconData(0xe1bc, fontFamily: _p);
  static const persona = IconData(0xe4c2, fontFamily: _p);
  static const limite = IconData(0xe628, fontFamily: _p);
  static const entro = IconData(0xe028, fontFamily: _p);
  static const salio = IconData(0xe030, fontFamily: _p);
  static const grupo = IconData(0xe466, fontFamily: _p);
  static const nota = IconData(0xe348, fontFamily: _p);
  static const tarjetas = IconData(0xe68a, fontFamily: _p);
  static const tarjeta = IconData(0xe1d2, fontFamily: _p);
  static const ahorro = IconData(0xea04, fontFamily: _p);
  static const efectivo = IconData(0xe588, fontFamily: _p);
  static const pasar = IconData(0xe0a0, fontFamily: _p);
  static const actualizar = IconData(0xe094, fontFamily: _p);
  static const leer = IconData(0xe40c, fontFamily: _p);

  /// Nombres que se guardan en la base para categorías y grupos.
  static const porNombre = {
    'airplane': IconData(0xe002, fontFamily: _p),
    'backpack': IconData(0xe922, fontFamily: _p),
    'books': IconData(0xe758, fontFamily: _p),
    'briefcase': IconData(0xe0ee, fontFamily: _p),
    'buildings': IconData(0xe102, fontFamily: _p),
    'bus': IconData(0xe106, fontFamily: _p),
    'calendar': calendario,
    'car': IconData(0xe112, fontFamily: _p),
    'coins': IconData(0xe78e, fontFamily: _p),
    'confetti': IconData(0xe81a, fontFamily: _p),
    'device-mobile': telefono,
    'fork-knife': IconData(0xe262, fontFamily: _p),
    'gift': IconData(0xe276, fontFamily: _p),
    'graduation-cap': IconData(0xe62c, fontFamily: _p),
    'hand-coins': IconData(0xea8c, fontFamily: _p),
    'heart': IconData(0xe2a8, fontFamily: _p),
    'house-line': IconData(0xe2c4, fontFamily: _p),
    'identification-card': IconData(0xe2c8, fontFamily: _p),
    'lightning': IconData(0xe2de, fontFamily: _p),
    'money': IconData(0xe588, fontFamily: _p),
    'package': IconData(0xe390, fontFamily: _p),
    'paw-print': IconData(0xe648, fontFamily: _p),
    'piggy-bank': IconData(0xea04, fontFamily: _p),
    'pill': IconData(0xe700, fontFamily: _p),
    'shopping-cart': IconData(0xe41e, fontFamily: _p),
    'storefront': IconData(0xe470, fontFamily: _p),
    't-shirt': IconData(0xe670, fontFamily: _p),
    'taxi': IconData(0xe902, fontFamily: _p),
    'tree': IconData(0xe6da, fontFamily: _p),
    'trend-up': IconData(0xe4ae, fontFamily: _p),
    'wrench': IconData(0xe5d4, fontFamily: _p),
  };

  /// Lo que no tiene icono propio, como una categoría que llegó de la hoja, usa una etiqueta.
  static IconData de(String? nombre) => porNombre[nombre] ?? etiqueta;
}
