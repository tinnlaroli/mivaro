// Dibuja las pantallas reales con datos inventados y las guarda en docs/capturas:
//   flutter test --update-goldens tool/capturas.dart
import 'dart:convert';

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

  final estado = {
    'movimientos': [
      mov(0, 'Tortillas y verdura', 'Comida', 12000),
      mov(0, 'Taxi', 'Transporte y viajes', 6500),
      mov(1, 'Recarga', 'Saldo y recargas', 5000),
      mov(1, 'Sueldo', 'Sueldo', 650000, ingreso: 1),
      mov(2, 'Farmacia', 'Salud', 18450),
    ],
    'pendientes': [
      {
        'id': 1, 'app': 'Banco', 'texto': '', 'momento': DateTime.now().millisecondsSinceEpoch, 'tipo': 'GASTO',
        'centavos': 8500, 'lugar': 'Didi', 'categoria': 'Transporte y viajes', 'grupo': '', 'dolares': 0, 'aviso': '',
      },
    ],
    'sinLeer': <Object>[], 'saldo': 432000, 'porSubir': 0, 'numApps': 2, 'ultimaSync': 1, 'conectado': true,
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
      home: const Inicio(),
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

  testWidgets('inicio', (t) async {
    await abrir(t, Brightness.light);
    await guardar(t, 'inicio');
  });

  testWidgets('inicio oscuro', (t) async {
    await abrir(t, Brightness.dark);
    await guardar(t, 'inicio-oscuro');
  });

  testWidgets('anotar', (t) async {
    await abrir(t, Brightness.light);
    await t.tap(find.text('Anotar'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('monto')), '45');
    await t.tap(find.text('Comida').last);
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await guardar(t, 'anotar');
  });
}
