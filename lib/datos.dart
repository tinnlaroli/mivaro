import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _canal = MethodChannel('mivaro');

/// Llamadas a la parte nativa, donde viven los datos, la detección y la sincronización.
class Nativo {
  static Future<Estado> estado() async =>
      Estado(jsonDecode((await _canal.invokeMethod<String>('estado'))!) as Map<String, dynamic>);
  static Future<String?> ruta() => _canal.invokeMethod<String>('ruta');
  static Future<void> guardar(Mov m) => _canal.invokeMethod('guardar', jsonEncode(m.aJson()));
  static Future<void> borrar(String id) => _canal.invokeMethod('borrar', id);
  static Future<bool> aprobar(int aviso, [Mov? m]) async =>
      await _canal.invokeMethod<bool>('aprobar', jsonEncode({'aviso': aviso, if (m != null) 'mov': m.aJson()})) ?? false;
  static Future<void> ignorar(int aviso) => _canal.invokeMethod('ignorar', aviso);
  static Future<void> recuperar(int aviso) => _canal.invokeMethod('recuperar', aviso);

  static Future<void> guardarCuenta(Cuenta c) => _canal.invokeMethod('guardarCuenta', jsonEncode(c.aJson()));
  static Future<void> quitarCuenta(String id) => _canal.invokeMethod('quitarCuenta', id);
  static Future<void> ordenarCuentas(List<String> ids) => _canal.invokeMethod('ordenarCuentas', jsonEncode(ids));
  static Future<void> pasar(String de, String a, int centavos) =>
      _canal.invokeMethod('pasar', jsonEncode({'de': de, 'a': a, 'centavos': centavos}));

  static Future<void> guardarRubro(Rubro r) => _canal.invokeMethod('guardarRubro', jsonEncode(r.aJson()));

  /// [destino] es el id de a dónde pasan sus movimientos; vacío si no tiene, o para dejarlos sin grupo.
  static Future<void> borrarRubro(Rubro r, String destino) =>
      _canal.invokeMethod('borrarRubro', jsonEncode({'id': r.id, 'tipo': r.tipo, 'destino': destino}));

  /// Con 0 se quita el límite.
  static Future<void> limite(String categoria, int centavos) =>
      _canal.invokeMethod('limite', jsonEncode({'categoria': categoria, 'centavos': centavos}));
  static Future<String?> tema() => _canal.invokeMethod<String>('tema');
  static Future<void> ocultar(bool si) => _canal.invokeMethod('ocultar', si);
  static Future<bool> elegirArchivo() async => await _canal.invokeMethod<bool>('elegirArchivo') ?? false;
  static Future<Archivo> leerArchivo() async =>
      Archivo(jsonDecode((await _canal.invokeMethod<String>('leerArchivo'))!) as Map<String, dynamic>);
  static Future<int> importar() async => await _canal.invokeMethod<int>('importar') ?? 0;
  static Future<List<Map<String, dynamic>>> apps() async =>
      (jsonDecode((await _canal.invokeMethod<String>('apps'))!) as List).cast<Map<String, dynamic>>();
  static Future<void> elegirApps(List<String> l) => _canal.invokeMethod('elegirApps', jsonEncode(l));
  static Future<void> texto(String metodo, String valor) => _canal.invokeMethod(metodo, valor);
  static Future<void> hacer(String metodo) => _canal.invokeMethod(metodo);

  /// Si hay una versión nueva. Sin [forzar] pregunta a lo mucho una vez al día.
  static Future<bool> buscarVersion({bool forzar = false}) async => await _canal.invokeMethod<bool>('buscarVersion', forzar) ?? false;
  static Future<void> buscarVersiones(bool si) => _canal.invokeMethod('buscarVersiones', si);

  /// Baja la versión nueva y abre la confirmación de Android. `false` si primero hay que dar permiso.
  static Future<bool> actualizar() async => await _canal.invokeMethod<bool>('actualizar') ?? false;

  /// Qué tanto va la descarga, de 0 a 100, y cómo terminó la instalación.
  static final avance = ValueNotifier<int?>(null);
  static final instalacion = ValueNotifier<String?>(null);

  static void alCambiar(void Function()? f) => _canal.setMethodCallHandler(f == null
      ? null
      : (c) async => switch (c.method) {
            'avance' => avance.value = c.arguments as int,
            'instalacion' => instalacion.value = c.arguments as String,
            _ => f(),
          });
}

class Mov {
  final String id, fecha, concepto, categoria, notas, grupo, error;

  /// Id de la tarjeta; vacío si no se eligió.
  final String cuenta;
  final bool ingreso, porSubir;
  final int centavos;

  const Mov({
    this.id = '',
    required this.fecha,
    required this.concepto,
    required this.categoria,
    required this.ingreso,
    required this.centavos,
    this.notas = '',
    this.grupo = '',
    this.error = '',
    this.cuenta = '',
    this.porSubir = false,
  });

