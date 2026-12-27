// Seis meses inventados, siempre iguales, para las capturas y el recorrido.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/tema.dart';

class Inventados {
  late final Map<String, dynamic> estado = _crear();

  void _poner(int centavos, String concepto, String categoria) {
    (estado['movimientos'] as List).insert(0, {
      'id': 'nuevo$concepto', 'fecha': iso(DateTime.now()), 'concepto': concepto, 'categoria': categoria, 'ingreso': 0,
      'centavos': centavos, 'notas': '', 'grupo': '', 'sync': 0, 'error': '',
    });
    estado['saldo'] = (estado['saldo'] as int) - centavos;
  }

  void quitar(String id) {
    final l = estado['movimientos'] as List, m = l.firstWhere((m) => (m as Map)['id'] == id) as Map;
    l.remove(m);
    estado['saldo'] = (estado['saldo'] as int) + (m['centavos'] as int) * (m['ingreso'] == 1 ? -1 : 1);
  }

  void agregar(int centavos, String categoria) => _poner(centavos, categoria, categoria);

  void aprobar() {
    estado['pendientes'] = <Object>[];
    _poner(8500, 'Didi', 'Transporte y viajes');
  }

  static Map<String, dynamic> _crear() {
    String dia(int atras) => iso(DateTime.now().subtract(Duration(days: atras)));

    Map<String, dynamic> mov(int atras, String concepto, String categoria, int centavos, {int ingreso = 0}) => {
          'id': '$atras$concepto', 'fecha': dia(atras), 'concepto': concepto, 'categoria': categoria, 'ingreso': ingreso,
          'cuenta': const {'Comida': 'nu', 'Sueldo': 'nu', 'Transporte y viajes': 'ef', 'Personal y salidas': 'cr'}[categoria] ?? '',
          'centavos': centavos, 'notas': '', 'grupo': '', 'sync': 0, 'error': '',
        };

    // Seis meses inventados pero siempre iguales, contados hacia atrás desde hoy.
    final azar = Random(4);
    final hoy = DateTime.now();
    const habituales = [
      ('Tortillas y verdura', 'Comida', 90, 260), ('Tacos', 'Comida', 110, 290), ('Despensa', 'Comida', 420, 780),
      ('Taxi', 'Transporte y viajes', 60, 140), ('Pasajes', 'Transporte y viajes', 40, 110), ('Recarga', 'Saldo y recargas', 50, 100),
      ('Farmacia', 'Salud', 80, 390), ('Cine', 'Personal y salidas', 160, 380), ('Libros', 'Escuela y trámites', 120, 450),
    ];
    final inventados = <Map<String, dynamic>>[
      mov(0, 'Tortillas y verdura', 'Comida', 12000),
      mov(0, 'Taxi', 'Transporte y viajes', 6500),
      mov(1, 'Recarga', 'Saldo y recargas', 5000),
      for (var d = 1; d < 185; d++) ...[
        if (hoy.subtract(Duration(days: d)).day case 1 || 15) mov(d, 'Sueldo', 'Sueldo', 520000, ingreso: 1),
        if (hoy.subtract(Duration(days: d)).day == 3) mov(d, 'Renta', 'Casa y servicios', 280000),
        if (hoy.subtract(Duration(days: d)).day == 18) mov(d, 'Luz', 'Casa y servicios', 36000),
        if (d == 72) mov(d, 'Viaje a la playa', 'Transporte y viajes', 385000),
        if (azar.nextInt(10) < 7)
          if (habituales[azar.nextInt(habituales.length)] case (final n, final c, final a, final b))
            mov(d, n, c, (a + azar.nextInt(b - a)) ~/ 5 * 500),
      ],
    ];
    final saldo = inventados.fold<int>(0, (a, m) => a + (m['ingreso'] == 1 ? 1 : -1) * (m['centavos'] as int));

    final datos = {
      'movimientos': [
        ...inventados,
      ],
      'pendientes': [
        {
          'id': 1, 'app': 'Banco', 'texto': '', 'momento': DateTime.now().millisecondsSinceEpoch, 'tipo': 'GASTO',
          'centavos': 8500, 'lugar': 'Didi', 'categoria': 'Transporte y viajes', 'grupo': '', 'dolares': 0, 'aviso': '',
        },
      ],
      'cuentas': [
        for (final (id, n, t, c, d, x, dis) in const [
          ('nu', 'Nómina', 'debito', 'azul', '4821', 643000, 'olas'), ('cr', 'Crédito', 'credito', 'vino', '1096', -98000, 'greca'),
          ('ah', 'Ahorro', 'ahorro', 'verde', '7730', 350000, 'cerros'), ('ef', 'Efectivo', 'efectivo', 'mostaza', '', 62000, 'monedas'),
        ])
          {'id': id, 'nombre': n, 'tipo': t, 'color': c, 'digitos': d, 'centavos': x, 'diseno': dis, if (id == 'nu') 'cuadro': dia(9)},
      ],
      'sinLeer': <Object>[], 'saldo': saldo, 'limites': {'Comida': 250000, 'Personal y salidas': 40000}, 'version': '0.2.0', 'porSubir': 0, 'numApps': 2, 'ultimaSync': DateTime.now().millisecondsSinceEpoch - 120000, 'conectado': true,
      'permisoLeer': true, 'permisoAvisar': true, 'error': '', 'nombre': '',
      'ingresos': ['Sueldo', 'Ventas'],
      'egresos': [
        'Comida', 'Transporte y viajes', 'Casa y servicios', 'Saldo y recargas', 'Salud',
        'Escuela y trámites', 'Reparación y tecnología', 'Personal y salidas', 'Efectivo',
      ],
      'grupos': ['Casa y comida', 'Salidas y transporte'],
      'grupoDe': {'Comida': 'Casa y comida'},
      'iconos': {
        'Comida': 'fork-knife', 'Transporte y viajes': 'bus', 'Casa y servicios': 'house-line', 'Saldo y recargas': 'device-mobile',
        'Salud': 'pill', 'Escuela y trámites': 'graduation-cap', 'Reparación y tecnología': 'wrench',
        'Personal y salidas': 'confetti', 'Efectivo': 'money', 'Sueldo': 'briefcase', 'Ventas': 'storefront',
      },
      'iconosGrupo': {'Casa y comida': 'shopping-cart', 'Salidas y transporte': 'taxi'},
    };
    // Inventadas también: suben y bajan, siempre igual.
    List<int> valores(int desde, int inicio, int fin, int salto) {
      final z = Random(desde);
      var ruido = 0.0;
      return [
        for (var d = 364; d >= 0; d--)
          if (d > desde) 0 else () {
            ruido = ruido * .92 + (z.nextDouble() - .5) * salto;
            return (inicio + (fin - inicio) * (1 - d / desde) + (d == 0 ? 0 : ruido)).round();
          }(),
      ];
    }

    Map<String, dynamic> op(String id, int atras, int cantidad, int centavos, {String cuenta = '', bool compra = true}) => {
          'id': id, 'fecha': dia(atras), 'compra': compra, 'cantidad': cantidad, 'centavos': centavos, 'cuenta': cuenta, 'nota': '',
          'tipo': cuenta.isEmpty ? (compra ? 'entrada' : 'salida') : (compra ? 'compra' : 'venta'),
        };
    Map<String, dynamic> precio(int semilla, double inicio, double fin, String origen) {
      final l = [for (final v in valores(364 - semilla, 1000000, (fin / inicio * 1000000).round(), 90000)) v * inicio / 1000000]..[364] = fin;
      return {'precio': fin, 'fechaPrecio': dia(0), 'origen': origen, 'precios': l, 'antes': l[363], 'fechaAntes': dia(1)};
    }

    datos['conBolsa'] = true;
    datos['inversiones'] = [
      {
        'id': 'cripto:bitcoin', 'tipo': 'cripto', 'simbolo': 'BTC', 'nombre': 'Bitcoin', 'fuenteId': 'bitcoin', 'cantidad': 425000, 'costo': 380000,
        'realizado': 0, 'valor': 425850, ...precio(1, 870000, 1002000, 'coingecko'), 'valores': valores(200, 380000, 425850, 42000),
        'operaciones': [op('b', 200, 425000, 380000)],
      },
      {
        'id': 'accion:WALMEX', 'tipo': 'accion', 'simbolo': 'WALMEX', 'nombre': 'Walmart de México', 'fuenteId': '', 'cantidad': 2500000000, 'costo': 150000,
        'realizado': 0, 'valor': 146250, 'precio': 58.5, 'fechaPrecio': dia(6), 'origen': 'manual', 'valores': valores(120, 150000, 146250, 9000),
        'operaciones': [op('w', 120, 2500000000, 150000)],
      },
      for (final (id, tipo, s, n, f, a, b) in const [
        ('accion:AAPL*', 'accion', 'AAPL', 'Apple', 'AAPL*', 4700.0, 6210.5), ('otro:^IPC', 'otro', 'IPC', 'Índice de Precios y Cotizaciones', '^IPC', 61200.0, 66840.0),
      ])
        {
          'id': id, 'tipo': tipo, 'simbolo': s, 'nombre': n, 'fuenteId': f, 'cantidad': 0, 'costo': 0, 'realizado': 0, 'valor': 0,
          ...precio(tipo.length, a, b, 'databursatil'), 'valores': List.filled(365, 0), 'operaciones': <Object>[],
        },
    ];
    String adelante(int d) => dia(-d);
    datos['metas'] = [
      for (final (id, n, i, c, o, l, a) in [
        ('mv', 'Viaje a Oaxaca', 'airplane', 'azul', 900000, adelante(170), const [(6, 'ah', 90000), (36, 'ah', 120000), (66, 'ah', 140000)]),
        ('me', 'Emergencias', 'umbrella', 'verde', 0, '', const [(20, 'nu', 150000)]),
        ('mc', 'Celular', 'device-mobile', 'morado', 250000, '', const [(3, 'nu', 80000), (33, 'nu', 85000), (63, 'nu', 45000)]),
      ])
        {
          'id': id, 'nombre': n, 'icono': i, 'color': c, 'objetivo': o, 'limite': l, 'activa': true,
          'aportes': [for (final (d, t, m) in a) {'id': '$id$d', 'cuenta': t, 'fecha': dia(d), 'centavos': m}],
        },
    ];
    datos['fijos'] = [
      for (final (n, m, c, cada, l) in [
        ('Internet', 45000, 'Casa y servicios', 'mes', [2, 32]), ('Streaming', 21900, 'Personal y salidas', 'mes', [5, 35]), ('Renta', 280000, 'Casa y servicios', 'mes', [9, 40]),
      ])
        {
          'id': n, 'concepto': n, 'ingreso': false, 'categoria': c, 'cuenta': 'nu', 'centavos': m, 'cada': cada, 'desde': adelante(l.first), 'activo': true,
          'fechas': [for (final d in l) adelante(d)],
        },
    ];
    (datos['fijos']! as List).add({
      'id': 'Sueldo', 'concepto': 'Sueldo', 'ingreso': true, 'categoria': 'Sueldo', 'cuenta': 'nu', 'centavos': 520000, 'cada': 'quincena', 'desde': adelante(6), 'activo': true,
      'fechas': [adelante(6), adelante(20)],
    });
    datos['sugeridas'] = {for (final n in [...datos['egresos']! as List, ...datos['ingresos']! as List]) n: n};
    datos['rubros'] = [
      for (final (lista, tipo, iconos) in const [('egresos', 'egreso', 'iconos'), ('ingresos', 'ingreso', 'iconos'), ('grupos', 'grupo', 'iconosGrupo')])
        for (final n in datos[lista]! as List)
          {'id': '$tipo:$n', 'nombre': n, 'tipo': tipo, 'icono': (datos[iconos]! as Map)[n], 'grupo': (datos['grupoDe']! as Map)[n] ?? '', 'revisar': false},
    ];
    return datos;
  }
}

