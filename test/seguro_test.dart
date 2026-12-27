import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mivaro/ajustes.dart';
import 'package:mivaro/bienvenida.dart';
import 'package:mivaro/datos.dart';
import 'package:mivaro/main.dart';
import 'package:mivaro/vista.dart';

/// La parte nativa, en chico.
class _Falsa {
  final movimientos = <Map<String, dynamic>>[], cuentas = <Map<String, dynamic>>[
    {'id': 'efectivo', 'nombre': 'Efectivo', 'tipo': 'efectivo', 'color': 'mostaza', 'digitos': '', 'centavos': 0},
  ];
  final llamadas = <(String, Object?)>[];
  bool primeraVez = false, candado = false, huella = true;
  int fuera = 0, metas = 0;

  Map<String, dynamic> get estado => {
        'movimientos': movimientos, 'pendientes': <Object>[], 'sinLeer': <Object>[], 'porSubir': 0, 'numApps': 0, 'ultimaSync': 0,
        'saldo': movimientos.fold(0, (a, m) => a + (m['centavos'] as int)), 'cuentas': cuentas,
        'limites': <String, int>{}, 'conectado': false, 'permisoLeer': false, 'permisoAvisar': false, 'error': '', 'nombre': '',
        'ingresos': ['Sueldo', 'Otros ingresos'], 'egresos': ['Comida'], 'grupos': <String>[], 'grupoDe': <String, String>{},
        'iconos': <String, String>{}, 'iconosGrupo': <String, String>{}, 'primeraVez': primeraVez && movimientos.isEmpty, 'candado': candado,
      };

  Object? atender(MethodCall c) {
    if (c.method == 'estado') return jsonEncode(estado);
    if (c.method == 'fuera') return fuera;
    llamadas.add((c.method, c.arguments));
    switch (c.method) {
      case 'desbloquear': return huella;
      case 'ponerCandado':
        if (huella) candado = c.arguments as bool;
        return huella;
      case 'guardarCuenta':
        cuentas.add({...jsonDecode(c.arguments as String) as Map<String, dynamic>, 'id': 'c1'});
        return 'c1';
      case 'guardar':
        final m = jsonDecode(c.arguments as String) as Map<String, dynamic>;
        movimientos.add({...m, 'id': 'm${movimientos.length}', 'ingreso': 1, 'sync': 0, 'error': ''});
      case 'elegirArchivo' || 'crearArchivo': return true;
      case 'abrirRespaldo':
        if (c.arguments != 'caballo azul') throw PlatformException(code: 'error', message: 'La contraseña no es esa, o el archivo está dañado');
        return jsonEncode({'fecha': '2026-01-05', 'movimientos': 12, 'cuentas': 2, 'metas': 1});
      case 'restaurar': return 'sistema';
    }
    return null;
  }

  int veces(String m) => llamadas.where((l) => l.$1 == m).length;
}

