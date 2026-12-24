// Graba un recorrido por la app, cuadro por cuadro y con datos inventados, en build/recorrido:
//   flutter test --update-goldens tool/recorrido.dart
// Después se une con ffmpeg; ver docs/6-pantallas.md.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mivaro/avisos.dart';

import 'inventados.dart';

void main() {
  setUpAll(cargarLetras);

  testWidgets('recorrido', (t) async {
    final carpeta = Directory('build/recorrido');
    if (carpeta.existsSync()) carpeta.deleteSync(recursive: true);
    carpeta.createSync(recursive: true);
    var n = 0;
    Future<void> grabar(int ms) async {
      for (var i = 0; i < ms ~/ 40; i++) {
        await t.pump(const Duration(milliseconds: 40));
        final capa = t.renderObject(find.byKey(const ValueKey('camara'))) as RenderRepaintBoundary;
        await t.runAsync(() async {
          final img = await capa.toImage();
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${carpeta.path}/${'${n++}'.padLeft(4, '0')}.png').writeAsBytesSync(png!.buffer.asUint8List());
          img.dispose();
        });
      }
    }

    debugDisableShadows = false;
    final datos = await abrir(t, Brightness.light, camara: const ValueKey('camara'), asentar: false);
    await grabar(1500);
    await t.tap(find.text('3 meses'));
    await grabar(700);
    await t.tap(find.text('Registrar'));
    datos.aprobar();
    await grabar(1200);
    await t.tap(find.byTooltip('Anotar'));
    await grabar(800);
    for (final c in ['1', '2', '5', '0']) {
      await t.tap(find.text(c).last);
      await grabar(200);
    }
    await t.tap(find.text('Salud').last);
    await grabar(500);
    await t.pump();
    datos.agregar(125000, 'Salud');
    await t.tap(find.byKey(const Key('guardar')));
    await grabar(1100);
    quitarAviso();
    await t.tap(find.text('Movimientos'));
    await grabar(700);
    final jalon = await t.startGesture(t.getCenter(find.text('Taxi').hitTestable().first));
    for (var i = 0; i < 9; i++) {
      await jalon.moveBy(const Offset(20, 0));
      await grabar(40);
    }
    await grabar(320);
    await jalon.up();
    await grabar(900);
    datos.quitar('0Taxi');
    await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await grabar(2000);
    quitarAviso();
    await t.tap(find.text('Cartera'));
    await grabar(900);
    final dedo = await t.startGesture(t.getCenter(find.bySemanticsLabel(RegExp('^Nómina'))));
    for (var i = 0; i < 6; i++) {
      await dedo.moveBy(const Offset(28, 0));
      await grabar(40);
    }
    await dedo.up();
    await grabar(1100);
    await t.tapAt(t.getTopLeft(find.bySemanticsLabel(RegExp('^Efectivo,'))) + const Offset(60, 20));
    await grabar(1300);
    await t.tap(find.text('Inversiones').hitTestable());
    await grabar(1700);
    await t.tap(find.text('Bitcoin'));
    await grabar(1900);
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await grabar(800);
    await t.tap(find.text('Mes'));
    await grabar(1200);
    await t.tap(find.byTooltip('Mes anterior'));
    await grabar(1000);
    await t.drag(find.byType(ListView).hitTestable().last, const Offset(0, -260));
    await grabar(700);
    await t.tap(find.text('Comida').first);
    await grabar(1200);
    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await grabar(700);
    debugDisableShadows = true;
    await t.pumpAndSettle();
  });
}