/// Lo que contesta el buscador de acciones.
final hallazgosInventados = jsonEncode([
  for (final (f, s, n, t, l) in const [
    ('WALMEX*', 'WALMEX', 'Wal-Mart de Mexico', 'accion', 'Bolsa mexicana'), ('WMT*', 'WMT', 'Walmart', 'accion', 'Mercado global'),
    ('^IPC', 'IPC', 'Índice de Precios y Cotizaciones', 'otro', 'Índice'),
  ])
    {'fuenteId': f, 'simbolo': s, 'nombre': n, 'tipo': t, 'lugar': l},
]);

Future<void> cargarLetras() async {
  for (final f in jsonDecode(await rootBundle.loadString('FontManifest.json')) as List) {
    final letra = FontLoader((f as Map)['family'] as String);
    for (final a in f['fonts'] as List) {
      letra.addFont(rootBundle.load((a as Map)['asset'] as String));
    }
    await letra.load();
  }
}

/// Abre la app con datos inventados. Los cambios al resultado se ven la próxima vez que la app pida el estado.
Future<Inventados> abrir(WidgetTester t, Brightness b, {Key? camara, bool asentar = true, bool nueva = false}) async {
  final datos = Inventados();
  if (nueva) datos.estado['primeraVez'] = true;
  t.view
    ..physicalSize = camara == null ? const Size(1080, 2160) : const Size(360, 720)
    ..devicePixelRatio = camara == null ? 2.7 : 1;
  addTearDown(t.view.reset);
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('mivaro'),
    (c) async => switch (c.method) { 'estado' => jsonEncode(datos.estado), 'aprobar' => true, 'buscarBolsa' => hallazgosInventados, 'creditosBolsa' => 199480, 'elegirArchivo' => true,
      'leerArchivo' => jsonEncode({'total': 48, 'nuevos': 46, 'entro': 3120000, 'gastado': 2154000, 'inicial': 0, 'desde': '2027-01-02', 'hasta': '2027-03-28'}), _ => null },
  );
  await t.pumpWidget(RepaintBoundary(
    key: camara,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: tema(b),
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Principal(),
    ),
  ));
  if (asentar) await t.pumpAndSettle();
  return datos;
}
