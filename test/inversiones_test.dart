import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/inversiones.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/resumen.dart';
import 'package:mivaro/vista.dart';

import '../tool/inventados.dart';

void main() {
  final llamadas = <MethodCall>[];
  late Map<String, dynamic> estado;
  Object? Function(MethodCall)? responde;

  Future<void> irA(WidgetTester t, {double ancho = 400, double alto = 860}) async {
    t.view
      ..physicalSize = Size(ancho, alto)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.text('Cartera'));
    await t.pumpAndSettle();
    await t.tap(find.text('Inversiones').hitTestable());
    await t.pumpAndSettle();
  }

  setUp(() {
    llamadas.clear();
    responde = null;
    temaElegido.value = ThemeMode.system;
    montosOcultos.value = false;
    estado = Inventados().estado;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('mivaro'), (c) async {
      llamadas.add(c);
      return c.method == 'estado' ? jsonEncode(estado) : responde?.call(c);
    });
  });

  Map<String, dynamic> pedido(String m) => jsonDecode(llamadas.lastWhere((c) => c.method == m).arguments as String) as Map<String, dynamic>;

  test('cantidades y precios', () {
    expect(cantidadDe('0.00000001'), 1);
    expect(cantidadDe('1,250.5'), 125050000000);
    for (final malo in ['', '0', '0.000000001', '1.2.3', '.']) {
      expect(cantidadDe(malo), isNull, reason: malo);
    }
    for (final c in [1, 425000, 100000000, 123456700000000]) {
      expect(cantidadDe(cantidadEscrita(c)), c);
    }
    expect([precioBonito(1002000), precioBonito(58.5), precioBonito(.25), precioBonito(.000012)], ['\$1,002,000', '\$58.50', '\$0.25', '\$0.000012']);
    expect([resultado(110, 100), resultado(90, 100), resultado(5, 5)], ['Ganas \$0.10 (10.0%)', 'Pierdes \$0.10 (10.0%)', 'Vale lo mismo que te costó']);
  });

  test('invertir baja lo que queda sin contar como egreso', () {
    const l = [Mov(fecha: '2027-01-02', concepto: '', categoria: '', ingreso: true, centavos: 1000)];
    const f = [('2026-12-01', -100), ('2027-01-05', -300), ('2027-01-07', 50)];
    final r = ResumenMes(l, DateTime(2027), flujos: f);
    expect([r.empezo, r.entro, r.gastado, r.invertido, r.quedo], [-100, 1000, 0, 250, 650]);
    final s = saldos(l, DateTime(2027, 1, 4), DateTime(2027, 1, 7), flujos: f);
    expect([for (final (_, v) in s) v], [900, 600, 600, 650]);
  });

  testWidgets('comprar cripto con una tarjeta', (t) async {
    await irA(t);
    await t.tap(find.byTooltip('Agregar inversión'));
    await t.pumpAndSettle();
    expect(find.text('Elige qué es'), findsOneWidget);
    await t.tap(find.text('Ethereum'));
    await t.enterText(find.byKey(const Key('cantidad')), '0.05');
    await t.enterText(find.byKey(const Key('monto')), '3200');
    await t.pump();
    expect(find.text('Sale a \$64,000 por ETH'), findsOneWidget);
    final nomina = find.bySemanticsLabel(RegExp('^Nómina')).hitTestable();
    await t.scrollUntilVisible(nomina, 150, scrollable: find.byType(Scrollable).hitTestable().first);
    await t.pumpAndSettle();
    await t.tap(nomina.first);
    await t.pumpAndSettle();
    expect(find.text('Baja lo que te queda, pero no cuenta como egreso.'), findsOneWidget);
    responde = (c) => c.method == 'precios' ? throw PlatformException(code: 'x', message: 'Sin internet') : null;
    await t.tap(find.text('Guardar compra de \$3,200'));
    await t.pumpAndSettle();
    expect(pedido('guardarOperacion'), {
      'id': '', 'fecha': iso(DateTime.now()), 'tipo': 'compra', 'cantidad': 5000000, 'centavos': 320000, 'cuenta': 'nu', 'nota': '',
      'activo': {'id': '', 'tipo': 'cripto', 'simbolo': 'ETH', 'nombre': 'Ethereum', 'fuenteId': 'ethereum'},
    });
    expect(find.text('Compra de ETH guardada'), findsOneWidget, reason: 'sin internet no se tapa con un error');
    expect(find.text('Sin internet'), findsNothing);
  });

  testWidgets('buscar otra, y decir si falla', (t) async {
    await irA(t);
    await t.tap(find.byTooltip('Agregar inversión'));
    await t.pumpAndSettle();
    expect(llamadas.where((c) => c.method == 'buscarCripto'), isEmpty);
    responde = (_) => throw PlatformException(code: 'x', message: 'Sin internet');
    await t.enterText(find.byKey(const Key('buscar cripto')), 'doge');
    await t.tap(find.byTooltip('Buscar'));
    await t.pumpAndSettle();
    expect(find.text('Sin internet'), findsOneWidget);
    responde = (c) => c.method == 'buscarCripto' ? '[{"fuenteId":"dogecoin","simbolo":"DOGE","nombre":"Dogecoin"}]' : null;
    await t.tap(find.byTooltip('Buscar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Dogecoin'));
    await t.pumpAndSettle();
    expect(t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Dogecoin')).selected, isTrue);
  });

  testWidgets('una acción lleva precio a mano y su compra se borra y se deshace', (t) async {
    await irA(t);
    await t.scrollUntilVisible(find.text('Walmart de México'), 120, scrollable: find.byType(Scrollable).hitTestable().first);
    await t.pumpAndSettle();
    await t.drag(find.byType(ListView).hitTestable().first, const Offset(0, -200));
    await t.pumpAndSettle();
    await t.tap(find.text('Walmart de México'));
    await t.pumpAndSettle();
    await t.tap(find.text('Poner precio'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('precio')), '61.25');
    await t.pump();
    await t.tap(find.text('Guardar \$61.25'));
    await t.pumpAndSettle();
    expect(pedido('ponerPrecio'), {'activo': 'accion:WALMEX', 'valor': 61.25});
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Ya lo tenías'));
    await t.pumpAndSettle();
    await t.drag(find.text('Ya lo tenías'), const Offset(260, 0));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await t.pumpAndSettle();
    expect(llamadas.lastWhere((c) => c.method == 'borrarOperacion').arguments, 'w');
    await t.tap(find.text('Deshacer'));
    await t.pumpAndSettle();
    expect([pedido('guardarOperacion')['id'], pedido('guardarOperacion')['tipo']], ['w', 'entrada']);
  });

  testWidgets('en Inicio va aparte, y si se apagan no aparecen', (t) async {
    await irA(t);
    final app = t.state<PrincipalState>(find.byType(Principal))..cartera.value = 0;
    app.ir(0);
    await t.pumpAndSettle();
    final fila = find.text('Inversiones, aprox.');
    await t.scrollUntilVisible(fila, 200, scrollable: find.byType(Scrollable).hitTestable().first);
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -150));
    await t.pumpAndSettle();
    await t.tap(fila);
    await t.pumpAndSettle();
    expect(find.text('Valor aproximado').hitTestable(), findsOneWidget);
    estado['verInversiones'] = false;
    await app.cargar();
    await t.pumpAndSettle();
    expect(find.text('Inversiones'), findsNothing);
    expect(find.textContaining('Entre tus 4'), findsOneWidget);
    app.ir(0);
    await t.pumpAndSettle();
    expect(fila, findsNothing);
  });

  testWidgets('sin inversiones invita a agregar, y sin precio nuevo lo dice', (t) async {
    estado['inversiones'] = <Object>[];
    await irA(t);
    expect(find.textContaining('no compra, no vende ni recomienda'), findsOneWidget);
    expect(find.text('Agregar la primera'), findsOneWidget);
  });

  testWidgets('jalar actualiza el precio y avisa si no se pudo', (t) async {
    await irA(t);
    responde = (c) => c.method == 'precios' ? throw PlatformException(code: 'x', message: 'Sin internet') : null;
    await t.fling(find.text('Valor aproximado'), const Offset(0, 400), 1200);
    await t.pumpAndSettle();
    expect(llamadas.where((c) => c.method == 'precios').last.arguments, isTrue);
    expect(find.text('Sin internet'), findsOneWidget);
  });

  for (final (nombre, ancho, alto, letra, modo) in [
    ('claro', 400.0, 800.0, 1.0, ThemeMode.light),
    ('oscuro', 400.0, 800.0, 1.0, ThemeMode.dark),
    ('angosto con letra al doble', 320.0, 640.0, 2.0, ThemeMode.light),
    ('tableta', 900.0, 700.0, 1.3, ThemeMode.dark),
  ]) {
    testWidgets('se puede usar en $nombre', (t) async {
      final s = t.ensureSemantics();
      t.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(t.platformDispatcher.clearAllTestValues);
      temaElegido.value = modo;
      Future<void> revisar({bool tamano = true}) async {
        await t.pumpAndSettle();
        if (tamano) await expectLater(t, meetsGuideline(androidTapTargetGuideline));
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        if (letra == 1) await expectLater(t, meetsGuideline(textContrastGuideline));
      }

      await irA(t, ancho: ancho, alto: alto);
      await revisar(tamano: letra < 2);
      final app = t.state<PrincipalState>(find.byType(Principal)), navegador = t.state<NavigatorState>(find.byType(Navigator));
      for (final p in [
        PantallaInversion(app, 'cripto:bitcoin'), PantallaInversion(app, 'accion:WALMEX'), FormaOperacion(estado: app.estado.value!),
        FormaOperacion(estado: app.estado.value!, inversion: app.estado.value!.inversiones.first, compra: false),
      ]) {
        navegador.push(MaterialPageRoute<void>(builder: (_) => p));
        await revisar(tamano: letra < 2);
        navegador.pop();
        await t.pumpAndSettle();
      }
      s.dispose();
    });
  }
}
