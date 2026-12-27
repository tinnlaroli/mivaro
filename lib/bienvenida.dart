import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ajustes.dart';
import 'animar.dart';
import 'avisos.dart';
import 'carga.dart';
import 'datos.dart';
import 'iconos.dart';
import 'main.dart';
import 'metas.dart';
import 'piezas.dart';
import 'respaldo.dart';

/// Los primeros pasos de quien acaba de instalar: de qué se trata, cuánto tiene y si quiere que detecte sola.
class Bienvenida extends StatefulWidget {
  final PrincipalState app;
  final Estado e;
  const Bienvenida(this.app, this.e, {super.key});

  @override
  State<Bienvenida> createState() => _BienvenidaState();
}

class _BienvenidaState extends State<Bienvenida> {
  final paginas = PageController(), efectivo = TextEditingController(), banco = TextEditingController(), nombre = TextEditingController();
  int paso = 0;
  bool guardando = false;

  PrincipalState get app => widget.app;
  Estado get e => widget.e;

  @override
  void dispose() {
    paginas.dispose();
    efectivo.dispose();
    banco.dispose();
    nombre.dispose();
    super.dispose();
  }

  void ir(int i) {
    HapticFeedback.selectionClick();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => paso = i);
    quieto(context) ? paginas.jumpToPage(i) : paginas.animateToPage(i, duration: media, curve: entrada);
  }

  /// 0 si está vacío, null si no es un monto.
  int? monto(TextEditingController c) => RegExp(r'^[0.,\s]*$').hasMatch(c.text) ? 0 : centavosDe(c.text);

  /// Lo que ya se tenía entra con fecha del mes pasado, para que este no parezca de mucho ingreso.
  Future<void> guardar() async {
    final h = DateTime.now(), fecha = iso(DateTime(h.year, h.month, 0));
    final categoria = e.ingresos.contains('Otros ingresos') ? 'Otros ingresos' : e.ingresos.first;
    Future<void> poner(String cuenta, int n) =>
        Nativo.guardar(Mov(fecha: fecha, concepto: 'Lo que ya tenía', categoria: categoria, ingreso: true, centavos: n, cuenta: cuenta));
    setState(() => guardando = true);
    try {
      final ef = monto(efectivo)!, b = monto(banco)!;
      // Uno por uno y vaciando el que ya quedó: si el segundo falla, al repetir no se duplica el primero.
      if (ef > 0) {
        final ya = e.cuentas.where((c) => c.tipo == 'efectivo').firstOrNull?.id;
        await poner(ya ?? await Nativo.guardarCuenta(const Cuenta(nombre: 'Efectivo', tipo: 'efectivo', color: 'mostaza')) ?? '', ef);
        efectivo.clear();
      }
      if (b > 0) {
        final n = nombre.text.trim().isEmpty ? 'Mi banco' : nombre.text.trim();
        final ya = app.estado.value!.cuentas.where((c) => c.nombre.toLowerCase() == n.toLowerCase()).firstOrNull?.id;
        await poner(ya ?? await Nativo.guardarCuenta(Cuenta(nombre: n, tipo: 'debito')) ?? '', b);
        banco.clear();
      }
      await app.cargar();
      if (mounted) ir(2);
    } on PlatformException catch (x) {
      app.decir(Hecho(x.message ?? 'No se pudo guardar', null, Tono.falla));
      await app.cargar();
    }
    if (mounted) setState(() => guardando = false);
  }

  Future<void> recuperar() async {
    if (await PantallaRespaldo.recuperar(context, app)) await app.terminarBienvenida();
  }

  Widget _pagina({required Widget dibujo, required String titulo, required String texto, List<Widget> hijos = const []}) {
    final t = Theme.of(context);
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(child: dibujo),
              const SizedBox(height: 26),
              Semantics(header: true, child: Text(titulo, textAlign: TextAlign.center, style: t.textTheme.headlineMedium)),
              const SizedBox(height: 10),
              Text(texto, textAlign: TextAlign.center, style: t.textTheme.bodyLarge!.copyWith(color: t.colorScheme.onSurfaceVariant)),
              if (hijos.isNotEmpty) const SizedBox(height: 22),
              ...hijos,
            ]),
          ),
        ),
      ),
    );
  }

  Widget _campo(TextEditingController c, String texto, Key k, {bool esMonto = true}) => TextField(
        key: k, controller: c, enabled: !guardando, onChanged: (_) => setState(() {}),
        keyboardType: esMonto ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        textCapitalization: esMonto ? TextCapitalization.none : TextCapitalization.words,
        maxLength: esMonto ? null : 24,
        inputFormatters: [if (esMonto) FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
        decoration: InputDecoration(
          labelText: texto, prefixText: esMonto ? r'$ ' : null, counterText: '', errorText: esMonto && monto(c) == null ? 'Escribe un monto, por ejemplo 1500' : null,
        ),
      );

  Widget _punto(IconData i, String s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [IconoCirculo(i), const SizedBox(width: 14), Expanded(child: Text(s, style: Theme.of(context).textTheme.bodyLarge))]),
      );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context), ef = monto(efectivo), b = monto(banco), suma = (ef ?? 0) + (b ?? 0);
    final (texto, accion, otro, otraAccion) = switch (paso) {
      0 => ('Empezar', () => ir(1), 'Ya tengo un respaldo', recuperar),
      1 => (suma > 0 ? 'Empezar con ${pesos(suma)}' : 'Lo pongo después', ef == null || b == null || guardando ? null : guardar, null, null),
      2 => ('Activar detección', () async {
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaDeteccion(app)));
          await app.cargar();
          if (mounted) ir(3);
        }, 'Ahora no', () => ir(3)),
      _ => ('Ir a Inicio', app.terminarBienvenida, null, null),
    };
    return PopScope(
      canPop: paso == 0,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) ir(paso - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(children: [
            SizedBox(
              height: 52,
              child: Row(children: [
                const SizedBox(width: 6),
                if (paso > 0) IconButton(onPressed: () => ir(paso - 1), icon: const Icon(Iconos.volver), tooltip: 'Regresar'),
                const Spacer(),
                if (paso < 3) TextButton(onPressed: app.terminarBienvenida, child: const Text('Saltar')),
                const SizedBox(width: 8),
              ]),
            ),
            Expanded(
              child: PageView(controller: paginas, physics: const NeverScrollableScrollPhysics(), children: [
                _pagina(
                  dibujo: LogoTitulo(color: t.colorScheme.primary, pulso: paso),
                  titulo: 'Tu dinero, claro y contigo',
                  texto: 'Anota en segundos y mira a dónde se va.',
                  hijos: [
                    _punto(Iconos.telefono, 'Todo se queda en tu teléfono. Sin cuenta y sin anuncios.'),
                    _punto(Iconos.aviso, 'Si quieres, detecta tus compras con los avisos de tu banco.'),
                    _punto(Iconos.meta, 'Aparta para tus metas y para los pagos que vienen.'),
                  ],
                ),
                _pagina(
                  dibujo: Bolsillo(nivel: suma > 0 ? .7 : .12, color: 'verde', icono: 'coins', tam: 104),
                  titulo: '¿Cuánto tienes hoy?',
                  texto: 'Con esto sé cuánto te queda. Puede ser aproximado: lo corriges cuando quieras.',
                  hijos: [
                    _campo(efectivo, 'En efectivo', const Key('efectivo')),
                    const SizedBox(height: 12),
                    _campo(banco, 'En tu banco', const Key('banco')),
                    if ((b ?? 0) > 0) ...[const SizedBox(height: 12), _campo(nombre, '¿Cuál banco? (opcional)', const Key('nombre banco'), esMonto: false)],
                  ],
                ),
                _pagina(
                  dibujo: Icon(Iconos.aviso, size: 84, color: t.colorScheme.primary),
                  titulo: '¿Detecto tus compras?',
                  texto: 'Cuando tu banco avisa de un movimiento, lo leo y te pregunto si lo anoto.',
                  hijos: [
                    _punto(Iconos.banco, 'Solo leo las apps que tú elijas.'),
                    _punto(Iconos.listo, 'Nada se registra sin que digas que sí.'),
                    _punto(Iconos.telefono, 'Los avisos no salen de tu teléfono.'),
                  ],
                ),
                _pagina(
                  dibujo: Icon(Iconos.listo, size: 84, color: t.colorScheme.primary),
                  titulo: 'Ya quedó',
                  texto: '¿Quieres adelantar algo?',
                  hijos: [
                    for (final (i, titulo, detalle, f) in [
                      (Iconos.meta, 'Crear una meta de ahorro', 'Un viaje, un celular, emergencias', (BuildContext c) {
                        app.cartera.value = 2;
                        app.ir(2);
                        VistaMetas.nueva(app, app.context);
                      }),
                      (Iconos.repetir, 'Agregar mis pagos fijos', 'Renta, luz, suscripciones', (BuildContext c) => app.abrirFijos()),
                      (Iconos.excel, 'Traer mi hoja de Excel', 'Si ya llevabas tus cuentas', (BuildContext c) => app.importar()),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: Builder(
                            builder: (c) => ListTile(
                              leading: IconoCirculo(i), title: Text(titulo), subtitle: Text(detalle), trailing: const Icon(Iconos.derecha, size: 20),
                              onTap: () async {
                                await app.terminarBienvenida();
                                if (app.mounted) f(app.context);
                              },
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ]),
            ),
            Semantics(
              label: 'Paso ${paso + 1} de 4',
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 4; i++)
                  AnimatedContainer(
                    duration: dura(context, media),
                    curve: entrada,
                    margin: const EdgeInsets.all(4),
                    width: i == paso ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(color: i == paso ? t.colorScheme.primary : t.colorScheme.outlineVariant, borderRadius: BorderRadius.circular(4)),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 14, 26, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                FilledButton(
                  key: const Key('seguir'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  onPressed: accion,
                  child: Text(texto),
                ),
                if (otro != null) TextButton(onPressed: otraAccion, child: Text(otro)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
