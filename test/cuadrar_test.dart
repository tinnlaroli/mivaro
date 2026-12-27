import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/cuadrar.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/main.dart';

/// La parte nativa, en chico: una tarjeta con $1,250 y otra con $300.
class _Falsa {
  int saldo = 125000, diferencia = 0;
  String cuadro = '', tipo = 'debito';
  final movimientos = <Map<String, dynamic>>[];
  final cuadres = <Map<String, dynamic>>[], pases = <Map<String, dynamic>>[];

  Map<String, dynamic> mov(String id, String concepto, int centavos, {String cuenta = 'nu', int atras = 0}) => {
        'id': id, 'fecha': iso(DateTime.now().subtract(Duration(days: atras))), 'concepto': concepto, 'categoria': 'Comida', 'ingreso': 0,
        'centavos': centavos, 'notas': '', 'grupo': '', 'sync': 0, 'error': '', 'cuenta': cuenta,
      };

  Map<String, dynamic> get estado => {
        'movimientos': movimientos, 'pendientes': <Object>[], 'sinLeer': <Object>[], 'saldo': saldo + 30000, 'porSubir': 0, 'numApps': 1, 'ultimaSync': 0,
        'cuentas': [
          {
            'id': 'nu', 'nombre': 'Nu', 'tipo': tipo, 'color': 'azul', 'digitos': '', 'centavos': saldo, 'cuadro': cuadro, 'diferencia': diferencia,
            'pases': [{'fecha': iso(DateTime.now()), 'centavos': -2000, 'otra': 'Billetera'}],
          },
          {'id': 'ef', 'nombre': 'Billetera', 'tipo': 'efectivo', 'color': 'mostaza', 'digitos': '', 'centavos': 30000},
        ],
        'limites': <String, int>{}, 'conectado': true, 'permisoLeer': true, 'permisoAvisar': true, 'error': '', 'nombre': '',
        'ingresos': ['Sueldo'], 'egresos': ['Comida'], 'grupos': <String>[], 'grupoDe': {'Comida': ''},
        'iconos': {'Comida': 'fork-knife', 'Sueldo': 'briefcase'}, 'iconosGrupo': <String, String>{},
      };

  Object? atender(MethodCall c) {
    if (c.method == 'estado') return jsonEncode(estado);
    if (c.method == 'guardar') {
      final m = jsonDecode(c.arguments as String) as Map<String, dynamic>;
      movimientos.add({...m, 'id': 'nuevo${movimientos.length}', 'ingreso': m['ingreso'] == true ? 1 : 0, 'sync': 1, 'error': ''});
      if (m['cuenta'] == 'nu') saldo += (m['ingreso'] == true ? 1 : -1) * (m['centavos'] as int);
    }
    if (c.method == 'pasar') pases.add(jsonDecode(c.arguments as String) as Map<String, dynamic>);
    if (c.method != 'cuadrar') return null;
    final p = jsonDecode(c.arguments as String) as Map<String, dynamic>;
    cuadres.add(p);
    final falta = (p['contado'] as int) - (saldo - diferencia);
    if (falta == 0 || p['dejar'] == true) {
      saldo = p['contado'] as int;
      diferencia = falta;
    }
    if (falta == 0) cuadro = iso(DateTime.now());
    return falta;
  }
}

