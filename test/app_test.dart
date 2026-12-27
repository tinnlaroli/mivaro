import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/animar.dart';
import 'package:mivaro/avisos.dart';
import 'package:mivaro/carga.dart';
import 'package:mivaro/catalogos.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/iconos.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/menu.dart';
import 'package:mivaro/graficas.dart';
import 'package:mivaro/piezas.dart';
import 'package:mivaro/resumen.dart';
import 'package:mivaro/tema.dart';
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
        'cuentas': [
          {'id': 'nu', 'nombre': 'Nu', 'tipo': 'debito', 'color': 'azul', 'digitos': '1234', 'centavos': 500000},
          {'id': 'oro', 'nombre': 'Oro', 'tipo': 'credito', 'color': 'vino', 'digitos': '', 'centavos': -80000},
          {'id': 'ef', 'nombre': 'Cartera', 'tipo': 'efectivo', 'color': 'mostaza', 'digitos': '', 'centavos': 30000},
        ],
        'sinLeer': [], 'saldo': 900000, 'porSubir': 1, 'numApps': 1, 'ultimaSync': 0,
        'limites': {'Comida': 10000}, 'conectado': true, 'permisoLeer': true, 'permisoAvisar': true, 'error': '', 'nombre': '',
        'ingresos': ['Sueldo'], 'egresos': ['Comida', 'Transporte y viajes'],
        'grupos': ['Casa y comida', 'Salidas y transporte'],
        'grupoDe': {'Comida': 'Casa y comida', 'Transporte y viajes': 'Salidas y transporte', 'Sueldo': ''},
        'iconos': {'Comida': 'fork-knife', 'Transporte y viajes': 'bus', 'Sueldo': 'briefcase'},
        'iconosGrupo': {'Casa y comida': 'shopping-cart', 'Salidas y transporte': 'taxi'},
        'rubros': [
          for (final (id, n, t, i, g) in const [
            ('c', 'Comida', 'egreso', 'fork-knife', 'Casa y comida'), ('v', 'Transporte y viajes', 'egreso', 'bus', 'Salidas y transporte'),
            ('s', 'Sueldo', 'ingreso', 'briefcase', ''),
            ('gc', 'Casa y comida', 'grupo', 'shopping-cart', ''), ('gs', 'Salidas y transporte', 'grupo', 'taxi', ''),
          ])
            {'id': id, 'nombre': n, 'tipo': t, 'icono': i, 'grupo': g, 'revisar': false},
        ],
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

  test('todos los iconos se pueden elegir y tienen nombre', () {
    final deTemas = [for (final t in Iconos.temas.values) ...t.keys];
    expect(deTemas.toSet(), Iconos.porNombre.keys.toSet());
    expect(deTemas.length, Iconos.porNombre.length);
  });

  group('categorías y grupos', () {
    Future<void> abrir(WidgetTester t) async {
      t.view
        ..physicalSize = const Size(400, 860)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const App());
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Ajustes'));
      await t.pumpAndSettle();
      await t.tap(find.text('Categorías y grupos'));
      await t.pumpAndSettle();
    }

    Map<String, dynamic> pedido(String metodo) => jsonDecode(llamadas.singleWhere((c) => c.method == metodo).arguments as String) as Map<String, dynamic>;

    testWidgets('crear una', (t) async {
      await abrir(t);
      await t.tap(find.byKey(const Key('agregar rubro')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('nombre rubro')), 'comida');
      await t.pumpAndSettle();
      expect(find.text('Ya tienes una con ese nombre'), findsOneWidget);
      await t.tap(find.byKey(const Key('guardar rubro')));
      expect(llamadas.where((c) => c.method == 'guardarRubro'), isEmpty);
      await t.enterText(find.byKey(const Key('nombre rubro')), 'Antojos ');
      await t.tap(find.bySemanticsLabel('Pizza'));
      await t.tap(find.text('Grupo que se propone'));
      await t.pumpAndSettle();
      await t.tap(find.text('Casa y comida').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Guardar Antojos'));
      await t.pumpAndSettle();
      expect(pedido('guardarRubro'), {'id': '', 'nombre': 'Antojos', 'tipo': 'egreso', 'icono': 'pizza', 'grupo': 'Casa y comida'});
      expect(find.text('Antojos: guardada'), findsOneWidget);
    });

    testWidgets('eliminar una con movimientos pregunta a dónde pasan', (t) async {
      await abrir(t);
      await t.drag(find.text('Comida'), const Offset(300, 0));
      await t.pumpAndSettle();
      expect(find.text('¿Eliminar Comida?'), findsOneWidget);
      await t.tap(find.text('Elige a dónde'));
      await t.pumpAndSettle();
      expect(llamadas.where((c) => c.method == 'borrarRubro'), isEmpty);
      await t.tap(find.text('Transporte y viajes').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Pasar 1 movimiento y eliminar'));
      await t.pumpAndSettle();
      expect(pedido('borrarRubro'), {'id': 'c', 'tipo': 'egreso', 'destino': 'v'});
    });

    testWidgets('eliminar una sin movimientos solo confirma, y la única no se puede', (t) async {
      await abrir(t);
      await t.drag(find.text('Transporte y viajes'), const Offset(300, 0));
      await t.pumpAndSettle();
      await t.tap(find.text('Conservar'));
      await t.pumpAndSettle();
      expect(llamadas.where((c) => c.method == 'borrarRubro'), isEmpty);
      await t.tap(find.text('Ingresos'));
      await t.pumpAndSettle();
      await t.drag(find.text('Sueldo'), const Offset(300, 0));
      await t.pumpAndSettle();
      expect(find.text('Necesitas al menos una categoría de ingreso'), findsOneWidget);
      await t.tap(find.text('Grupos'));
      await t.pumpAndSettle();
      await t.drag(find.text('Salidas y transporte'), const Offset(300, 0));
      await t.pumpAndSettle();
      await t.tap(find.text('Eliminar').last);
      await t.pumpAndSettle();
      expect(pedido('borrarRubro'), {'id': 'gs', 'tipo': 'grupo', 'destino': ''});
    });

    testWidgets('acomodar arrastrando', (t) async {
      await abrir(t);
      double y(String s) => t.getCenter(find.text(s)).dy;
      expect(y('Comida'), lessThan(y('Transporte y viajes')));
      final g = await t.startGesture(t.getCenter(find.byType(Agarradera).first));
      await t.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 12; i++) {
        await g.moveBy(const Offset(0, 10));
        await t.pump(const Duration(milliseconds: 100));
      }
      await g.up();
      await t.pump(const Duration(milliseconds: 20));
      await t.pumpAndSettle();
      expect(pedido('ordenarRubros'), {'tipo': 'egreso', 'ids': ['v', 'c']});
      // Con una sola no hay nada que acomodar.
      await t.tap(find.text('Ingresos'));
      await t.pumpAndSettle();
      expect(find.byType(Agarradera), findsNothing);
    });

    testWidgets('desde Anotar se crea y queda elegida', (t) async {
      await t.pumpWidget(const App());
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Anotar'));
      await t.pumpAndSettle();
      await t.tap(find.text('5'));
      await t.tap(find.text('Nueva'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('nombre rubro')), 'Antojos');
      await t.pumpAndSettle();
      await t.tap(find.text('Guardar Antojos'));
      await t.pumpAndSettle();
      expect(find.text('Guardar egreso de \$5'), findsOneWidget);
      expect(find.text('Antojos'), findsOneWidget);
    });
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
    await t.tap(find.byTooltip('Anotar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Escribe el monto'));
    await t.pump();
    expect(llamadas.where((c) => c.method == 'guardar'), isEmpty);
    for (final c in ['4', '5', '.', '5', '.', '0', '7']) {
      await t.tap(find.text(c).last); // el segundo punto y el tercer decimal no entran
    }
    await t.tap(find.text('Comida').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar egreso de \$45.50'));
    await t.pumpAndSettle();
    final m = jsonDecode(llamadas.singleWhere((c) => c.method == 'guardar').arguments as String) as Map;
    expect(m['centavos'], 4550);
    expect(m['concepto'], 'Comida');
    expect(m['grupo'], 'Casa y comida');
    expect(m['ingreso'], false);
    expect(m['cuenta'], 'nu', reason: 'se propone la del frente');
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
      await t.tap(find.text('Cartera'));
      await revisar();
      await t.tap(find.byTooltip('Agregar tarjeta'));
      await revisar(tamano: letra < 2);
      t.state<NavigatorState>(navegador).push(MaterialPageRoute<void>(builder: (_) => PantallaCatalogos(t.state<PrincipalState>(find.byType(Principal, skipOffstage: false)))));
      await revisar(tamano: letra < 2);
      await t.tap(find.text('Comida').hitTestable());
      await revisar(tamano: letra < 2);
      t.state<NavigatorState>(navegador)..pop()..pop();
      await t.pumpAndSettle();
      t.state<NavigatorState>(navegador).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Mes'));
      await revisar();
      await t.tap(find.byTooltip('Anotar'));
      // Con la letra al doble, la lista deja una fila a medias sobre el teclado y su tamaño visible engaña.
      await revisar(tamano: letra < 2);
      s.dispose();
    });
  }

  testWidgets('el menú lleva la marca a la sección, aunque se cambie a medio camino', (t) async {
    t.view
      ..physicalSize = const Size(400, 860)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.text('Mes'));
    await t.pump(const Duration(milliseconds: 120));
    await t.pump(const Duration(milliseconds: 60));
    await t.tap(find.text('Movimientos').first);
    await t.pumpAndSettle();
    final marca = t.getCenter(find.byKey(const ValueKey('marca')));
    expect(marca.dx, closeTo(t.getCenter(find.descendant(of: find.byType(Menu), matching: find.text('Movimientos'))).dx, 1));
    expect(find.byTooltip('Anotar').hitTestable(), findsOneWidget);
  });

  testWidgets('la moneda abre Anotar, y si se cierra a medio camino regresa a su hueco', (t) async {
    t.view
      ..physicalSize = const Size(400, 860)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    final lugar = t.getCenter(find.byTooltip('Anotar'));
    expect(lugar.dx, 200);
    Rect circulo() => t.widget<ClipOval>(find.byKey(const ValueKey('circulo'))).clipper!.getClip(Size.zero);

    await t.tap(find.byTooltip('Anotar'));
    // En el primer cuadro Flutter solo mide la página.
    await t.pump();
    await t.pump();
    expect(circulo().center, lugar);
    expect(circulo().width, 56);
    await t.pump(const Duration(milliseconds: 320));
    final abierto = circulo();
    expect(abierto.width, greaterThan(56));
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await t.pump();
    expect(circulo().width, closeTo(abierto.width, 1));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('circulo')), findsNothing);
    expect(t.getCenter(find.byTooltip('Anotar')), lugar);

    // El nombre de abajo también lo abre, y el formulario queda completo y usable.
    await t.tap(find.descendant(of: find.byType(Menu), matching: find.text('Anotar')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('guardar')).hitTestable(), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await t.pumpAndSettle();
    expect(find.byTooltip('Anotar').hitTestable(), findsOneWidget);
  });

  testWidgets('tocar la sección en la que ya estás sube su lista', (t) async {
    t.view
      ..physicalSize = const Size(400, 420)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    for (final s in ['Inicio', 'Movimientos', 'Mes']) {
      final boton = find.descendant(of: find.byType(Menu), matching: find.text(s));
      await t.tap(boton);
      await t.pumpAndSettle();
      final lista = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).hitTestable().first;
      double donde() => t.state<ScrollableState>(lista).position.pixels;
      await t.drag(lista, const Offset(0, -120));
      await t.pumpAndSettle();
      final abajo = donde();
      expect(abajo, greaterThan(0), reason: s);
      await t.tap(boton);
      await t.pump();
      await t.pump(const Duration(milliseconds: 160));
      expect(donde(), inExclusiveRange(0, abajo), reason: '$s sube con animación');
      await t.pumpAndSettle();
      expect(donde(), 0, reason: s);
    }
  });

  group('cartera', () {
    Future<void> irA(WidgetTester t) async {
      t.view
        ..physicalSize = const Size(400, 860)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const App());
      await t.pumpAndSettle();
      await t.tap(find.text('Cartera'));
      await t.pumpAndSettle();
    }

    List<Object?> ordenes() => [for (final c in llamadas) if (c.method == 'ordenarCuentas') jsonDecode(c.arguments as String)];

    testWidgets('deslizar manda atrás y tocar trae al frente', (t) async {
      await irA(t);
      expect(find.text('\$4,500'), findsOneWidget, reason: 'la deuda se resta');
      expect(find.text('Con Nu'), findsOneWidget);
      await t.drag(find.bySemanticsLabel(RegExp('^Nu, débito')), const Offset(40, 0));
      await t.pumpAndSettle();
      expect(ordenes(), isEmpty, reason: 'un jalón corto regresa');
      await t.drag(find.bySemanticsLabel(RegExp('^Nu, débito')), const Offset(-300, 0));
      await t.pumpAndSettle();
      expect(find.text('Con Oro'), findsOneWidget);
      await t.tapAt(t.getTopLeft(find.bySemanticsLabel(RegExp('^Cartera, efectivo'))) + const Offset(60, 20));
      await t.pumpAndSettle();
      expect(ordenes(), [['oro', 'ef', 'nu'], ['ef', 'oro', 'nu']]);
      expect(find.text('Con Cartera'), findsOneWidget);
    });

    testWidgets('crear una de crédito guarda la deuda en negativo', (t) async {
      await irA(t);
      await t.tap(find.byTooltip('Agregar tarjeta'));
      await t.pumpAndSettle();
      await t.tap(find.text('Crédito'));
      await t.enterText(find.byKey(const Key('nombre')), 'Plata');
      await t.enterText(find.byKey(const Key('saldo')), '1,200');
      await t.enterText(find.byKey(const Key('digitos')), '4111111111111111');
      await t.scrollUntilVisible(find.byKey(const Key('diseno greca')), 120, scrollable: find.byType(Scrollable).hitTestable().first);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('diseno greca')));
      await t.pumpAndSettle();
      await t.tap(find.text('Guardar con deuda de \$1,200'));
      await t.pumpAndSettle();
      final c = jsonDecode(llamadas.singleWhere((c) => c.method == 'guardarCuenta').arguments as String) as Map;
      expect([c['nombre'], c['tipo'], c['centavos'], c['diseno']], ['Plata', 'credito', -120000, 'greca']);
      expect((c['digitos'] as String).length, lessThanOrEqualTo(4));
    });

    testWidgets('pasar dinero y deshacerlo', (t) async {
      await irA(t);
      await t.tap(find.text('Pasar dinero'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('pasar')), '300');
      await t.pump();
      await t.tap(find.text('Pasar \$300 a Oro'));
      await t.pumpAndSettle();
      await t.tap(find.text('Deshacer'));
      await t.pumpAndSettle();
      expect([for (final c in llamadas) if (c.method == 'pasar') jsonDecode(c.arguments as String)], [
        {'de': 'nu', 'a': 'oro', 'centavos': 30000},
        {'de': 'oro', 'a': 'nu', 'centavos': 30000},
      ]);
    });
  });

  testWidgets('avisa de una versión nueva, la baja y dice si falló', (t) async {
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var permiso = false;
    m.setMockMethodCallHandler(const MethodChannel('mivaro'), (c) async {
      llamadas.add(c);
      return switch (c.method) {
        'estado' => jsonEncode({...estado(), 'nueva': {'numero': '9.0.0', 'notas': '- Tarjetas', 'bytes': 21000000}}),
        'actualizar' => permiso,
        _ => null,
      };
    });
    Future<void> nativo(String metodo, Object? valor) => m.handlePlatformMessage(
        'mivaro', const StandardMethodCodec().encodeMethodCall(MethodCall(metodo, valor)), (_) {});
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.tap(find.text('Ya salió MiVaro 9.0.0'));
    await t.pumpAndSettle();
    expect(find.text('- Tarjetas'), findsOneWidget);
    await t.tap(find.text('Descargar e instalar (21 MB)'));
    await t.pumpAndSettle();
    expect(find.textContaining('Da permiso'), findsOneWidget);
    permiso = true;
    await t.tap(find.text('Descargar e instalar (21 MB)'));
    await t.pump();
    await nativo('avance', 40);
    await t.pumpAndSettle();
    await nativo('instalacion', 'Cancelaste la instalación');
    await t.pumpAndSettle();
    expect(find.text('Cancelaste la instalación'), findsOneWidget);
    expect(find.text('Descargar e instalar (21 MB)'), findsOneWidget, reason: 'se puede volver a intentar');
  });

  testWidgets('si los datos tardan se ve un esqueleto y luego el inicio', (t) async {
    final espera = Completer<void>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('mivaro'), (c) async {
      if (c.method != 'estado') return null;
      await espera.future;
      return jsonEncode(estado());
    });
    await t.pumpWidget(const App());
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(EsqueletoInicio).hitTestable(), findsOneWidget);
    expect(find.byType(LogoAnimado), findsNothing);
    espera.complete();
    await t.pumpAndSettle();
    expect(find.byType(EsqueletoInicio), findsNothing);
    expect(find.text('Quedan').hitTestable(), findsOneWidget);
  });

  testWidgets('el formulario crece desde el renglón y el gesto de volver lo encoge', (t) async {
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Pollo'), 120, scrollable: find.byType(Scrollable).hitTestable().first);
    await Scrollable.ensureVisible(t.element(find.text('Pollo')), alignment: .5);
    await t.pumpAndSettle();
    final fila = t.getRect(find.byType(FilaMov));
    Rect caja() => t.getRect(find.byKey(const ValueKey('caja')));
    await t.tap(find.text('Pollo'));
    await t.pump();
    await t.pump(); // el primer cuadro solo mide
    expect(caja(), rectMoreOrLessEquals(fila, epsilon: 1));
    await t.pumpAndSettle();
    final todo = caja();
    expect(todo, Offset.zero & const Size(800, 600));

    Future<void> gesto(String metodo, [double avance = 0]) => t.binding.defaultBinaryMessenger.handlePlatformMessage(
          'flutter/backgesture',
          const StandardMethodCodec().encodeMethodCall(MethodCall(
              metodo, metodo.contains('commit') || metodo.contains('cancel') ? null : {'touchOffset': [5.0, 300.0], 'progress': avance, 'swipeEdge': 0})),
          (_) {},
        );
    // Arrepentirse la regresa entera.
    await gesto('startBackGesture');
    await gesto('updateBackGestureProgress', .5);
    await t.pump();
    expect(caja().width, lessThanOrEqualTo(todo.width));
    expect(caja().height, lessThan(todo.height));
    await gesto('cancelBackGesture');
    await t.pumpAndSettle();
    expect(caja(), todo);
    // Soltarla la cierra sin volver a pantalla completa.
    await gesto('startBackGesture');
    await gesto('updateBackGestureProgress', 1);
    await t.pump();
    final suelta = caja().height;
    await gesto('commitBackGesture');
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    expect(caja().height, lessThanOrEqualTo(suelta + 1));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('caja')), findsNothing);
  });

  group('deslizar', () {
    Future<Finder> fila(WidgetTester t) async {
      t.view
        ..physicalSize = const Size(400, 860)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const App());
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: find.byType(Menu), matching: find.text('Movimientos')));
      await t.pumpAndSettle();
      return find.text('Pollo').hitTestable();
    }

    int cuantas(String metodo) => llamadas.where((c) => c.method == metodo).length;

    testWidgets('a la derecha elimina, pero antes pregunta', (t) async {
      final f = await fila(t), x = t.getTopLeft(f).dx;
      await t.drag(f, const Offset(70, 0));
      await t.pumpAndSettle();
      expect(find.text('Conservar'), findsNothing, reason: 'un jalón corto regresa');
      expect(t.getTopLeft(f).dx, x);

      await t.drag(f, const Offset(220, 0));
      await t.pumpAndSettle();
      expect(find.text('¿Eliminar Pollo?'), findsOneWidget);
      await t.tap(find.text('Conservar'));
      await t.pumpAndSettle();
      expect(cuantas('borrar'), 0);
      expect(t.getTopLeft(f).dx, x);

      await t.drag(f, const Offset(220, 0));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await t.pumpAndSettle();
      expect(llamadas.singleWhere((c) => c.method == 'borrar').arguments, 'a');
      expect(t.getTopLeft(find.text('Pollo').hitTestable()).dx, x, reason: 'si sigue en los datos, regresa');
      await t.tap(find.text('Deshacer'));
      await t.pumpAndSettle();
      expect(cuantas('guardar'), 1);
    });

    testWidgets('a la izquierda edita, y eliminar desde ahí también pregunta', (t) async {
      final f = await fila(t);
      await t.drag(f, const Offset(-220, 0));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('guardar')).hitTestable(), findsOneWidget);
      await t.tap(find.byTooltip('Eliminar'));
      await t.pumpAndSettle();
      expect(cuantas('borrar'), 0);
      await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await t.pumpAndSettle();
      expect(cuantas('borrar'), 1);
      expect(find.byKey(const Key('guardar')), findsNothing);
      expect(find.text('Se eliminó Pollo'), findsOneWidget);
    });

    testWidgets('un aviso del banco se registra a la derecha', (t) async {
      t.view
        ..physicalSize = const Size(400, 860)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(const App());
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Registrar'), 100, scrollable: find.byType(Scrollable).hitTestable().first);
      await t.pumpAndSettle();
      await t.drag(find.text('DIDI'), const Offset(230, 0));
      await t.pumpAndSettle();
      expect(cuantas('aprobar'), 1);
    });

    testWidgets('con TalkBack están las mismas acciones', (t) async {
      final s = t.ensureSemantics();
      await fila(t);
      final n = t.getSemantics(find.byType(FilaMov).hitTestable());
      expect(n.getSemanticsData().customSemanticsActionIds, hasLength(2));
      s.dispose();
    });
  });

  testWidgets('el aviso se va solo, y uno nuevo reemplaza al anterior', (t) async {
    late BuildContext c;
    await t.pumpWidget(MaterialApp(theme: ThemeData(extensions: const [Tonos.claro]), home: Builder(builder: (x) { c = x; return const SizedBox(); })));
    avisar(c, const Hecho('Uno'));
    await t.pumpAndSettle();
    expect(find.text('Uno'), findsOneWidget);
    avisar(c, const Hecho('Dos'));
    await t.pumpAndSettle();
    expect([find.text('Uno').evaluate().length, find.text('Dos').evaluate().length], [0, 1]);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Dos'), findsNothing);
    avisar(c, const Hecho('Tres'));
    await t.pumpAndSettle();
    await t.drag(find.text('Tres'), const Offset(0, -60));
    await t.pumpAndSettle();
    expect(find.text('Tres'), findsNothing);
  });

  testWidgets('una tarjeta y una categoría abren en círculo desde donde se tocó', (t) async {
    t.view
      ..physicalSize = const Size(400, 860)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    Rect circulo() => t.widget<ClipOval>(find.byKey(const ValueKey('circulo'))).clipper!.getClip(Size.zero);
    Future<void> revisar(Finder f, Offset centro) async {
      await t.tap(f);
      await t.pump();
      await t.pump();
      expect((circulo().center - centro).distance, lessThan(1));
      expect(circulo().width, 42);
      await t.pumpAndSettle();
      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('circulo')), findsNothing);
    }

    final comida = find.descendant(of: find.byType(FilaGasto).first, matching: find.byType(IconoCirculo));
    await t.scrollUntilVisible(comida, 100, scrollable: find.byType(Scrollable).hitTestable().first);
    await Scrollable.ensureVisible(t.element(comida), alignment: .5);
    await t.pumpAndSettle();
    await revisar(comida, t.getCenter(comida));
    await t.tap(find.text('Cartera'));
    await t.pumpAndSettle();
    final nu = find.bySemanticsLabel(RegExp('^Nu, débito'));
    await revisar(nu, t.getCenter(nu));
    final mas = find.byTooltip('Agregar tarjeta');
    await revisar(mas, t.getCenter(mas));
  });

  testWidgets('las listas abren y cierran espacio, y deshacer a medias no rompe nada', (t) async {
    Widget lista(String s) => MaterialApp(
          home: SingleChildScrollView(child: ListaViva(children: [for (final c in s.split('')) SizedBox(key: ValueKey(c), height: 100)])),
        );
    double alto() => t.getSize(find.byType(ListaViva)).height;
    await t.pumpWidget(lista('abc'));
    expect(alto(), 300);
    await t.pumpWidget(lista('ac'));
    await t.pump(const Duration(milliseconds: 100));
    expect(alto(), allOf(greaterThan(200), lessThan(300)));
    await t.pumpWidget(lista('abc'));
    await t.pumpAndSettle();
    expect(alto(), 300);
    await t.pumpWidget(lista('dabc'));
    await t.pumpAndSettle();
    expect(alto(), 400);
    expect(t.getTopLeft(find.byKey(const ValueKey('d')).last).dy, 0);
    await t.pumpWidget(lista('xyzwv'));
    await t.pump();
    expect(alto(), 500, reason: 'un cambio grande no se anima');
  });

  test('mezclar deja en su lugar lo que se fue', () {
    String? m(String a, String b) => mezclar(a.split(''), b.split(''), (x) => x)?.join();
    expect(m('abcd', 'ad'), 'abcd');
    expect(m('abc', 'xbc'), 'axbc');
    expect(m('abc', 'cab'), 'cab');
    expect(m('abcdef', 'x'), isNull);
  });

  testWidgets('con "Quitar animaciones" todo cambia al instante', (t) async {
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pumpWidget(const App());
    for (var i = 0; i < 6; i++) {
      await t.pump();
    }
    expect(find.text('Quedan').hitTestable(), findsOneWidget);
    await t.tap(find.text('Mes'));
    await t.pump();
    await t.pump();
    expect(find.text('En qué se fue').hitTestable(), findsOneWidget);
    expect(find.text('Quedan').hitTestable(), findsOneWidget);
    await t.tap(find.byTooltip('Anotar'));
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('guardar')).hitTestable(), findsOneWidget);
    expect(t.binding.transientCallbackCount, 0);
  });
}
