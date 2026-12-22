// Dibuja las pantallas reales con datos inventados y las guarda en docs/capturas:
//   flutter test --update-goldens tool/capturas.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/tema.dart';

/// Letra con emojis a color. Cambia la ruta si no usas Windows.
const _emojis = r'C:\Windows\Fonts\seguiemj.ttf';

void main() {
  String dia(int atras) => iso(DateTime.now().subtract(Duration(days: atras)));

  Map<String, dynamic> mov(int atras, String concepto, String categoria, int centavos, {int ingreso = 0}) => {
        'id': '$atras$concepto', 'fecha': dia(atras), 'concepto': concepto, 'categoria': categoria, 'ingreso': ingreso,
        'centavos': centavos, 'notas': '', 'grupo': '', 'sync': 0, 'error': '',
      };

  final estado = {
    'movimientos': [
      mov(0, 'Tortillas y verdura', '🍗 Comida', 12000),
      mov(0, 'Taxi', '🚌 Transporte y viajes', 6500),
      mov(1, 'Recarga', '📱 Saldo y recargas', 5000),
      mov(1, 'Sueldo', '💼 Sueldo', 650000, ingreso: 1),
      mov(2, 'Farmacia', '💊 Salud', 18450),
    ],
    'pendientes': [
      {
        'id': 1, 'app': 'Banco', 'texto': '', 'momento': DateTime.now().millisecondsSinceEpoch, 'tipo': 'GASTO',
        'centavos': 8500, 'lugar': 'Didi', 'categoria': '🚌 Transporte y viajes', 'grupo': '', 'dolares': 0, 'aviso': '',
      },
    ],
    'sinLeer': <Object>[], 'saldo': 432000, 'porSubir': 0, 'numApps': 2, 'ultimaSync': 1, 'conectado': true,
    'permisoLeer': true, 'permisoAvisar': true, 'error': '', 'nombre': '',
    'ingresos': ['💼 Sueldo', '🛍️ Ventas'],
    'egresos': [
      '🍗 Comida', '🚌 Transporte y viajes', '🏡 Casa y servicios', '📱 Saldo y recargas', '💊 Salud',
      '🎓 Escuela y trámites', '🔧 Reparación y tecnología', '🎉 Personal y salidas', '💸 Efectivo',
    ],
    'grupos': ['🛒 Casa y comida', '🚕 Salidas y transporte'],
    'grupoDe': {'🍗 Comida': '🛒 Casa y comida'},
  };

  setUpAll(() async {
    Future<ByteData> archivo(String ruta) async => ByteData.sublistView(await File(ruta).readAsBytes());
    for (final f in jsonDecode(await rootBundle.loadString('FontManifest.json')) as List) {
      final letra = FontLoader((f as Map)['family'] as String);
      for (final a in f['fonts'] as List) {
        letra.addFont(rootBundle.load((a as Map)['asset'] as String));
      }
      await letra.load();
    }
    await (FontLoader('Emojis')..addFont(archivo(_emojis))).load();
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
    final base = tema(b);
    final letra = base.textTheme.apply(fontFamilyFallback: ['Emojis']);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(textTheme: letra),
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
    await t.tap(find.text('🍗 Comida').last);
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await guardar(t, 'anotar');
  });
}
