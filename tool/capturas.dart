// Dibuja las pantallas reales con datos inventados y las guarda en docs/capturas:
//   flutter test --update-goldens tool/capturas.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'inventados.dart';

void main() {
  setUpAll(cargarLetras);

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
      await t.tap(find.text('Cartera'));
      await t.pumpAndSettle();
      await guardar(t, 'tarjetas$sufijo');
      await t.tap(find.text('Inversiones').hitTestable());
      await t.pumpAndSettle();
      await guardar(t, 'inversiones$sufijo');
      final apple = find.text('Apple');
      await t.scrollUntilVisible(apple, 120, scrollable: find.byType(Scrollable).hitTestable().first);
      await t.drag(find.byType(ListView).hitTestable().first, const Offset(0, -160));
      await t.pumpAndSettle();
      await t.tap(apple);
      await t.pumpAndSettle();
      await t.tap(find.text('1 año'));
      await t.pumpAndSettle();
      await guardar(t, 'accion$sufijo');
      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Buscar inversión'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('buscar inversion')), 'wal');
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      await guardar(t, 'buscar$sufijo');
      t.state<NavigatorState>(find.byType(Navigator)).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Mes'));
      await t.pumpAndSettle();
      await guardar(t, 'mes$sufijo');
    });

    testWidgets('anotar$sufijo', (t) async {
      await abrir(t, b);
      await t.tap(find.byTooltip('Anotar'));
      await t.pumpAndSettle();
      await t.tap(find.text('4'));
      await t.tap(find.text('5'));
      await t.tap(find.text('Comida').last);
      await t.pumpAndSettle();
      await guardar(t, 'anotar$sufijo');
    });

    testWidgets('tarjeta$sufijo', (t) async {
      await abrir(t, b);
      await t.tap(find.text('Cartera'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Agregar tarjeta'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('nombre')), 'Vacaciones');
      await t.enterText(find.byKey(const Key('saldo')), '2500');
      await t.tap(find.text('Ahorro').last);
      await t.pumpAndSettle();
      await guardar(t, 'tarjeta$sufijo');
      await t.scrollUntilVisible(find.byKey(const Key('diseno liso')), 120, scrollable: find.byType(Scrollable).hitTestable().first);
      await t.pumpAndSettle();
      await guardar(t, 'tarjeta-diseno$sufijo');
    });

    testWidgets('cuadrar$sufijo', (t) async {
      await abrir(t, b);
      await t.tap(find.text('Cartera'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Cuadrar'), 80, scrollable: find.byType(Scrollable).hitTestable().first);
      await Scrollable.ensureVisible(t.element(find.text('Cuadrar')), alignment: .4);
      await t.pumpAndSettle();
      await t.tap(find.text('Cuadrar'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('contado')), '6280');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      await guardar(t, 'cuadrar$sufijo');
    });

    testWidgets('categorias$sufijo', (t) async {
      await abrir(t, b);
      await t.tap(find.byTooltip('Ajustes'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Categorías y grupos'), 100, scrollable: find.byType(Scrollable).hitTestable().first);
      await t.pumpAndSettle();
      await t.tap(find.text('Categorías y grupos'));
      await t.pumpAndSettle();
      await guardar(t, 'categorias$sufijo');
      await t.tap(find.text('Salud'));
      await t.pumpAndSettle();
      await guardar(t, 'categoria-editar$sufijo');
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