  Mov.deJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        fecha = j['fecha'] as String,
        concepto = j['concepto'] as String,
        categoria = j['categoria'] as String,
        notas = j['notas'] as String,
        grupo = j['grupo'] as String,
        error = j['error'] as String,
        cuenta = j['cuenta'] as String? ?? '',
        ingreso = j['ingreso'] == 1,
        porSubir = j['sync'] != 0,
        centavos = j['centavos'] as int;

  Map<String, dynamic> aJson() => {
        'id': id, 'fecha': fecha, 'concepto': concepto, 'categoria': categoria,
        'ingreso': ingreso, 'centavos': centavos, 'notas': notas, 'grupo': grupo, 'cuenta': cuenta,
      };
}

/// Una tarjeta, el ahorro o el efectivo. [centavos] es negativo si se debe.
class Cuenta {
  /// [diseno] es uno de `disenosTarjeta`.
  final String id, nombre, tipo, color, digitos, diseno;
  final int centavos;
  const Cuenta({this.id = '', required this.nombre, required this.tipo, this.color = 'azul', this.digitos = '', this.diseno = 'monedas', this.centavos = 0});

  Cuenta.deJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        nombre = j['nombre'] as String,
        tipo = j['tipo'] as String,
        color = j['color'] as String,
        digitos = j['digitos'] as String,
        diseno = j['diseno'] as String? ?? 'monedas',
        centavos = j['centavos'] as int;

  bool get debe => centavos < 0;

  Map<String, dynamic> aJson() =>
      {'id': id, 'nombre': nombre, 'tipo': tipo, 'color': color, 'digitos': digitos, 'diseno': diseno, 'centavos': centavos};
}

/// Una categoría o un grupo del catálogo. [tipo] es egreso, ingreso o grupo.
class Rubro {
  final String id, nombre, tipo, icono;

  /// El que se propone al anotar en esta categoría.
  final String grupo;

  /// Lo creó la sincronización con un nombre que venía en la hoja.
  final bool revisar;
  const Rubro({this.id = '', required this.nombre, required this.tipo, this.icono = '', this.grupo = '', this.revisar = false});

  Rubro.deJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        nombre = j['nombre'] as String,
        tipo = j['tipo'] as String,
        icono = j['icono'] as String,
        grupo = j['grupo'] as String,
        revisar = j['revisar'] as bool? ?? false;

  Map<String, dynamic> aJson() => {'id': id, 'nombre': nombre, 'tipo': tipo, 'icono': icono, 'grupo': grupo};
}

/// Lo que traería un archivo de Excel, antes de guardarlo.
class Archivo {
  final int total, nuevos, entro, gastado, inicial;
  final String desde, hasta;

  Archivo(Map<String, dynamic> j)
      : total = j['total'] as int,
        nuevos = j['nuevos'] as int,
        entro = j['entro'] as int,
        gastado = j['gastado'] as int,
        inicial = j['inicial'] as int,
        desde = j['desde'] as String,
        hasta = j['hasta'] as String;
}

class Detectado {
  final int id, centavos;
  final DateTime momento;
  final String app, texto, tipo, lugar, categoria, grupo, aviso, cuenta;
  final bool dolares;

  Detectado(Map<String, dynamic> j)
      : id = j['id'] as int,
        centavos = j['centavos'] as int,
        momento = DateTime.fromMillisecondsSinceEpoch(j['momento'] as int),
        app = j['app'] as String,
        texto = j['texto'] as String,
        tipo = j['tipo'] as String,
        lugar = j['lugar'] as String,
        categoria = j['categoria'] as String,
        grupo = j['grupo'] as String,
        aviso = j['aviso'] as String,
        cuenta = j['cuenta'] as String? ?? '',
        dolares = j['dolares'] == 1;

  bool get ingreso => tipo == 'INGRESO';
  String get titulo => lugar.isNotEmpty ? lugar : (tipo == 'RETIRO' ? 'Retiro de efectivo' : 'Movimiento de $app');
}

/// Versión publicada en GitHub, más reciente que la instalada.
class VersionNueva {
  final String numero, notas;
  final int bytes;
  VersionNueva(Map<String, dynamic> j)
      : numero = j['numero'] as String,
        notas = j['notas'] as String,
        bytes = j['bytes'] as int;
}

class Estado {
  final List<Mov> movimientos;
  final List<Detectado> pendientes, sinLeer;

