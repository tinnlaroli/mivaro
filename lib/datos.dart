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

  /// Pregunta dónde guardar. `false` si se canceló.
  static Future<bool> crearArchivo(String nombre) async => await _canal.invokeMethod<bool>('crearArchivo', nombre) ?? false;
  static Future<Respaldo> abrirRespaldo(String clave) async =>
      Respaldo(jsonDecode((await _canal.invokeMethod<String>('abrirRespaldo', clave))!) as Map<String, dynamic>);

  /// Cambia todo por el respaldo que se abrió. Devuelve el tema que traía.
  static Future<String?> restaurar() => _canal.invokeMethod<String>('restaurar');

  static Future<bool> candado() async => await _canal.invokeMethod<bool>('candado') ?? false;
  static Future<bool> desbloquear() async => await _canal.invokeMethod<bool>('desbloquear') ?? false;

  /// Milisegundos desde que la app dejó de verse.
  static Future<int> fuera() async => await _canal.invokeMethod<int>('fuera') ?? 0;

  /// Android pide la huella antes. `false` si no la dio.
  static Future<bool> ponerCandado(bool si) async => await _canal.invokeMethod<bool>('ponerCandado', si) ?? false;

  /// Devuelve su id.
  static Future<String?> guardarCuenta(Cuenta c) => _canal.invokeMethod('guardarCuenta', jsonEncode(c.aJson()));
  static Future<void> quitarCuenta(String id) => _canal.invokeMethod('quitarCuenta', id);
  static Future<void> ordenarCuentas(List<String> ids) => _canal.invokeMethod('ordenarCuentas', jsonEncode(ids));
  static Future<void> pasar(String de, String a, int centavos) =>
      _canal.invokeMethod('pasar', jsonEncode({'de': de, 'a': a, 'centavos': centavos}));

  /// Compara lo que hay de verdad con lo anotado y devuelve la diferencia. Si es cero, recuerda que hoy cuadró.
  /// Con [dejar], la tarjeta queda con lo contado y lo que falte, por aclarar.
  static Future<int> cuadrar(String cuenta, int contado, {bool dejar = false}) async =>
      await _canal.invokeMethod<int>('cuadrar', jsonEncode({'cuenta': cuenta, 'contado': contado, 'dejar': dejar})) ?? 0;

  static Future<void> guardarMeta(Meta m) => _canal.invokeMethod('guardarMeta', jsonEncode(m.aJson()));
  static Future<void> quitarMeta(String id) => _canal.invokeMethod('quitarMeta', id);

  /// Negativo para sacar. Devuelve el id del registro, para deshacerlo.
  static Future<String?> apartar(String meta, String cuenta, int centavos) =>
      _canal.invokeMethod<String>('apartar', jsonEncode({'meta': meta, 'cuenta': cuenta, 'centavos': centavos}));
  static Future<void> quitarAporte(String id) => _canal.invokeMethod('quitarAporte', id);
  static Future<void> terminarMeta(String id, bool cumplida) => _canal.invokeMethod('terminarMeta', jsonEncode({'meta': id, 'cumplida': cumplida}));
  static Future<void> verMetas(bool si) => _canal.invokeMethod('verMetas', si);

  static Future<void> guardarFijo(Fijo f) => _canal.invokeMethod('guardarFijo', jsonEncode(f.aJson()));
  static Future<void> quitarFijo(String id) => _canal.invokeMethod('quitarFijo', id);

  /// Id del movimiento que se anotó; null si esa fecha ya estaba registrada. [m] si se corrigió algo.
  static Future<String?> registrarFijo(String id, String fecha, [Mov? m]) =>
      _canal.invokeMethod<String>('registrarFijo', jsonEncode({'fijo': id, 'fecha': fecha, if (m != null) 'mov': m.aJson()}));
  static Future<void> saltarFijo(String id, String fecha) => _canal.invokeMethod('saltarFijo', jsonEncode({'fijo': id, 'fecha': fecha}));
  static Future<void> deshacerFijo(String id, String fecha, String mov) =>
      _canal.invokeMethod('deshacerFijo', jsonEncode({'fijo': id, 'fecha': fecha, 'mov': mov}));
  static Future<void> recordarFijos(bool si) => _canal.invokeMethod('recordarFijos', si);
  static Future<void> verFijos(bool si) => _canal.invokeMethod('verFijos', si);

  static Future<void> guardarRubro(Rubro r) => _canal.invokeMethod('guardarRubro', jsonEncode(r.aJson()));

  /// [destino] es el id de a dónde pasan sus movimientos; vacío si no tiene, o para dejarlos sin grupo.
  static Future<void> borrarRubro(Rubro r, String destino) =>
      _canal.invokeMethod('borrarRubro', jsonEncode({'id': r.id, 'tipo': r.tipo, 'destino': destino}));

  /// [ids] son todas las de ese tipo, en el orden nuevo.
  static Future<void> ordenarRubros(String tipo, List<String> ids) =>
      _canal.invokeMethod('ordenarRubros', jsonEncode({'tipo': tipo, 'ids': ids}));

  /// Con 0 se quita el límite.
  static Future<void> limite(String categoria, int centavos) =>
      _canal.invokeMethod('limite', jsonEncode({'categoria': categoria, 'centavos': centavos}));
  static Future<void> guardarOperacion(Inversion i, Operacion o) => _canal.invokeMethod('guardarOperacion', jsonEncode({...o.aJson(), 'activo': i.aJson()}));
  static Future<void> borrarOperacion(String id) => _canal.invokeMethod('borrarOperacion', id);
  static Future<void> ponerPrecio(String id, double valor) => _canal.invokeMethod('ponerPrecio', jsonEncode({'activo': id, 'valor': valor}));
  static Future<List<Inversion>> _buscar(String metodo, String texto) async =>
      Estado._lista(jsonDecode(await _canal.invokeMethod<String>(metodo, texto) ?? '[]'), Inversion.deHallazgo);

  /// Pregunta a CoinGecko.
  static Future<List<Inversion>> buscarCripto(String texto) => _buscar('buscarCripto', texto);

  /// Busca en la lista que ya está en el teléfono. Sin texto, las más conocidas.
  static Future<List<Inversion>> buscarBolsa(String texto) => _buscar('buscarBolsa', texto);

  /// Precio y último año de algo que todavía no se sigue.
  static Future<Inversion?> mirar(Inversion i) async {
    final s = await _canal.invokeMethod<String>('mirar', jsonEncode(i.aJson()));
    return s == null ? null : Inversion.deJson(jsonDecode(s) as Map<String, dynamic>);
  }

  /// Los que quedan este mes en DataBursatil.
  static Future<int?> creditosBolsa() => _canal.invokeMethod<int>('creditosBolsa');

  static Future<void> seguir(Inversion i) => _canal.invokeMethod('seguir', jsonEncode(i.aJson()));

  /// Si llegaron precios nuevos. Sin [forzar] pregunta a lo mucho cada media hora.
  static Future<bool> precios({bool forzar = false}) async => await _canal.invokeMethod<bool>('precios', forzar) ?? false;
  static Future<void> verInversiones(bool si) => _canal.invokeMethod('verInversiones', si);
  static Future<void> preciosSolos(bool si) => _canal.invokeMethod('preciosSolos', si);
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

