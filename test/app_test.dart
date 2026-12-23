import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/carga.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/iconos.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/graficas.dart';
import 'package:mivaro/resumen.dart';
import 'package:mivaro/vista.dart';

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
        'limites': {'Comida': 10000}, 'conectado': true, 'permisoLeer': true, 'permisoAvisar': true, 'error': '', 'nombre': '',
        'ingresos': ['Sueldo'], 'egresos': ['Comida', 'Transporte y viajes'],
        'grupos': ['Casa y comida', 'Salidas y transporte'],
        'grupoDe': {'Comida': 'Casa y comida', 'Transporte y viajes': 'Salidas y transporte', 'Sueldo': ''},
        'iconos': {'Comida': 'fork-knife', 'Transporte y viajes': 'bus', 'Sueldo': 'briefcase'},
        'iconosGrupo': {'Casa y comida': 'shopping-cart', 'Salidas y transporte': 'taxi'},
      };

  setUp(() {
    llamadas.clear();
    temaElegido.value = ThemeMode.system;
    montosOcultos.value = false;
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
    await t.tap(find.text('Escribe el monto'));
    await t.pump();
    expect(llamadas.where((c) => c.method == 'guardar'), isEmpty);
    for (final c in ['4', '5', '.', '5', '.', '0', '7']) {
      await t.tap(find.text(c).last); // el segundo punto y el tercer decimal no entran
    }
    await t.tap(find.text('Comida').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar gasto de \$45.50'));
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

  Mov mov(String fecha, int centavos, {bool ingreso = false, String categoria = 'Comida', String concepto = 'Café'}) =>
      Mov(id: '$fecha$centavos', fecha: fecha, concepto: concepto, categoria: categoria, ingreso: ingreso, centavos: centavos);

  test('cuentas del mes y saldo por día', () {
    final l = [
      mov('2027-02-03', 500), mov('2027-01-31', 1000), mov('2027-01-31', 200, categoria: 'Salud'),
      mov('2027-01-02', 9000, ingreso: true), mov('2026-12-31', 4000),
    ];
    final r = ResumenMes(l, DateTime(2027, 1, 20));
    expect([r.empezo, r.entro, r.gastado, r.quedo], [-4000, 9000, 1200, 3800]);
    expect([for (final g in r.gastos()) (g.key, g.value)], [('Comida', 1000), ('Salud', 200)]);
    expect([r.porDia.length, r.porDia[30], r.gastadoHasta(30)], [31, 1200, 0]);
    final s = saldos(l, DateTime(2027, 1, 30), DateTime(2027, 2, 3));
    expect([for (final (_, v) in s) v], [5000, 3800, 3800, 3800, 3300]);
    expect(mesesHasta(DateTime(2027, 2), 3), [DateTime(2026, 12), DateTime(2027, 1), DateTime(2027, 2)]);
  });

  test('buscar sin acentos y por monto', () {
    final m = mov('2027-01-01', 123400);
    for (final si in ['', 'cafe', 'CAFÉ', 'comi', '1234', r'$1,23']) {
      expect(coincide(m, si), isTrue, reason: si);
    }
    for (final no in ['pan', '99', '1.2.3']) {
      expect(coincide(m, no), isFalse, reason: no);
    }
  });

  test('el mosaico reparte sin huecos ni encimes', () {
    const todo = Rect.fromLTWH(0, 0, 300, 200);
    final v = [50, 25, 12, 8, 5], r = Mosaico.repartir(v, todo);
    for (final (i, x) in r.indexed) {
      expect(x.width * x.height, closeTo(600 * v[i], .01));
      for (final y in r.skip(i + 1)) {
        expect(x.deflate(.01).overlaps(y.deflate(.01)), isFalse);
      }
    }
  });

  testWidgets('elegir tema, ocultar montos y deshacer', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Ocultar montos'));
    await t.pumpAndSettle();
    expect(find.text(r'$9,000'), findsNothing);
    await t.tap(find.text('Ignorar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Deshacer'));
    await t.pumpAndSettle();
    expect(llamadas.singleWhere((c) => c.method == 'recuperar').arguments, 7);
    await t.tap(find.byTooltip('Ajustes'));
    await t.pumpAndSettle();
    await t.tap(find.text('Oscuro'));
    await t.pumpAndSettle();
    expect(Theme.of(t.element(find.text('Apariencia'))).brightness, Brightness.dark);
    expect(llamadas.singleWhere((c) => c.method == 'ponerTema').arguments, 'oscuro');
  });

  testWidgets('poner un límite desde el mes', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.text('Mes'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.textContaining('Te pasaste'), 200, scrollable: find.byType(Scrollable).hitTestable().first);
    await t.ensureVisible(find.textContaining('Te pasaste'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Te pasaste'));
    await t.pumpAndSettle();
    await t.tap(find.text(r'Límite: $100 al mes'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('limite')), '250');
    await t.pump();
    await t.tap(find.text(r'Guardar límite de $250'));
    await t.pumpAndSettle();
    expect(jsonDecode(llamadas.singleWhere((c) => c.method == 'limite').arguments as String), {'categoria': 'Comida', 'centavos': 25000});
  });

  // Letra al doble en un teléfono angosto, tableta y los dos temas: nada se corta y todo se puede tocar.
  for (final (nombre, ancho, alto, letra, modo) in [
    ('normal claro', 400.0, 800.0, 1.0, ThemeMode.light),
    ('normal oscuro', 400.0, 800.0, 1.0, ThemeMode.dark),
    ('angosto con letra al doble', 320.0, 640.0, 2.0, ThemeMode.light),
    ('tableta', 900.0, 700.0, 1.3, ThemeMode.dark),
  ]) {
    testWidgets('se puede usar en $nombre', (t) async {
      final s = t.ensureSemantics();
      t.view
        ..physicalSize = Size(ancho, alto)
        ..devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      temaElegido.value = modo;
      Future<void> revisar({bool tamano = true}) async {
        await t.pumpAndSettle();
        if (tamano) await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        if (letra == 1) await expectLater(t, meetsGuideline(textContrastGuideline));
      }

      final navegador = find.byType(Navigator);
      await t.pumpWidget(const App());
      await revisar();
      await t.tap(find.byTooltip('Ajustes'));
      await revisar();
      t.state<NavigatorState>(navegador).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Movimientos'));
      await revisar();
      await t.tap(find.text('Mes'));
      await revisar();
      await t.tap(find.byTooltip('Anotar'));
      // Con la letra al doble, la lista deja una fila a medias sobre el teclado y su tamaño visible engaña.
      await revisar(tamano: letra < 2);
      s.dispose();
    });
  }
}
