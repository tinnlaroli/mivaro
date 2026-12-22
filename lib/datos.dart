import 'dart:convert';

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
  static Future<List<Map<String, dynamic>>> apps() async =>
      (jsonDecode((await _canal.invokeMethod<String>('apps'))!) as List).cast<Map<String, dynamic>>();
  static Future<void> elegirApps(List<String> l) => _canal.invokeMethod('elegirApps', jsonEncode(l));
  static Future<void> texto(String metodo, String valor) => _canal.invokeMethod(metodo, valor);
  static Future<void> hacer(String metodo) => _canal.invokeMethod(metodo);

  static void alCambiar(void Function()? f) => _canal.setMethodCallHandler(f == null ? null : (_) async => f());
}

class Mov {
  final String id, fecha, concepto, categoria, notas, grupo, error;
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
        ingreso = j['ingreso'] == 1,
        porSubir = j['sync'] != 0,
        centavos = j['centavos'] as int;

  Map<String, dynamic> aJson() => {
        'id': id, 'fecha': fecha, 'concepto': concepto, 'categoria': categoria,
        'ingreso': ingreso, 'centavos': centavos, 'notas': notas, 'grupo': grupo,
      };
}

class Detectado {
  final int id, centavos;
  final DateTime momento;
  final String app, texto, tipo, lugar, categoria, grupo, aviso;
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
        dolares = j['dolares'] == 1;

  bool get ingreso => tipo == 'INGRESO';
  String get titulo => lugar.isNotEmpty ? lugar : (tipo == 'RETIRO' ? 'Retiro de efectivo' : 'Movimiento de $app');
}

class Estado {
  final List<Mov> movimientos;
  final List<Detectado> pendientes, sinLeer;
  final int saldo, porSubir, numApps, ultimaSync;
  final bool conectado, permisoLeer, permisoAvisar;
  final String error, nombre;
  final List<String> ingresos, egresos, grupos;
  final Map<String, String> grupoDe;

  Estado(Map<String, dynamic> j)
      : movimientos = _lista(j['movimientos'], Mov.deJson),
        pendientes = _lista(j['pendientes'], Detectado.new),
        sinLeer = _lista(j['sinLeer'], Detectado.new),
        saldo = j['saldo'] as int,
        porSubir = j['porSubir'] as int,
        numApps = j['numApps'] as int,
        ultimaSync = j['ultimaSync'] as int,
        conectado = j['conectado'] as bool,
        permisoLeer = j['permisoLeer'] as bool,
        permisoAvisar = j['permisoAvisar'] as bool,
        error = j['error'] as String,
        nombre = j['nombre'] as String,
        // Primero los de siempre y luego los que solo existan en los movimientos.
        ingresos = _categorias(j, 'ingresos', 1),
        egresos = _categorias(j, 'egresos', 0),
        grupos = {
          ...(j['grupos'] as List).cast<String>(),
          for (final m in j['movimientos'] as List)
            if ((m as Map)['grupo'] != '') m['grupo'] as String,
        }.toList(),
        grupoDe = (j['grupoDe'] as Map).cast<String, String>();

  bool get detecta => permisoLeer && permisoAvisar && numApps > 0;

  static List<String> _categorias(Map<String, dynamic> j, String base, int ingreso) => {
        ...(j[base] as List).cast<String>(),
        for (final m in j['movimientos'] as List)
          if ((m as Map)['ingreso'] == ingreso && m['categoria'] != '') m['categoria'] as String,
      }.toList();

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

String diaBonito(String fecha, {DateTime? hoy}) {
  final d = DateTime.parse(fecha), h = hoy ?? DateTime.now();
  if (fecha == iso(h)) return 'Hoy';
  if (fecha == iso(DateTime(h.year, h.month, h.day - 1))) return 'Ayer';
  final dia = _dias[d.weekday - 1];
  return '${dia[0].toUpperCase()}${dia.substring(1)} ${d.day} de ${meses[d.month - 1]}${d.year == h.year ? '' : ' de ${d.year}'}';
}

/// "🍗 Comida" → ("🍗", "Comida")
(String, String) partir(String categoria) {
  final i = categoria.indexOf(' ');
  return i <= 0 ? ('•', categoria) : (categoria.substring(0, i), categoria.substring(i + 1));
}