/// Dinero que se pasó de una tarjeta a otra, visto desde una de ellas. [otra] vacía: se editó el saldo.
typedef Pase = ({String fecha, int centavos, String otra});

/// Una tarjeta, el ahorro o el efectivo. [centavos] es negativo si se debe.
class Cuenta {
  /// [diseno] es uno de `disenosTarjeta`.
  final String id, nombre, tipo, color, digitos, diseno;
  final int centavos;

  /// Último día que coincidió con el banco; vacío si nunca.
  final String cuadro;

  /// Lo que se dejó por aclarar, ya contado en [centavos]. Negativo si falta dinero.
  final int diferencia;
  final List<Pase> pases;
  const Cuenta({this.id = '', required this.nombre, required this.tipo, this.color = 'azul', this.digitos = '', this.diseno = 'monedas', this.centavos = 0})
      : cuadro = '', diferencia = 0, pases = const [];

  Cuenta.deJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        nombre = j['nombre'] as String,
        tipo = j['tipo'] as String,
        color = j['color'] as String,
        digitos = j['digitos'] as String,
        diseno = j['diseno'] as String? ?? 'monedas',
        cuadro = j['cuadro'] as String? ?? '',
        diferencia = j['diferencia'] as int? ?? 0,
        pases = [
          for (final p in j['pases'] as List? ?? const [])
            (fecha: (p as Map)['fecha'] as String, centavos: p['centavos'] as int, otra: p['otra'] as String),
        ],
        centavos = j['centavos'] as int;

