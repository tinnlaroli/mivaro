import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/fijos.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/metas.dart';

String _dia(int d) {
  final h = DateTime.now();
  return iso(DateTime(h.year, h.month, h.day + d));
}

/// La parte nativa, en chico: $5,000 en Nu, una de crédito, y lo que se vaya guardando.
class _Falsa {
  final metas = <Map<String, dynamic>>[], fijos = <Map<String, dynamic>>[], movimientos = <Map<String, dynamic>>[];
  final llamadas = <(String, Object?)>[];
  String? ruta;
  Map<String, String> sugeridas = {};
  List<String> ingresos = ['Sueldo'];
  int saldo = 500000;

  Map<String, dynamic> get estado => {
        'movimientos': movimientos, 'pendientes': <Object>[], 'sinLeer': <Object>[], 'saldo': saldo, 'porSubir': 0, 'numApps': 1, 'ultimaSync': 0,
        'cuentas': [
          {'id': 'nu', 'nombre': 'Nu', 'tipo': 'debito', 'color': 'azul', 'digitos': '', 'centavos': saldo},
          {'id': 'cr', 'nombre': 'Oro', 'tipo': 'credito', 'color': 'vino', 'digitos': '', 'centavos': 0},
        ],
        'metas': metas, 'fijos': fijos,
        'limites': <String, int>{}, 'conectado': false, 'permisoLeer': true, 'permisoAvisar': true, 'error': '', 'nombre': '',
        'sugeridas': sugeridas,
        'ingresos': ingresos, 'egresos': ['Comida', 'Casa'], 'grupos': <String>[], 'grupoDe': <String, String>{},
        'iconos': {'Comida': 'fork-knife', 'Sueldo': 'briefcase', 'Casa': 'house-line'}, 'iconosGrupo': <String, String>{},
      };

  void meta(String nombre, {int objetivo = 0, String limite = '', int lleva = 0}) => metas.add({
        'id': nombre, 'nombre': nombre, 'icono': 'airplane', 'color': 'azul', 'objetivo': objetivo, 'limite': limite, 'activa': true,
        'aportes': <Map<String, dynamic>>[if (lleva > 0) {'id': 'a0', 'cuenta': 'nu', 'fecha': _dia(0), 'centavos': lleva}],
      });

  void fijo(String concepto, int centavos, List<String> fechas, {bool ingreso = false}) => fijos.add({
        'id': concepto, 'concepto': concepto, 'ingreso': ingreso, 'categoria': ingreso ? 'Sueldo' : 'Casa', 'cuenta': 'nu', 'centavos': centavos,
        'cada': 'mes', 'desde': fechas.first, 'activo': true, 'fechas': fechas,
      });

  Object? atender(MethodCall c) {
    if (c.method == 'estado') return jsonEncode(estado);
    if (c.method == 'ruta') {
      final r = ruta;
      ruta = null;
      return r;
    }
    llamadas.add((c.method, c.arguments));
    Map<String, dynamic> p() => jsonDecode(c.arguments as String) as Map<String, dynamic>;
    switch (c.method) {
      case 'guardarMeta':
        metas.add({...p(), 'id': 'm${metas.length}', 'activa': true, 'aportes': <Map<String, dynamic>>[]});
      case 'apartar':
        final x = p();
        (metas.firstWhere((m) => m['id'] == x['meta'])['aportes'] as List)
            .insert(0, {'id': 'a${llamadas.length}', 'cuenta': x['cuenta'], 'fecha': _dia(0), 'centavos': x['centavos']});
        return 'a${llamadas.length}';
      case 'quitarAporte':
        for (final m in metas) {
          (m['aportes'] as List).removeWhere((a) => (a as Map)['id'] == c.arguments);
        }
      case 'terminarMeta':
        final x = p();
        metas.firstWhere((m) => m['id'] == x['meta'])['activa'] = !(x['cumplida'] as bool);
      case 'guardarFijo':
        final x = p();
        fijos.add({...x, 'id': 'f', 'fechas': [x['desde']]});
      case 'registrarFijo':
        final x = p(), f = fijos.firstWhere((f) => f['id'] == x['fijo']);
        f['fechas'] = [...f['fechas'] as List]..remove(x['fecha']);
        saldo -= ((x['mov'] as Map?)?['centavos'] ?? f['centavos']) as int;
        return 'mov1';
      case 'saltarFijo':
        final x = p(), f = fijos.firstWhere((f) => f['id'] == x['fijo']);
        f['fechas'] = [...f['fechas'] as List]..remove(x['fecha']);
    }
    return null;
  }
}

