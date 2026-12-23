// Dibuja las pantallas reales con datos inventados y las guarda en docs/capturas:
//   flutter test --update-goldens tool/capturas.dart
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/tema.dart';

void main() {
  String dia(int atras) => iso(DateTime.now().subtract(Duration(days: atras)));

  Map<String, dynamic> mov(int atras, String concepto, String categoria, int centavos, {int ingreso = 0}) => {
        'id': '$atras$concepto', 'fecha': dia(atras), 'concepto': concepto, 'categoria': categoria, 'ingreso': ingreso,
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

  final estado = {
    'movimientos': [
      ...inventados,
    ],
    'pendientes': [
      {
        'id': 1, 'app': 'Banco', 'texto': '', 'momento': DateTime.now().millisecondsSinceEpoch, 'tipo': 'GASTO',
        'centavos': 8500, 'lugar': 'Didi', 'categoria': 'Transporte y viajes', 'grupo': '', 'dolares': 0, 'aviso': '',
      },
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

  setUpAll(() async {
    for (final f in jsonDecode(await rootBundle.loadString('FontManifest.json')) as List) {
      final letra = FontLoader((f as Map)['family'] as String);
      for (final a in f['fonts'] as List) {
        letra.addFont(rootBundle.load((a as Map)['asset'] as String));
      }
      await letra.load();
    }
  });

  Future<void> abrir(WidgetTester t, Brightness b) async {
    t.view
      ..physicalSize = const Size(1080, 2160)
      ..devicePixelRatio = 2.7;
    addTearDown(t.view.reset);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('mivaro'),
      (c) async => c.method == 'estado' ? jsonEncode(estado) : null,
    );
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: tema(b),
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Principal(),
    ));
    await t.pumpAndSettle();
  }

  // Las pruebas cambian las sombras por bordes negros; aquí se quieren las de verdad.
  Future<void> guardar(WidgetTester t, String nombre) async {
    debugDisableShadows = false;
    t.renderObjectList(find.byType(PhysicalShape)).forEach((r) => r.markNeedsPaint());
    t.renderObjectList(find.byType(PhysicalModel)).forEach((r) => r.markNeedsPaint());
    await t.pump();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('../docs/capturas/$nombre.png'));
    debugDisableShadows = true;
  }

  for (final (b, sufijo) in [(Brightness.light, ''), (Brightness.dark, '-oscuro')]) {
    testWidgets('secciones$sufijo', (t) async {
      await abrir(t, b);
      await guardar(t, 'inicio$sufijo');
      await t.tap(find.text('Movimientos'));
      await t.pumpAndSettle();
      await guardar(t, 'movimientos$sufijo');
      await t.tap(find.text('Mes'));
      await t.pumpAndSettle();
      await guardar(t, 'mes$sufijo');
    });

    testWidgets('anotar$sufijo', (t) async {
      await abrir(t, b);
      await t.tap(find.text('Anotar'));
      await t.pumpAndSettle();
      await t.tap(find.text('4'));
      await t.tap(find.text('5'));
      await t.tap(find.text('Comida').last);
      await t.pumpAndSettle();
      await guardar(t, 'anotar$sufijo');
    });

    testWidgets('otras$sufijo', (t) async {
      await abrir(t, b);
      await t.tap(find.byTooltip('Ajustes'));
      await t.pumpAndSettle();
      await guardar(t, 'ajustes$sufijo');
      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Mes'));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView).last, const Offset(0, -420));
      await t.pumpAndSettle();
      await guardar(t, 'gastos$sufijo');
      await t.tap(find.text('Comida').last);
      await t.pumpAndSettle();
      await guardar(t, 'categoria$sufijo');
    });
  }
}