  bool get debe => centavos < 0;

  Map<String, dynamic> aJson() =>
      {'id': id, 'nombre': nombre, 'tipo': tipo, 'color': color, 'digitos': digitos, 'diseno': diseno, 'centavos': centavos};
}

/// Dinero de una tarjeta que se apartó para una meta; negativo si se sacó.
class Aporte {
  final String id, cuenta, fecha;
  final int centavos;
  const Aporte({this.id = '', required this.cuenta, required this.fecha, required this.centavos});
  Aporte.deJson(Map<String, dynamic> j) : this(id: j['id'] as String, cuenta: j['cuenta'] as String, fecha: j['fecha'] as String, centavos: j['centavos'] as int);
}

/// Algo para lo que se ahorra. El dinero sigue en sus tarjetas.
class Meta {
  final String id, nombre, icono, color;

  /// 0 = sin tope.
  final int objetivo;

  /// Fecha deseada; vacía si no hay prisa.
  final String limite;

  /// Falso cuando ya se cumplió y su dinero quedó libre.
  final bool activa;

  /// Del más nuevo al más viejo.
  final List<Aporte> aportes;
  const Meta({
    this.id = '', required this.nombre, this.icono = '', this.color = 'mostaza', this.objetivo = 0, this.limite = '', this.activa = true, this.aportes = const [],
  });

  Meta.deJson(Map<String, dynamic> j)
      : this(
          id: j['id'] as String, nombre: j['nombre'] as String, icono: j['icono'] as String, color: j['color'] as String,
          objetivo: j['objetivo'] as int, limite: j['limite'] as String, activa: j['activa'] as bool, aportes: Estado._lista(j['aportes'], Aporte.deJson),
        );

  Map<String, dynamic> aJson() => {'id': id, 'nombre': nombre, 'icono': icono, 'color': color, 'objetivo': objetivo, 'limite': limite};

  int get lleva => aportes.fold(0, (a, x) => a + x.centavos);
  int get falta => objetivo > lleva ? objetivo - lleva : 0;
  bool get completa => objetivo > 0 && lleva >= objetivo;
  double get progreso => objetivo == 0 ? 0 : (lleva / objetivo).clamp(0, 1);

  /// Qué tan lleno se dibuja: sin tope, a la mitad en cuanto hay algo.
  double get nivel => objetivo == 0 ? (lleva > 0 ? .5 : 0) : progreso;
  int en(String cuenta) => aportes.fold(0, (a, x) => a + (x.cuenta == cuenta ? x.centavos : 0));

  int esteMes(DateTime hoy) => aportes.fold(0, (a, x) => a + (x.fecha.startsWith(iso(hoy).substring(0, 7)) ? x.centavos : 0));

  /// Lo que hay que apartar cada mes, contando este, para llegar a tiempo. Sale de lo que faltaba al empezar el mes: así no
  /// se mueve con cada aporte. En pesos completos, hacia arriba. 0 si no tiene fecha o ya se juntó.
  int cuota(DateTime hoy) {
    final d = DateTime.tryParse(limite), faltaba = objetivo - (lleva - esteMes(hoy));
    if (objetivo == 0 || d == null || faltaba <= 0) return 0;
    // Si vence en la primera quincena, ese mes ya no cuenta.
    final n = (d.year - hoy.year) * 12 + d.month - hoy.month + (d.day >= 15 ? 1 : 0);
    return (faltaba / (n < 1 ? 1 : n) / 100).ceil() * 100;
  }