  /// La primera es la del frente en la cartera.
  final List<Cuenta> cuentas;
  final List<Rubro> rubros;
  final int saldo, porSubir, numApps, ultimaSync;
  final bool conectado, permisoLeer, permisoAvisar;
  final String error, nombre, tema, version;
  final bool ocultar, buscarVersiones;
  final VersionNueva? nueva;
  final Map<String, int> limites;
  final List<String> ingresos, egresos, grupos;
  /// [iconos] y [iconosGrupo]: nombre visible → nombre del icono, ver iconos.dart.
  final Map<String, String> grupoDe, iconos, iconosGrupo;

  Estado(Map<String, dynamic> j)
      : movimientos = _lista(j['movimientos'], Mov.deJson),
        pendientes = _lista(j['pendientes'], Detectado.new),
        sinLeer = _lista(j['sinLeer'], Detectado.new),
        cuentas = _lista(j['cuentas'] ?? const [], Cuenta.deJson),
        rubros = _lista(j['rubros'] ?? const [], Rubro.deJson),
        saldo = j['saldo'] as int,
        porSubir = j['porSubir'] as int,
        numApps = j['numApps'] as int,
        ultimaSync = j['ultimaSync'] as int,
        conectado = j['conectado'] as bool,
        permisoLeer = j['permisoLeer'] as bool,
        permisoAvisar = j['permisoAvisar'] as bool,
        error = j['error'] as String,
        nombre = j['nombre'] as String,
        tema = j['tema'] as String? ?? 'sistema',
        version = j['version'] as String? ?? '',
        ocultar = j['ocultar'] as bool? ?? false,
        buscarVersiones = j['buscarVersiones'] as bool? ?? true,
        nueva = j['nueva'] == null ? null : VersionNueva(j['nueva'] as Map<String, dynamic>),
        limites = (j['limites'] as Map? ?? {}).cast<String, int>(),
        ingresos = (j['ingresos'] as List).cast<String>(),
        egresos = (j['egresos'] as List).cast<String>(),
        grupos = (j['grupos'] as List).cast<String>(),
        grupoDe = (j['grupoDe'] as Map).cast<String, String>(),
        iconos = (j['iconos'] as Map).cast<String, String>(),
        iconosGrupo = (j['iconosGrupo'] as Map).cast<String, String>();

  /// Icono de una categoría: puede haber una de ingreso y otra de egreso con el mismo nombre.
  String? iconoDe(String categoria, {required bool ingreso}) =>
      rubros.where((r) => r.tipo == (ingreso ? 'ingreso' : 'egreso') && r.nombre == categoria).firstOrNull?.icono ?? iconos[categoria];

  /// Cuántos movimientos lo usan.
  int usos(Rubro r) => movimientos
      .where((m) => r.tipo == 'grupo' ? m.grupo == r.nombre : m.categoria == r.nombre && m.ingreso == (r.tipo == 'ingreso'))
      .length;

  bool get detecta => permisoLeer && permisoAvisar && numApps > 0;

  static List<T> _lista<T>(dynamic l, T Function(Map<String, dynamic>) f) =>
      [for (final x in l as List) f(x as Map<String, dynamic>)];
}

/// Pesos a partir de centavos: 123450 → $1,234.50; sin decimales si son exactos.
String pesos(int centavos) {
  final abs = centavos.abs();
  final enteros = (abs ~/ 100).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  final resto = abs % 100;
  return '${centavos < 0 ? '-' : ''}\$$enteros${resto == 0 ? '' : '.${resto.toString().padLeft(2, '0')}'}';
}

/// Monto como se teclea, para volver a editarlo: 123450 → 1234.50.
String escrito(int c) => c % 100 == 0 ? '${c ~/ 100}' : (c / 100).toStringAsFixed(2);

/// Centavos a partir de lo escrito ("1,234.5"); null si no es un monto válido.
int? centavosDe(String s) {
  final m = RegExp(r'^(\d{1,8})?(?:\.(\d{0,2}))?$').firstMatch(s.replaceAll(RegExp(r'[,\s$]'), ''));
  if (m == null) return null;
  final n = int.parse(m[1] ?? '0') * 100 + int.parse((m[2] ?? '').padRight(2, '0'));
  return n > 0 ? n : null;
}

String iso(DateTime d) => '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

const _dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio',
  'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

String mesBonito(DateTime d, {bool anio = true}) {
  final m = meses[d.month - 1];
  return '${m[0].toUpperCase()}${m.substring(1)}${anio ? ' ${d.year}' : ''}';
}

String diaBonito(String fecha, {DateTime? hoy}) {
  final d = DateTime.parse(fecha), h = hoy ?? DateTime.now();
  if (fecha == iso(h)) return 'Hoy';
  if (fecha == iso(DateTime(h.year, h.month, h.day - 1))) return 'Ayer';
  final dia = _dias[d.weekday - 1];
  return '${dia[0].toUpperCase()}${dia.substring(1)} ${d.day} de ${meses[d.month - 1]}${d.year == h.year ? '' : ' de ${d.year}'}';
}