void main() {
  late _Falsa f;
  setUp(() {
    f = _Falsa();
    candadoPuesto.value = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('mivaro'), (c) async => f.atender(c));
  });
  tearDown(() => candadoPuesto.value = false);

  Future<void> abrir(WidgetTester t, {double letra = 1, Size tamano = const Size(400, 860)}) async {
    t.view
      ..physicalSize = tamano
      ..devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
  }

  Future<void> irse(WidgetTester t, int milisegundos) async {
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.idle();
    f.fuera = milisegundos;
    for (final s in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pumpAndSettle();
  }

  group('candado', () {
    testWidgets('no deja ver nada hasta que Android confirma', (t) async {
      candadoPuesto.value = true;
      f.huella = false;
      await abrir(t);
      expect(find.text('Está cerrada'), findsOneWidget);
      expect(find.text('Quedan').hitTestable(), findsNothing);
      expect(f.veces('desbloquear'), 1);
      f.huella = true;
      await t.tap(find.text('Desbloquear'));
      await t.pumpAndSettle();
      expect(find.text('Está cerrada'), findsNothing);
      expect(find.text('Quedan').hitTestable(), findsOneWidget);
    });

    testWidgets('perdona un minuto y conserva lo que estaba abierto', (t) async {
      candadoPuesto.value = true;
      await abrir(t);
      await t.tap(find.byTooltip('Ajustes'));
      await t.pumpAndSettle();
      await irse(t, 20000);
      expect(f.veces('desbloquear'), 1, reason: 'solo al abrir');
      f.huella = false;
      await irse(t, 90000);
      expect(f.veces('desbloquear'), 2);
      expect(find.text('Está cerrada'), findsOneWidget);
      // Regresar no toca lo de abajo.
      unawaited(t.binding.handlePopRoute());
      await t.pumpAndSettle();
      f.huella = true;
      await t.tap(find.text('Desbloquear'));
      await t.pumpAndSettle();
      expect(find.byType(PantallaAjustes), findsOneWidget);
    });

    testWidgets('se pone en Ajustes, y sin huella no cambia', (t) async {
      await abrir(t);
      await t.tap(find.byTooltip('Ajustes'));
      await t.pumpAndSettle();
      final boton = find.text('Pedir huella al abrir');
      await t.scrollUntilVisible(boton, 150, scrollable: find.byType(Scrollable).hitTestable().first);
      await Scrollable.ensureVisible(t.element(boton), alignment: .4);
      await t.pumpAndSettle();
      f.huella = false;
      await t.tap(boton);
      await t.pumpAndSettle();
      expect(candadoPuesto.value, false);
      f.huella = true;
      await t.tap(boton);
      await t.pumpAndSettle();
      expect([candadoPuesto.value, f.candado], [true, true]);
      await irse(t, 90000);
      expect(f.veces('desbloquear'), 1);
    });
  });

  group('primeros pasos', () {
    testWidgets('guarda lo que ya se tenía, sin contarlo en este mes', (t) async {
      f.primeraVez = true;
      await abrir(t);
      await t.tap(find.text('Empezar'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('efectivo')), '350');
      await t.enterText(find.byKey(const Key('banco')), '4000');
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('nombre banco')), 'Nu');
      await t.pumpAndSettle();
      await t.tap(find.text('Empezar con \$4,350'));
      await t.pumpAndSettle();
      expect([for (final m in f.movimientos) (m['cuenta'], m['centavos'], m['categoria'])], [('efectivo', 35000, 'Otros ingresos'), ('c1', 400000, 'Otros ingresos')]);
      expect(f.cuentas.last['centavos'], 0, reason: 'el saldo lo pone el ingreso; si no, contaría doble');
      final h = DateTime.now();
      expect(f.movimientos.first['fecha'], iso(DateTime(h.year, h.month, 0)));
      expect(find.text('¿Detecto tus compras?'), findsOneWidget, reason: 'sigue aunque ya haya datos');
      await t.tap(find.text('Ahora no'));
      await t.pumpAndSettle();
      await t.tap(find.text('Crear una meta de ahorro'));
      await t.pumpAndSettle();
      expect(f.veces('bienvenida'), 1);
      expect(find.text('Nueva meta'), findsOneWidget);
    });

    testWidgets('se puede saltar', (t) async {
      f.primeraVez = true;
      await abrir(t);
      await t.tap(find.text('Saltar'));
      await t.pumpAndSettle();
      expect(find.byType(Bienvenida), findsNothing);
      expect(find.text('Quedan'), findsOneWidget);
      expect(f.veces('bienvenida'), 1);
    });

    testWidgets('no sale a quien ya usaba la app', (t) async {
      await abrir(t);
      expect(find.byType(Bienvenida), findsNothing);
    });

    testWidgets('caben con letra grande en un teléfono chico', (t) async {
      f.primeraVez = true;
      await abrir(t, letra: 2, tamano: const Size(320, 640));
      for (final b in ['Empezar', 'Lo pongo después', 'Ahora no']) {
        await t.tap(find.text(b));
        await t.pumpAndSettle();
      }
      expect(find.text('Ya quedó'), findsOneWidget);
    });
  });

  group('respaldo', () {
    Future<void> pantalla(WidgetTester t) async {
      await abrir(t);
      await t.tap(find.byTooltip('Ajustes'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Respaldo en un archivo'), 150, scrollable: find.byType(Scrollable).hitTestable().first);
      await Scrollable.ensureVisible(t.element(find.text('Respaldo en un archivo')), alignment: .4);
      await t.pumpAndSettle();
      await t.tap(find.text('Respaldo en un archivo'));
      await t.pumpAndSettle();
    }

    testWidgets('pide la contraseña dos veces', (t) async {
      await pantalla(t);
      await t.tap(find.text('Guardar un respaldo'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('clave')), 'caballo azul');
      await t.enterText(find.byKey(const Key('clave otra')), 'caballo');
      await t.pumpAndSettle();
      expect(find.text('No son iguales'), findsOneWidget);
      await t.tap(find.byKey(const Key('usar clave')));
      await t.pumpAndSettle();
      expect(f.veces('crearArchivo'), 0);
      await t.enterText(find.byKey(const Key('clave otra')), 'caballo azul');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('usar clave')));
      await t.pumpAndSettle();
      expect(f.llamadas, contains(('respaldar', 'caballo azul')));
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
    });

    testWidgets('recuperar pregunta antes de borrar lo que hay', (t) async {
      f.movimientos.add({'id': 'x', 'fecha': iso(DateTime.now()), 'concepto': 'Tacos', 'categoria': 'Comida', 'ingreso': 0, 'centavos': 100, 'notas': '', 'grupo': '', 'sync': 0, 'error': ''});
      await pantalla(t);
      await t.tap(find.text('Recuperar un respaldo'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('clave')), 'otra cosa');
      await t.pumpAndSettle();
      await t.tap(find.text('Abrir'));
      await t.pumpAndSettle();
      expect(find.text('La contraseña no es esa, o el archivo está dañado'), findsOneWidget);
      await t.enterText(find.byKey(const Key('clave')), 'caballo azul');
      await t.pumpAndSettle();
      await t.tap(find.text('Abrir'));
      await t.pumpAndSettle();
      expect(find.textContaining('trae 12 movimientos, 2 tarjetas, 1 meta'), findsOneWidget);
      expect(f.veces('restaurar'), 0);
      await t.tap(find.text('Cambiar todo'));
      await t.pumpAndSettle();
      expect(f.veces('restaurar'), 1);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
    });
  });
}