  int tocaEsteMes(DateTime hoy) {
    final x = cuota(hoy) - esteMes(hoy);
    return x <= 0 ? 0 : x > falta ? falta : x;
  }

  /// Cuándo se juntaría al ritmo de los últimos tres meses; null si no hay con qué calcularlo o falta demasiado.
  DateTime? llegada(DateTime hoy) {
    final desde = iso(DateTime(hoy.year, hoy.month, hoy.day - 90)), ultimos = [for (final a in aportes) if (a.fecha.compareTo(desde) >= 0) a];
    if (falta == 0 || ultimos.isEmpty) return null;
    final suma = ultimos.fold(0, (a, x) => a + x.centavos), dias = hoy.difference(DateTime.parse(ultimos.last.fecha)).inDays.clamp(30, 90);
    if (suma <= 0) return null;
    final faltan = (falta / suma * dias).ceil();
    return faltan > 3650 ? null : DateTime(hoy.year, hoy.month, hoy.day + faltan);
  }
}

/// Un pago o ingreso que se repite.
class Fijo {
  final String id, concepto, categoria, cuenta, cada, desde;
  final bool ingreso, activo;
  final int centavos;

  /// Las que faltan de registrar o saltar, de la más vieja a la más nueva.
  final List<String> fechas;
  const Fijo({
    this.id = '', required this.concepto, required this.ingreso, required this.categoria, this.cuenta = '', required this.centavos, this.cada = 'mes',
    required this.desde, this.activo = true, this.fechas = const [],
  });

  Fijo.deJson(Map<String, dynamic> j)
      : this(
          id: j['id'] as String, concepto: j['concepto'] as String, ingreso: j['ingreso'] as bool, categoria: j['categoria'] as String,
          cuenta: j['cuenta'] as String, centavos: j['centavos'] as int, cada: j['cada'] as String, desde: j['desde'] as String,
          activo: j['activo'] as bool, fechas: (j['fechas'] as List).cast<String>(),
        );

  Map<String, dynamic> aJson() => {
        'id': id, 'concepto': concepto, 'ingreso': ingreso, 'categoria': categoria, 'cuenta': cuenta, 'centavos': centavos, 'cada': cada, 'desde': desde, 'activo': activo,
      };

  int get alMes => switch (cada) { 'semana' => (centavos * 52 / 12).round(), 'quincena' => centavos * 2, 'anio' => (centavos / 12).round(), _ => centavos };
}

/// Una compra o una venta. [cantidad] va en cienmillonésimas; [centavos] incluye la comisión.
class Operacion {
  /// [cuenta] vacía: no movió dinero de ninguna tarjeta. [tipo] es compra, venta, entrada, salida o dividendo.
  final String id, fecha, tipo, cuenta, nota;
  final bool compra;
  final int cantidad, centavos;
  const Operacion({this.id = '', required this.fecha, required this.compra, required this.cantidad, required this.centavos, this.cuenta = '', this.nota = ''})
      : tipo = compra ? 'compra' : 'venta';

  Operacion.deJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        fecha = j['fecha'] as String,
        tipo = j['tipo'] as String,
        compra = j['compra'] as bool,
        cantidad = j['cantidad'] as int,
        centavos = j['centavos'] as int,
        cuenta = j['cuenta'] as String,
        nota = j['nota'] as String;

  /// Lo que cambió el dinero disponible.
  int get flujo => switch (tipo) { 'compra' => -centavos, 'venta' || 'dividendo' => centavos, _ => 0 };

  Map<String, dynamic> aJson() =>
      {'id': id, 'fecha': fecha, 'tipo': tipo, 'cantidad': cantidad, 'centavos': centavos, 'cuenta': cuenta, 'nota': nota};
}

