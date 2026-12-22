import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/carga.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/iconos.dart';
import 'package:mivaro/main.dart';

void main() {
  final llamadas = <MethodCall>[];

  Map<String, dynamic> estado() => {
        'movimientos': [
          {
            'id': 'a', 'fecha': iso(DateTime.now()), 'concepto': 'Pollo', 'categoria': 'Comida', 'ingreso': 0,
            'centavos': 12050, 'notas': '', 'grupo': 'Casa y comida', 'sync': 1, 'error': '',
          },
        ],
        'pendientes': [
          {
            'id': 7, 'app': 'Banco', 'texto': 'Compraste…', 'momento': DateTime.now().millisecondsSinceEpoch,
            'tipo': 'GASTO', 'centavos': 8500, 'lugar': 'DIDI', 'categoria': 'Transporte y viajes',
            'grupo': 'Salidas y transporte', 'dolares': 0, 'aviso': '',
          },
        ],
        'sinLeer': [], 'saldo': 900000, 'porSubir': 1, 'numApps': 1, 'ultimaSync': 0,
        'conectado': true, 'permisoLeer': true, 'permisoAvisar': true, 'error': '', 'nombre': '',
        'ingresos': ['Sueldo'], 'egresos': ['Comida', 'Transporte y viajes'],
        'grupos': ['Casa y comida', 'Salidas y transporte'],
        'grupoDe': {'Comida': 'Casa y comida', 'Transporte y viajes': 'Salidas y transporte', 'Sueldo': ''},
        'iconos': {'Comida': 'fork-knife', 'Transporte y viajes': 'bus', 'Sueldo': 'briefcase'},
        'iconosGrupo': {'Casa y comida': 'shopping-cart', 'Salidas y transporte': 'taxi'},
      };

  setUp(() {
    llamadas.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mivaro'), (c) async {
      llamadas.add(c);
      return switch (c.method) { 'estado' => jsonEncode(estado()), 'aprobar' => true, _ => null };
    });
  });

  test('montos', () {
    expect(pesos(123450), '\$1,234.50');
    expect(pesos(-300000000), '-\$3,000,000');
    expect(pesos(5), '\$0.05');
    expect(centavosDe('1,234.5'), 123450);
    expect(centavosDe('.5'), 50);
    for (final malo in ['', '0', '1.2.3', '1.234', '.']) {
      expect(centavosDe(malo), isNull, reason: malo);
    }
  });

  test('cada icono del catálogo inicial existe en las pantallas', () {
    final kt = File('android/app/src/main/kotlin/io/github/tinnlaroli/mivaro/dominio/diario/CatalogoInicial.kt').readAsStringSync();
    final nombres = RegExp(r'to "([a-z-]+)"').allMatches(kt).map((m) => m[1]).toSet();
    expect(nombres, isNotEmpty);
    expect(nombres.difference(Iconos.porNombre.keys.toSet()), isEmpty);
  });

  testWidgets('la pantalla de carga da paso al inicio', (t) async {
    await t.pumpWidget(const App());
    await t.pump(const Duration(seconds: 1));
    expect(find.bySemanticsLabel('Cargando'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.byType(LogoAnimado), findsNothing);
    expect(find.text('Quedan').hitTestable(), findsOneWidget);
  });

  testWidgets('anotar un gasto con monto y categoría', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    expect(find.text('\$9,000'), findsOneWidget);
    await t.tap(find.text('Anotar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pump();
    expect(llamadas.where((c) => c.method == 'guardar'), isEmpty);
    await t.enterText(find.byKey(const Key('monto')), '45.5');
    await t.tap(find.widgetWithText(ChoiceChip, 'Comida'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar'));
    await t.pumpAndSettle();
    final m = jsonDecode(llamadas.singleWhere((c) => c.method == 'guardar').arguments as String) as Map;
    expect(m['centavos'], 4550);
    expect(m['concepto'], 'Comida');
    expect(m['grupo'], 'Casa y comida');
    expect(m['ingreso'], false);
    expect(m['fecha'], iso(DateTime.now()));
  });

  testWidgets('aprobar un movimiento detectado', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.text('Registrar'));
    await t.pumpAndSettle();
    expect(jsonDecode(llamadas.singleWhere((c) => c.method == 'aprobar').arguments as String), {'aviso': 7});
  });
}
