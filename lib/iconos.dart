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
  static const cuadrar = IconData(0xe750, fontFamily: _p);
  static const pregunta = IconData(0xe3e8, fontFamily: _p);
  static const pasar = IconData(0xe0a0, fontFamily: _p);
  static const actualizar = IconData(0xe094, fontFamily: _p);
  static const cripto = IconData(0xe618, fontFamily: _p);
  static const accion = IconData(0xe156, fontFamily: _p);
  static const fondo = IconData(0xe15a, fontFamily: _p);
  static const otraInversion = IconData(0xe78e, fontFamily: _p);
  static const leer = IconData(0xe40c, fontFamily: _p);
  static const meta = IconData(0xe47c, fontFamily: _p);
  static const repetir = IconData(0xe3f6, fontFamily: _p);
  static const fin = IconData(0xe67e, fontFamily: _p);
  static const huella = IconData(0xe23e, fontFamily: _p);
  static const candado = IconData(0xe2fe, fontFamily: _p);
  static const guardar = IconData(0xe248, fontFamily: _p);
  static const saltar = IconData(0xe5a6, fontFamily: _p);
  static const apartar = IconData(0xee82, fontFamily: _p);
  static const sacar = IconData(0xee80, fontFamily: _p);
  static const acomodar = IconData(0xeae2, fontFamily: _p);
  static const csv = IconData(0xeb1c, fontFamily: _p);

  /// Nombres que se guardan en la base para categorías y grupos.
  static const porNombre = {
    'airplane': IconData(0xe002, fontFamily: _p),
    'armchair': IconData(0xe012, fontFamily: _p),
    'baby': IconData(0xe774, fontFamily: _p),
    'backpack': IconData(0xe922, fontFamily: _p),
    'bank': IconData(0xe0b4, fontFamily: _p),
    'barbell': IconData(0xe0b6, fontFamily: _p),
    'basket': IconData(0xe964, fontFamily: _p),
    'bed': IconData(0xe0cc, fontFamily: _p),
    'beer-stein': IconData(0xeb62, fontFamily: _p),
    'bicycle': IconData(0xe0d6, fontFamily: _p),
    'books': IconData(0xe758, fontFamily: _p),
    'bread': IconData(0xe81c, fontFamily: _p),
    'briefcase': IconData(0xe0ee, fontFamily: _p),
    'buildings': IconData(0xe102, fontFamily: _p),
    'bus': IconData(0xe106, fontFamily: _p),
    'cake': IconData(0xe780, fontFamily: _p),
    'calendar': IconData(0xe108, fontFamily: _p),
    'camera': IconData(0xe10e, fontFamily: _p),
    'car': IconData(0xe112, fontFamily: _p),
    'carrot': IconData(0xed38, fontFamily: _p),
    'cat': IconData(0xe748, fontFamily: _p),
    'chart-line-up': IconData(0xe156, fontFamily: _p),
    'church': IconData(0xecea, fontFamily: _p),
    'coffee': IconData(0xe1c2, fontFamily: _p),
    'coins': IconData(0xe78e, fontFamily: _p),
    'confetti': IconData(0xe81a, fontFamily: _p),
    'cooking-pot': IconData(0xe764, fontFamily: _p),
    'device-mobile': IconData(0xe1e0, fontFamily: _p),
    'dog': IconData(0xe74a, fontFamily: _p),
    'dress': IconData(0xea7e, fontFamily: _p),
    'drop': IconData(0xe210, fontFamily: _p),
    'egg': IconData(0xe812, fontFamily: _p),
    'eyeglasses': IconData(0xe7ba, fontFamily: _p),
    'film-slate': IconData(0xe8c2, fontFamily: _p),
    'first-aid': IconData(0xe56e, fontFamily: _p),
    'fish': IconData(0xe728, fontFamily: _p),
    'flower': IconData(0xe75e, fontFamily: _p),
    'folders': IconData(0xe260, fontFamily: _p),
    'fork-knife': IconData(0xe262, fontFamily: _p),
    'game-controller': IconData(0xe26e, fontFamily: _p),
    'gas-pump': IconData(0xe768, fontFamily: _p),
    'gift': IconData(0xe276, fontFamily: _p),
    'globe': IconData(0xe288, fontFamily: _p),
    'graduation-cap': IconData(0xe62c, fontFamily: _p),
    'hamburger': IconData(0xe790, fontFamily: _p),
    'hammer': IconData(0xe80e, fontFamily: _p),
    'hand-coins': IconData(0xea8c, fontFamily: _p),
    'handbag': IconData(0xe29c, fontFamily: _p),
    'headphones': IconData(0xe2a6, fontFamily: _p),
    'heart': IconData(0xe2a8, fontFamily: _p),
    'heartbeat': IconData(0xe2ac, fontFamily: _p),
    'house-line': IconData(0xe2c4, fontFamily: _p),
    'ice-cream': IconData(0xe804, fontFamily: _p),
    'identification-card': IconData(0xe2c8, fontFamily: _p),
    'island': IconData(0xee06, fontFamily: _p),
    'key': IconData(0xe2d6, fontFamily: _p),
    'laptop': IconData(0xe586, fontFamily: _p),
    'lightning': IconData(0xe2de, fontFamily: _p),
    'money': IconData(0xe588, fontFamily: _p),
    'motorcycle': IconData(0xe80a, fontFamily: _p),
    'mountains': IconData(0xe7ae, fontFamily: _p),
    'music-notes': IconData(0xe340, fontFamily: _p),
    'package': IconData(0xe390, fontFamily: _p),
    'paint-brush': IconData(0xe6f0, fontFamily: _p),
    'paw-print': IconData(0xe648, fontFamily: _p),
    'percent': IconData(0xe3b6, fontFamily: _p),
    'piggy-bank': IconData(0xea04, fontFamily: _p),
    'pill': IconData(0xe700, fontFamily: _p),
    'pizza': IconData(0xe796, fontFamily: _p),
    'plant': IconData(0xebae, fontFamily: _p),
    'popcorn': IconData(0xeb4e, fontFamily: _p),
    'receipt': IconData(0xe3ec, fontFamily: _p),
    'scales': IconData(0xe750, fontFamily: _p),
    'scissors': IconData(0xeae0, fontFamily: _p),
    'shield-check': IconData(0xe40c, fontFamily: _p),
    'shopping-cart': IconData(0xe41e, fontFamily: _p),
    'shower': IconData(0xe776, fontFamily: _p),
    'sneaker': IconData(0xe80c, fontFamily: _p),
    'soccer-ball': IconData(0xe716, fontFamily: _p),
    'sparkle': IconData(0xe6a2, fontFamily: _p),
    'star': IconData(0xe46a, fontFamily: _p),
    'stethoscope': IconData(0xe7ea, fontFamily: _p),
    'storefront': IconData(0xe470, fontFamily: _p),
    't-shirt': IconData(0xe670, fontFamily: _p),
    'tag': IconData(0xe478, fontFamily: _p),
    'taxi': IconData(0xe902, fontFamily: _p),
    'television': IconData(0xe754, fontFamily: _p),
    'tent': IconData(0xe8ba, fontFamily: _p),
    'ticket': IconData(0xe490, fontFamily: _p),
    'tooth': IconData(0xe9cc, fontFamily: _p),
    'train': IconData(0xe496, fontFamily: _p),
    'tree': IconData(0xe6da, fontFamily: _p),
    'trend-up': IconData(0xe4ae, fontFamily: _p),
    'trophy': IconData(0xe67e, fontFamily: _p),
    'umbrella': IconData(0xe684, fontFamily: _p),
    'users': IconData(0xe4d6, fontFamily: _p),
    'washing-machine': IconData(0xede8, fontFamily: _p),
    'wifi-high': IconData(0xe4ea, fontFamily: _p),
    'wrench': IconData(0xe5d4, fontFamily: _p),
  };

  /// Los de [porNombre] por tema, para elegir. El texto lo lee TalkBack.
  static const temas = {
    'Comida': {
      'fork-knife': 'Cubiertos',
      'shopping-cart': 'Carrito',
      'basket': 'Canasta',
      'bread': 'Pan',
      'egg': 'Huevo',
      'carrot': 'Zanahoria',
      'fish': 'Pescado',
      'pizza': 'Pizza',
      'hamburger': 'Hamburguesa',
      'cooking-pot': 'Olla',
      'coffee': 'Café',
      'beer-stein': 'Cerveza',
      'ice-cream': 'Helado',
      'cake': 'Pastel',
    },
    'Casa': {
      'house-line': 'Casa',
      'lightning': 'Luz',
      'drop': 'Agua',
      'wifi-high': 'Internet',
      'device-mobile': 'Celular',
      'television': 'Televisión',
      'bed': 'Cama',
      'armchair': 'Sillón',
      'shower': 'Regadera',
      'washing-machine': 'Lavadora',
      'wrench': 'Llave de tuercas',
      'hammer': 'Martillo',
      'key': 'Llave',
      'plant': 'Planta',
      'tree': 'Árbol',
    },
    'Transporte y viajes': {
      'bus': 'Camión',
      'taxi': 'Taxi',
      'car': 'Auto',
      'gas-pump': 'Gasolina',
      'motorcycle': 'Moto',
      'bicycle': 'Bicicleta',
      'train': 'Tren',
      'airplane': 'Avión',
      'island': 'Playa',
      'mountains': 'Montañas',
      'tent': 'Campamento',
      'globe': 'Mundo',
    },
    'Salud y personal': {
      'pill': 'Medicina',
      'first-aid': 'Botiquín',
      'stethoscope': 'Doctor',
      'heartbeat': 'Pulso',
      'tooth': 'Dentista',
      'eyeglasses': 'Lentes',
      'barbell': 'Ejercicio',
      'scissors': 'Tijeras',
      'sparkle': 'Belleza',
      't-shirt': 'Ropa',
      'dress': 'Vestido',
      'sneaker': 'Tenis',
      'handbag': 'Bolsa',
    },
    'Familia y gustos': {
      'users': 'Personas',
      'heart': 'Corazón',
      'baby': 'Bebé',
      'dog': 'Perro',
      'cat': 'Gato',
      'paw-print': 'Huella',
      'gift': 'Regalo',
      'confetti': 'Fiesta',
      'flower': 'Flor',
      'church': 'Iglesia',
      'music-notes': 'Música',
      'headphones': 'Audífonos',
      'film-slate': 'Cine',
      'popcorn': 'Palomitas',
      'ticket': 'Boleto',
      'game-controller': 'Videojuegos',
      'soccer-ball': 'Futbol',
      'camera': 'Cámara',
      'paint-brush': 'Arte',
      'star': 'Estrella',
      'trophy': 'Trofeo',
    },
    'Escuela y trabajo': {
      'graduation-cap': 'Graduación',
      'backpack': 'Mochila',
      'books': 'Libros',
      'laptop': 'Computadora',
      'briefcase': 'Portafolio',
      'buildings': 'Oficinas',
      'storefront': 'Tienda',
      'package': 'Paquete',
      'identification-card': 'Identificación',
      'calendar': 'Calendario',
      'folders': 'Carpetas',
      'scales': 'Leyes',
    },
    'Dinero': {
      'money': 'Billete',
      'coins': 'Monedas',
      'hand-coins': 'Recibir dinero',
      'piggy-bank': 'Alcancía',
      'bank': 'Banco',
      'trend-up': 'Rendimientos',
      'chart-line-up': 'Inversión',
      'percent': 'Intereses',
      'receipt': 'Recibo',
      'shield-check': 'Seguro',
      'tag': 'Etiqueta',
      'umbrella': 'Imprevistos',
    },
  };

  /// Lo que no tiene icono propio, como una categoría que llegó de la hoja, usa una etiqueta.
  static IconData de(String? nombre) => porNombre[nombre] ?? etiqueta;
}