/// Algo en lo que se invirtió. [valor] es aproximado: sale del último precio conocido.
class Inversion {
  final String id, tipo, simbolo, nombre, fuenteId, fechaPrecio, origen, fechaAntes;
  final int cantidad, costo, realizado, valor;

  /// [antes] es el precio del día anterior con datos; 0 si no se sabe.
  final double precio, antes;

  /// Dónde cotiza. Solo viene al buscar.
  final String lugar;

  /// Lo que valía cada día del último año; el último es hoy.
  final List<int> valores;

  /// Lo que costaba una cada día del último año; 0 si no se sabe.
  final List<double> precios;
  final List<Operacion> operaciones;

  const Inversion.nueva({required this.tipo, required this.simbolo, required this.nombre, this.fuenteId = '', this.lugar = ''})
      : id = '', fechaPrecio = '', fechaAntes = '', origen = '', cantidad = 0, costo = 0, realizado = 0, valor = 0, precio = 0, antes = 0,
        valores = const [], precios = const [], operaciones = const [];

  Inversion.deHallazgo(Map<String, dynamic> j)
      : this.nueva(
          tipo: j['tipo'] as String, simbolo: j['simbolo'] as String, nombre: j['nombre'] as String, fuenteId: j['fuenteId'] as String, lugar: j['lugar'] as String,
        );

  Inversion.deJson(Map<String, dynamic> j)
      : id = j['id'] as String,
        tipo = j['tipo'] as String,
        simbolo = j['simbolo'] as String,
        nombre = j['nombre'] as String,
        fuenteId = j['fuenteId'] as String,
        fechaPrecio = j['fechaPrecio'] as String,
        origen = j['origen'] as String,
        cantidad = j['cantidad'] as int,
        costo = j['costo'] as int,
        realizado = j['realizado'] as int,
        valor = j['valor'] as int,
        precio = (j['precio'] as num).toDouble(),
        antes = (j['antes'] as num? ?? 0).toDouble(),
        fechaAntes = j['fechaAntes'] as String? ?? '',
        lugar = '',
        precios = [for (final p in j['precios'] as List? ?? const []) (p as num).toDouble()],
        valores = (j['valores'] as List).cast<int>(),
        operaciones = Estado._lista(j['operaciones'], Operacion.deJson);

  /// Mide un grupo de acciones, en puntos. No se compra.
  bool get indice => fuenteId.startsWith('^');

  /// Se sigue sin haber comprado.
  bool get seguida => operaciones.isEmpty;
  bool esLaMisma(Inversion o) => fuenteId.isNotEmpty && fuenteId == o.fuenteId && (tipo == 'cripto') == (o.tipo == 'cripto');

  /// La misma, como si todavía no estuviera guardada.
  Inversion get suelta => Inversion.nueva(tipo: tipo, simbolo: simbolo, nombre: nombre, fuenteId: fuenteId, lugar: lugar);

  Map<String, dynamic> aJson() => {'id': id, 'tipo': tipo, 'simbolo': simbolo, 'nombre': nombre, 'fuenteId': fuenteId};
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

/// Lo que trae un respaldo, antes de usarlo.
class Respaldo {
  final String fecha;
  final int movimientos, cuentas, metas;
  Respaldo(Map<String, dynamic> j)
      : fecha = j['fecha'] as String,
        movimientos = j['movimientos'] as int,
        cuentas = j['cuentas'] as int,
        metas = j['metas'] as int;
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
  final List<Meta> metas;
  final List<Fijo> fijos;
  final bool verMetas, verFijos, recordarFijos;

  /// [primeraVez]: recién instalada y vacía. [candado]: pide la huella al abrir.
  final bool primeraVez, candado;
  final List<Inversion> inversiones;
  /// [conBolsa]: ya puso su clave de DataBursatil.
  final bool verInversiones, preciosSolos, conBolsa;
  final int saldo, porSubir, numApps, ultimaSync;
  final bool conectado, permisoLeer, permisoAvisar;

  /// [escuchando]: Android tiene conectada la lectura de avisos. [sinLimite]: no la duerme para ahorrar batería.
  final bool escuchando, sinLimite;