void main() {
  late _Falsa f;
  setUp(() {
    f = _Falsa();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('mivaro'), (c) async => f.atender(c));
  });

  Future<void> abrir(WidgetTester t, {double letra = 1, Size tamano = const Size(400, 860)}) async {
    t.view
      ..physicalSize = tamano
      ..devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.text('Cartera'));
    await t.pumpAndSettle();
  }

  Future<void> cuadrar(WidgetTester t, [String? monto]) async {
    await t.scrollUntilVisible(find.text('Cuadrar'), 80, scrollable: find.byType(Scrollable).hitTestable().first);
    await Scrollable.ensureVisible(t.element(find.text('Cuadrar')), alignment: .4);
    await t.pumpAndSettle();
    await t.tap(find.text('Cuadrar'));
    await t.pumpAndSettle();
    if (monto == null) return;
    await t.enterText(find.byKey(const Key('contado')), monto);
    await t.pumpAndSettle();
  }

  testWidgets('si coincide se guarda el día', (t) async {
    await abrir(t);
    await cuadrar(t);
    expect(find.text('Listo'), findsNothing, reason: 'falta escribir');
    await t.enterText(find.byKey(const Key('contado')), '1,250');
    await t.pumpAndSettle();
    await t.tap(find.text('Listo'));
    await t.pumpAndSettle();
    expect(f.cuadres, [{'cuenta': 'nu', 'contado': 125000, 'dejar': false}]);
    expect(find.text('Nu cuadra'), findsOneWidget);
    expect(find.text('Cuadró hoy.'), findsOneWidget);
  });

  testWidgets('anotar la compra que faltaba hace que cuadre solo', (t) async {
    await abrir(t);
    await cuadrar(t, '1100');
    expect(find.text('Hay \$150 menos en tu banco'), findsOneWidget);
    expect(find.text('Pase a Billetera'), findsOneWidget);
    await t.tap(find.text('Me faltó anotar algo'));
    await t.pumpAndSettle();
    expect(find.text('Elige una categoría'), findsOneWidget, reason: 'el monto ya viene puesto');
    await t.tap(find.text('Comida'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar egreso de \$150'));
    await t.pumpAndSettle();
    expect(f.movimientos.single['cuenta'], 'nu');
    expect(find.text('Cuadra'), findsOneWidget);
    expect(f.cuadro, isNotEmpty);
    await t.tap(find.text('Listo'));
    await t.pumpAndSettle();
    expect(f.cuadres.length, 1, reason: 'ya se había guardado');
  });

  testWidgets('dejarlo por aclarar y terminarlo después', (t) async {
    await abrir(t);
    await cuadrar(t, '1100');
    await t.tap(find.text('No sé qué fue'));
    await t.pumpAndSettle();
    expect([f.saldo, f.diferencia], [110000, -15000]);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Faltan \$150 por aclarar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Faltan \$150 por aclarar'));
    await t.pumpAndSettle();
    expect(find.text('Hay \$150 menos en tu banco'), findsOneWidget, reason: 'lo del banco ya viene escrito');
    // Aparece una parte.
    f.movimientos.add(f.mov('x', 'Pan', 10000));
    f.saldo -= 10000;
    await t.state<PrincipalState>(find.byType(Principal, skipOffstage: false)).cargar();
    await t.pumpAndSettle();
    expect([f.saldo, f.diferencia], [110000, -5000]);
    expect(find.text('Hay \$50 menos en tu banco'), findsOneWidget);
  });

  testWidgets('dinero de más se puede pasar desde otra tarjeta', (t) async {
    await abrir(t);
    await cuadrar(t, '1300');
    expect(find.text('Hay \$50 más en tu banco'), findsOneWidget);
    await t.tap(find.text('Pasé dinero'));
    await t.pumpAndSettle();
    await t.tap(find.text('Pasar \$50 a Nu'));
    await t.pumpAndSettle();
    expect(f.pases, [{'de': 'ef', 'a': 'nu', 'centavos': 5000}]);
  });

  testWidgets('una de crédito se compara como deuda', (t) async {
    f
      ..tipo = 'credito'
      ..saldo = -80000;
    await abrir(t);
    await cuadrar(t, '950');
    expect(find.text('Tu banco dice que debes \$150 más'), findsOneWidget);
    await t.enterText(find.byKey(const Key('contado')), '0');
    await t.pumpAndSettle();
    expect(find.text('Tu banco dice que debes \$800 menos'), findsOneWidget);
  });

  testWidgets('cabe con letra grande en un teléfono chico', (t) async {
    f.movimientos.addAll([f.mov('a', 'Tacos', 15000, cuenta: ''), f.mov('b', 'Pan', 3000)]);
    await abrir(t, letra: 2, tamano: const Size(320, 640));
    await cuadrar(t, '1100');
    await t.drag(find.byType(ListView).hitTestable().first, const Offset(0, -500));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  test('busca el que lo explica', () {
    final todos = [
      for (final m in [f.mov('sin', 'Tacos', 15000, cuenta: ''), f.mov('suyo', 'Pan', 15000), f.mov('otro', 'Luz', 9900, cuenta: 'ef')]) Mov.deJson(m),
    ];
    List<String> ids(int d) => [for (final m in sospechosos(todos, 'nu', d)) m.id];
    expect(ids(-15000), ['sin'], reason: 'faltó ponerle la tarjeta');
    expect(ids(15000), ['suyo'], reason: 'está de más');
    expect(ids(-9900), ['otro']);
    expect(ids(0), isEmpty);
  });
}