void main() {
  late _Falsa f;
  setUp(() {
    f = _Falsa();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('mivaro'), (c) async => f.atender(c));
  });

  Future<void> abrir(WidgetTester t, {double letra = 1, Size tamano = const Size(400, 860), bool metas = true}) async {
    t.view
      ..physicalSize = tamano
      ..devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    if (!metas) return;
    await t.tap(find.text('Cartera'));
    await t.pumpAndSettle();
    await t.tap(find.text('Metas'));
    await t.pumpAndSettle();
  }

  group('cuentas de una meta', () {
    final hoy = DateTime(2026, 3, 10);
    Meta meta(String limite, List<(String, int)> l, {int objetivo = 600000}) => Meta(
          nombre: 'x', objetivo: objetivo, limite: limite, aportes: [for (final (f, c) in l) Aporte(cuenta: 'nu', fecha: f, centavos: c)],
        );

    test('cuota del mes', () {
      expect(meta('2026-08-31', []).cuota(hoy), 100000, reason: 'marzo a agosto son 6');
      expect(meta('2026-08-05', []).cuota(hoy), 120000, reason: 'agosto ya no alcanza');
      expect(meta('2026-08-31', [('2026-03-02', 40000)]).cuota(hoy), 100000, reason: 'no cambia con lo de este mes');
      expect(meta('2026-08-31', [('2026-03-02', 40000)]).tocaEsteMes(hoy), 60000);
      expect(meta('2026-08-31', [('2026-03-02', 140000)]).tocaEsteMes(hoy), 0);
      expect(meta('2026-03-12', []).tocaEsteMes(hoy), 600000, reason: 'vence ya: todo');
      expect(meta('', []).cuota(hoy), 0);
      expect(meta('2026-08-31', [], objetivo: 0).cuota(hoy), 0);
    });

    test('a qué ritmo va', () {
      expect(meta('', []).llegada(hoy), null);
      // $2,000 en 60 días: los $4,000 que faltan tardan 120.
      expect(meta('', [('2026-02-20', 100000), ('2026-01-09', 100000)]).llegada(hoy), DateTime(2026, 7, 8));
      expect(meta('', [('2026-02-20', -100000)]).llegada(hoy), null);
      expect(meta('', [('2026-03-01', 600000)]).llegada(hoy), null, reason: 'ya está');
    });
  });

  test('falta para', () {
    final h = DateTime(2026, 4, 3, 23);
    expect([for (final d in ['2026-04-03', '2026-04-04', '2026-04-08', '2026-04-02', '2026-03-30']) faltaPara(d, h)], ['hoy', 'mañana', 'en 5 días', 'ayer', 'hace 4 días']);
  });

  testWidgets('crear una meta, apartar y deshacer', (t) async {
    await abrir(t);
    await t.tap(find.text('Crear mi primera meta'));
    await t.pumpAndSettle();
    await t.tap(find.text('Viaje'));
    await t.enterText(find.byKey(const Key('objetivo')), '8000');
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar Viaje'));
    await t.pumpAndSettle();
    expect(f.metas.single['objetivo'], 800000);
    expect(f.metas.single['icono'], 'airplane');

    await t.tap(find.text('Viaje'));
    await t.pumpAndSettle();
    await t.tap(find.text('Apartar'));
    await t.pumpAndSettle();
    expect(find.text('Oro'), findsNothing, reason: 'de una tarjeta de crédito no se aparta');
    await t.enterText(find.byKey(const Key('apartar')), '9000');
    await t.pumpAndSettle();
    expect(find.textContaining('Ahí solo hay \$5,000'), findsOneWidget);
    await t.enterText(find.byKey(const Key('apartar')), '2000');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('mover meta')));
    await t.pumpAndSettle();
    expect(find.text('25 % de \$8,000'), findsOneWidget);
    await t.tap(find.text('Deshacer'));
    await t.pumpAndSettle();
    expect(f.metas.single['aportes'], isEmpty);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });

  testWidgets('completarla festeja, y terminarla se puede deshacer', (t) async {
    f.meta('Viaje', objetivo: 100000, lleva: 60000);
    await abrir(t);
    await t.tap(find.text('Viaje'));
    await t.pumpAndSettle();
    await t.tap(find.text('Apartar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Lo que falta: \$400'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('mover meta')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 900));
    expect(t.takeException(), null);
    await t.pumpAndSettle();
    expect(find.text('¡La juntaste! Ya puedes usar ese dinero.'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    await t.tap(find.text('Usar este dinero'));
    await t.pumpAndSettle();
    await t.tap(find.text('Solo terminarla'));
    await t.pumpAndSettle();
    expect(f.metas.single['activa'], false);
    await t.tap(find.text('Deshacer'));
    await t.pumpAndSettle();
    expect(f.metas.single['activa'], true);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });

  testWidgets('avisa si se gastó lo apartado', (t) async {
    f.meta('Viaje', objetivo: 900000, lleva: 600000);
    await abrir(t);
    expect(find.text('Gastaste \$1,000 de lo apartado en Nu'), findsOneWidget);
    await t.tap(find.text('Gastaste \$1,000 de lo apartado en Nu'));
    await t.pumpAndSettle();
    await t.tap(find.text('Sacar \$1,000'));
    await t.pumpAndSettle();
    expect((f.metas.single['aportes'] as List).first['centavos'], -100000);
    expect(find.text('Gastaste \$1,000 de lo apartado en Nu'), findsNothing);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });

  testWidgets('Inicio dice lo que queda de verdad y registra con un toque', (t) async {
    f.meta('Viaje', objetivo: 800000, lleva: 100000);
    f.fijo('Luz', 40000, [_dia(2)]);
    f.fijo('Renta', 200000, [_dia(20)]);
    f.fijo('Sueldo', 500000, [_dia(10)], ingreso: true);
    await abrir(t, metas: false);
    // La renta cae después del sueldo: no se descuenta.
    expect(find.text('Libres de verdad: \$3,600'), findsOneWidget);
    await t.tap(find.text('Libres de verdad: \$3,600'));
    await t.pumpAndSettle();
    expect(find.text('Pagos que vienen'), findsOneWidget);
    await t.tapAt(const Offset(200, 40));
    await t.pumpAndSettle();
    expect(find.text('Toca en 2 días'), findsOneWidget);
    expect(find.text('Renta'), findsNothing, reason: 'solo lo de esta semana');
    await t.tap(find.byTooltip('Registrar Luz'));
    await t.pumpAndSettle();
    expect(f.llamadas.where((l) => l.$1 == 'registrarFijo').length, 1);
    expect(find.text('Libres de verdad: \$3,600'), findsOneWidget, reason: 'ya estaba descontado');
    await t.tap(find.text('Deshacer'));
    await t.pumpAndSettle();
    expect(jsonDecode(f.llamadas.last.$2! as String), {'fijo': 'Luz', 'fecha': _dia(2), 'mov': 'mov1'});
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });

  testWidgets('el recordatorio abre los pagos y se corrige el monto', (t) async {
    f.fijo('Luz', 40000, [_dia(0)]);
    f.ruta = 'fijos';
    await abrir(t, metas: false);
    expect(find.text('Pagos fijos'), findsOneWidget);
    await t.tap(find.text('Luz').first);
    await t.pumpAndSettle();
    expect(find.text('Registrar pago'), findsOneWidget);
    await t.tap(find.text('Registrar egreso de \$400'));
    await t.pumpAndSettle();
    final p = jsonDecode(f.llamadas.firstWhere((l) => l.$1 == 'registrarFijo').$2! as String) as Map;
    expect([p['fijo'], p['fecha'], (p['mov'] as Map)['categoria'], (p['mov'] as Map)['cuenta']], ['Luz', _dia(0), 'Casa', 'nu']);
    expect(find.textContaining('Registrado'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });

  testWidgets('agregar un pago fijo', (t) async {
    f.ruta = 'fijos';
    await abrir(t, metas: false);
    await t.tap(find.text('Agregar el primero'));
    await t.pumpAndSettle();
    expect(find.text('Sueldo'), findsOneWidget);
    await t.tap(find.text('Internet'));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('monto fijo')), '450');
    await t.pumpAndSettle();
    expect(find.text('Elige una categoría'), findsOneWidget);
    await t.ensureVisible(find.text('Casa'));
    await t.pumpAndSettle();
    await t.tap(find.text('Casa'));
    await t.pumpAndSettle();
    await t.tap(find.text('Guardar \$450'));
    await t.pumpAndSettle();
    expect([f.fijos.single['cada'], f.fijos.single['desde'], f.fijos.single['centavos']], ['mes', _dia(0), 45000]);
    expect(find.text('Al mes se te van cerca de'), findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });

  testWidgets('un ingreso fijo trae su categoría aunque se haya renombrado, y atrás regresa a elegir', (t) async {
    f.ruta = 'fijos';
    f.sugeridas = {'Sueldo': 'Nómina'};
    f.ingresos = ['Nómina'];
    await abrir(t, metas: false);
    await t.tap(find.text('Agregar el primero'));
    await t.pumpAndSettle();
    await t.tap(find.text('Luz'));
    await t.pumpAndSettle();
    expect(find.text('¿En qué categoría va?'), findsOneWidget, reason: 'no hay una que se parezca');
    await t.enterText(find.byKey(const Key('monto fijo')), '5200');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('¿Qué se repite?'), findsOneWidget);
    await t.tap(find.text('Sueldo'));
    await t.pumpAndSettle();
    expect(find.text('Nuevo ingreso fijo'), findsOneWidget);
    await t.tap(find.text('Guardar \$5,200'));
    await t.pumpAndSettle();
    final x = f.fijos.single;
    expect([x['concepto'], x['ingreso'], x['categoria'], x['cada'], x['centavos']], ['Sueldo', true, 'Nómina', 'quincena', 520000]);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
  });

  test('cuándo se repite', () {
    expect(
      [for (final (c, d) in const [('semana', '2026-12-28'), ('quincena', '2026-12-15'), ('quincena', '2026-12-31'), ('quincena', '2026-12-05'), ('quincena', '2026-12-20'),
        ('mes', '2026-12-05'), ('mes', '2026-12-31'), ('anio', '2026-12-05')]) cuandoSeRepite(c, d)],
      ['Cada lunes', 'El 15 y el último de cada mes', 'El 15 y el último de cada mes', 'El 5 y el 20 de cada mes', 'El 5 y el 20 de cada mes',
        'El 5 de cada mes', 'El 31 de cada mes, o el último', 'Cada 5 de diciembre'],
    );
  });

  testWidgets('cabe con letra grande en un teléfono chico', (t) async {
    f.meta('Un viaje muy largo a la playa con la familia', objetivo: 1200000, limite: _dia(200), lleva: 410000);
    f.fijo('Suscripción de películas y series', 40000, [_dia(1)]);
    await abrir(t, letra: 2, tamano: const Size(320, 640));
    await t.scrollUntilVisible(find.textContaining('Un viaje'), 80, scrollable: find.byType(Scrollable).hitTestable().first);
    await Scrollable.ensureVisible(t.element(find.textContaining('Un viaje')), alignment: .4);
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Un viaje'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Apartar'), 80, scrollable: find.byType(Scrollable).hitTestable().first);
    await Scrollable.ensureVisible(t.element(find.text('Apartar')), alignment: .4);
    await t.pumpAndSettle();
    await t.tap(find.text('Apartar'));
    await t.pumpAndSettle();
    expect(t.takeException(), null);
    t.state<NavigatorState>(find.byType(Navigator)).popUntil((r) => r.isFirst);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Nueva meta'));
    await t.pumpAndSettle();
    expect(find.byType(FormaMeta), findsOneWidget);
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await t.pumpAndSettle();
    t.state<PrincipalState>(find.byType(Principal)).abrirFijos();
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Agregar pago fijo'));
    await t.pumpAndSettle();
    expect(find.byType(FormaFijo), findsOneWidget);
    await t.tap(find.text('Luz').hitTestable());
    await t.pumpAndSettle();
    expect(find.byKey(const Key('monto fijo')), findsOneWidget);
    expect(t.takeException(), null);
  });
}