  /// Lo último que avisó un banco elegido, y qué problema tuvo.
  final int ultimoAviso;
  final String ultimoAvisoApp, ultimoAvisoProblema;
  final String error, nombre, tema, version;
  final bool ocultar, buscarVersiones;
  final VersionNueva? nueva;
  final Map<String, int> limites;
  final List<String> ingresos, egresos, grupos;
  /// [iconos] y [iconosGrupo]: nombre visible → nombre del icono, ver iconos.dart.
  final Map<String, String> grupoDe, iconos, iconosGrupo;

  /// Categoría de inicio → cómo se llama ahora.
  final Map<String, String> sugeridas;

  Estado(Map<String, dynamic> j)
      : movimientos = _lista(j['movimientos'], Mov.deJson),
        pendientes = _lista(j['pendientes'], Detectado.new),
        sinLeer = _lista(j['sinLeer'], Detectado.new),
        cuentas = _lista(j['cuentas'] ?? const [], Cuenta.deJson),
        rubros = _lista(j['rubros'] ?? const [], Rubro.deJson),
        inversiones = _lista(j['inversiones'] ?? const [], Inversion.deJson),
        metas = _lista(j['metas'] ?? const [], Meta.deJson),
        fijos = _lista(j['fijos'] ?? const [], Fijo.deJson),
        verMetas = j['verMetas'] as bool? ?? true,
        verFijos = j['verFijos'] as bool? ?? true,
        primeraVez = j['primeraVez'] as bool? ?? false,
        candado = j['candado'] as bool? ?? false,
        recordarFijos = j['recordarFijos'] as bool? ?? true,
        verInversiones = j['verInversiones'] as bool? ?? true,
        preciosSolos = j['preciosSolos'] as bool? ?? true,
        conBolsa = j['conBolsa'] as bool? ?? false,
        saldo = j['saldo'] as int,
        porSubir = j['porSubir'] as int,
        numApps = j['numApps'] as int,
        ultimaSync = j['ultimaSync'] as int,
        conectado = j['conectado'] as bool,
        permisoLeer = j['permisoLeer'] as bool,
        escuchando = j['escuchando'] as bool? ?? true,
        sinLimite = j['sinLimite'] as bool? ?? true,
        ultimoAviso = j['ultimoAviso'] as int? ?? 0,
        ultimoAvisoApp = j['ultimoAvisoApp'] as String? ?? '',
        ultimoAvisoProblema = j['ultimoAvisoProblema'] as String? ?? '',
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
        sugeridas = (j['sugeridas'] as Map? ?? {}).cast<String, String>(),
        iconos = (j['iconos'] as Map).cast<String, String>(),
        iconosGrupo = (j['iconosGrupo'] as Map).cast<String, String>();

  /// Icono de una categoría: puede haber una de ingreso y otra de egreso con el mismo nombre.
  String? iconoDe(String categoria, {required bool ingreso}) =>
      rubros.where((r) => r.tipo == (ingreso ? 'ingreso' : 'egreso') && r.nombre == categoria).firstOrNull?.icono ?? iconos[categoria];

  /// Cuántos movimientos lo usan.
  int usos(Rubro r) => movimientos
      .where((m) => r.tipo == 'grupo' ? m.grupo == r.nombre : m.categoria == r.nombre && m.ingreso == (r.tipo == 'ingreso'))
      .length;

  /// Dinero que entró o salió por invertir: cambia el saldo sin ser ingreso ni egreso.
  late final List<(String, int)> flujos = [for (final i in inversiones) for (final o in i.operaciones) if (o.flujo != 0) (o.fecha, o.flujo)];

  /// Lo que las metas en curso tienen apartado, en total y en una tarjeta. Si se apagaron en Ajustes no cuenta.
  late final int apartado = !verMetas ? 0 : metas.fold(0, (a, m) => a + (m.activa ? m.lleva : 0));
  int apartadoEn(String cuenta) => !verMetas ? 0 : metas.fold(0, (a, m) => a + (m.activa ? m.en(cuenta) : 0));

  /// Negativo si ya se gastó dinero apartado.
  int libreEn(Cuenta c) => c.centavos - apartadoEn(c.id);

  /// Cada fecha pendiente de los fijos, en orden: las vencidas y las de los próximos 30 días.
  late final List<(Fijo, String)> vienen = _vienen();
  List<(Fijo, String)> _vienen() {
    if (!verFijos) return const [];
    final h = DateTime.now(), hasta = iso(DateTime(h.year, h.month, h.day + 30));
    return [for (final f in fijos) for (final d in f.fechas) if (d.compareTo(hasta) <= 0) (f, d)]..sort((a, b) => a.$2.compareTo(b.$2));
  }

  /// Próximo ingreso fijo; hasta ese día tiene que alcanzar lo que hay. Null si no hay ninguno pronto.
  late final String? proximoIngreso = vienen.where((x) => x.$1.ingreso && x.$2.compareTo(iso(DateTime.now())) > 0).firstOrNull?.$2;

  /// Lo que hay que pagar antes de que vuelva a entrar dinero.
  late final int porPagar = vienen.where((x) => !x.$1.ingreso && (proximoIngreso == null || x.$2.compareTo(proximoIngreso!) < 0)).fold(0, (a, x) => a + x.$1.centavos);
  int get libre => saldo - apartado - porPagar;

  /// Tiene el permiso, pero Android dejó de pasarle los avisos.
  bool get cortada => permisoLeer && numApps > 0 && !escuchando;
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

/// Las cantidades son enteros: 1 bitcoin = 100 000 000.
const unidad = 100000000;

/// "0.005" → 500000; null si no es una cantidad. Hasta 8 decimales.
int? cantidadDe(String s) {
  final m = RegExp(r'^(\d{1,9})?(?:\.(\d{0,8}))?$').firstMatch(s.replaceAll(RegExp(r'[,\s]'), ''));
  if (m == null) return null;
  final n = int.parse(m[1] ?? '0') * unidad + int.parse((m[2] ?? '').padRight(8, '0'));
  return n > 0 ? n : null;
}

String cantidadEscrita(int c) {
  final resto = (c % unidad).toString().padLeft(8, '0').replaceFirst(RegExp(r'0+$'), '');
  final enteros = (c ~/ unidad).toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
  return resto.isEmpty ? enteros : '$enteros.$resto';
}

/// Precio de una unidad. Los muy chicos llevan los decimales que hagan falta para no verse como cero.
String precioBonito(double p) => p >= 1 || p <= 0 ? pesos((p * 100).round()) : '\$${p.toStringAsFixed(p < .0001 ? 10 : p < .01 ? 6 : 4).replaceFirst(RegExp(r'0+$'), '')}';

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

/// Cuándo se repite, dicho completo. Debe coincidir con `Cada.fechas` en Kotlin.
String cuandoSeRepite(String cada, String desde) {
  final d = DateTime.parse(desde), n = d.day;
  return switch (cada) {
    'semana' => 'Cada ${_dias[d.weekday - 1]}',
    'quincena' when n == 15 || n >= 30 => 'El 15 y el último de cada mes',
    'quincena' => n < 15 ? 'El $n y el ${n + 15} de cada mes' : 'El ${n - 15} y el $n de cada mes',
    'anio' => 'Cada $n de ${meses[d.month - 1]}',
    _ => n > 28 ? 'El $n de cada mes, o el último' : 'El $n de cada mes',
  };
}

String diaBonito(String fecha, {DateTime? hoy}) {
  final d = DateTime.parse(fecha), h = hoy ?? DateTime.now();
  if (fecha == iso(h)) return 'Hoy';
  if (fecha == iso(DateTime(h.year, h.month, h.day - 1))) return 'Ayer';
  final dia = _dias[d.weekday - 1];
  return '${dia[0].toUpperCase()}${dia.substring(1)} ${d.day} de ${meses[d.month - 1]}${d.year == h.year ? '' : ' de ${d.year}'}';
}
