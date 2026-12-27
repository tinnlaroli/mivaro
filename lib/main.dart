import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'actualizar.dart';
import 'ajustes.dart';
import 'animar.dart';
import 'anotar.dart';
import 'avisos.dart';
import 'bienvenida.dart';
import 'candado.dart';
import 'carga.dart';
import 'categoria.dart';
import 'datos.dart';
import 'fijos.dart';
import 'iconos.dart';
import 'importar.dart';
import 'inicio.dart';
import 'menu.dart';
import 'mes.dart';
import 'movimientos.dart';
import 'piezas.dart';
import 'tarjetas.dart';
import 'tema.dart';
import 'vista.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Antes del primer cuadro, para que la pantalla de carga ya salga con el tema elegido.
  temaElegido.value = temas[await Nativo.tema()] ?? ThemeMode.system;
  candadoPuesto.value = await Nativo.candado();
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => Candado(
        hijo: (tapa) => ValueListenableBuilder(
        valueListenable: temaElegido,
        builder: (_, modo, _) => MaterialApp(
          builder: tapa,
          title: 'MiVaro',
          debugShowCheckedModeBanner: false,
          theme: tema(Brightness.light),
          darkTheme: tema(Brightness.dark),
          themeMode: modo,
          locale: const Locale('es', 'MX'),
          supportedLocales: const [Locale('es', 'MX')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Arranque(hijo: (listo) => Principal(alListo: listo)),
        ),
        ),
      );
}

/// Marco de la app: guarda el estado, cambia de sección y hace lo que piden las pantallas.
class Principal extends StatefulWidget {
  /// Avisa cuando ya hay algo que mostrar; `yaMismo` si se abrió directo a un formulario.
  final void Function({bool yaMismo})? alListo;
  const Principal({super.key, this.alListo});

  @override
  State<Principal> createState() => PrincipalState();
}

class PrincipalState extends State<Principal> with WidgetsBindingObserver {
  final estado = ValueNotifier<Estado?>(null);
  String? falla;
  int seccion = 0;
  bool _ocupado = false, _primera = true;

  /// Se queda hasta terminar los primeros pasos, aunque ya haya datos.
  bool _bienvenida = false;

  /// Qué se ve en Cartera: 0 tarjetas, 1 inversiones, 2 metas.
  final cartera = ValueNotifier(0);

  /// Por dónde va la moneda de Anotar entre el menú y el formulario.
  final viaje = ProxyAnimation(kAlwaysDismissedAnimation);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Nativo.alCambiar(cargar);
    cargar();
    _buscarVersion();
    precios();
  }

  /// En silencio: sin internet no pasa nada y se vuelve a intentar al abrir.
  Future<void> _buscarVersion() async {
    try {
      if (await Nativo.buscarVersion()) await cargar();
    } on PlatformException catch (_) {}
  }

  /// Por su cuenta va en silencio y se queda con el último precio; si alguien lo pide, dice qué pasó.
  Future<void> precios({bool forzar = false, bool callado = false}) async {
    try {
      if (await Nativo.precios(forzar: forzar)) await cargar();
    } on PlatformException catch (x) {
      // Pudo fallar solo una de las fuentes.
      if (forzar) await cargar();
      if (forzar && !callado) decir(Hecho(x.message ?? 'No se pudieron actualizar los precios', null, Tono.falla));
    }
  }

  /// Después de anotar una compra o una venta.
  Future<void> trasOperacion(Hecho h) async {
    await cargar();
    decir(h);
    if (estado.value?.preciosSolos ?? false) await precios(forzar: true, callado: true);
  }

  void verVersion() => abrirVersion(context, this);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Nativo.alCambiar(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    cargar();
    precios();
  }

  Future<void> cargar() async {
    try {
      final n = await Nativo.estado();
      if (!mounted) return;
      if (_primera) {
        _primera = false;
        montosOcultos.value = n.ocultar;
        _bienvenida = n.primeraVez;
      }
      setState(() {
        estado.value = n;
        falla = null;
      });
      // Se deja pendiente si ya hay un formulario abierto, para no perder lo escrito.
      if (_ocupado) return;
      final ruta = await Nativo.ruta();
      if (!mounted) return;
      widget.alListo?.call(yaMismo: ruta != null);
      if (ruta == null) return;
      if (ruta == 'nuevo') {
        anotar();
      } else if (ruta == 'archivo') {
        importar(yaElegido: true);
      } else if (ruta == 'fijos') {
        abrirFijos();
      } else if (ruta.startsWith('aviso:')) {
        final id = int.tryParse(ruta.substring(6));
        final d = n.pendientes.where((x) => x.id == id).firstOrNull;
        if (d != null) anotar(aviso: d);
      }
    } on PlatformException catch (x) {
      if (!mounted) return;
      setState(() => falla = x.message ?? 'No se pudieron leer los datos');
      widget.alListo?.call();
    }
  }

  /// [desde] es lo que se tocó: el formulario crece desde ahí.
  Future<void> anotar({Mov? mov, Detectado? aviso, (Fijo, String)? fijo, BuildContext? desde, bool moneda = false, bool enCirculo = false}) async {
    final e = estado.value;
    if (e == null || _ocupado) return;
    _ocupado = true;
    // Taparía la barra del formulario.
    quitarAviso();
    final pagina = Anotar(estado: e, mov: mov, aviso: aviso, fijo: fijo);
    final hecho = moneda && desde != null
        ? await abrirDesdeMoneda<Hecho>(context, desde, pagina, viaje)
        : enCirculo && desde != null
        ? await abrirEnCirculo<Hecho>(context, desde, pagina, icono: Iconos.agregar)
        : await abrirDesde<Hecho>(context, desde, pagina);
    _ocupado = false;
    await cargar();
    if (hecho != null) decir(hecho);
  }

  Future<void> importar({bool yaElegido = false}) async {
    if (_ocupado) return;
    _ocupado = true;
    final hecho = await importarArchivo(context, yaElegido: yaElegido);
    _ocupado = false;
    await cargar();
    if (hecho != null) decir(hecho);
  }

  void decir(Hecho h) {
    if (!mounted) return;
    avisar(context, h, alDeshacer: h.deshacer == null ? null : () => hacer(h.deshacer!, const Hecho('Listo, quedó como estaba')));
  }

  Future<void> hacer(Future<Object?> Function() f, [Hecho? listo]) async {
    try {
      await f();
      if (listo != null) decir(listo);
    } on PlatformException catch (x) {
      decir(Hecho(x.message ?? 'Algo falló', null, Tono.falla));
    }
    await cargar();
  }

  /// Quien llama ya preguntó con [confirmarBorrar].
  Future<void> borrar(Mov m) =>
      hacer(() => Nativo.borrar(m.id), Hecho('Se eliminó ${m.concepto}', () => Nativo.guardar(m), Tono.borrado));

  void ignorar(Detectado d) =>
      hacer(() => Nativo.ignorar(d.id), Hecho('${d.titulo}: ignorado', () => Nativo.recuperar(d.id), Tono.nota));

  final _secciones = GlobalKey<SeccionesState>();

  /// Tocar la sección en la que ya estás la regresa al principio.
  void ir(int i) {
    HapticFeedback.selectionClick();
    if (i == seccion) return _secciones.currentState?.subir();
    setState(() => seccion = i);
  }

  Future<void> terminarBienvenida() async {
    await hacer(() => Nativo.hacer('bienvenida'));
    if (mounted) setState(() => _bienvenida = false);
  }

  void abrirFijos() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaFijos(this)));

  void abrirAjustes() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PantallaAjustes(this)));

  void abrirCategoria(String nombre, DateTime mes, {bool esGrupo = false, required BuildContext desde, Color? color}) {
    final e = estado.value!;
    abrirEnCirculo<void>(
      context, desde, PantallaCategoria(this, nombre: nombre, mes: mes, esGrupo: esGrupo),
      color: color ?? Tonos.de(context).gastoTexto,
      icono: Iconos.de((esGrupo ? e.iconosGrupo : e.iconos)[nombre]),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: dura(context, media),
        child: KeyedSubtree(key: ValueKey((falla != null, estado.value == null, _bienvenida)), child: _marco(context)),
      );

  Widget _marco(BuildContext context) {
    final e = estado.value, ancha = MediaQuery.sizeOf(context).width >= 600;
    if (falla != null) {
      return Scaffold(
        body: Center(
          child: Vacio(
            icono: Iconos.falta,
            titulo: 'No pude abrir tus datos',
            detalle: falla!,
            acciones: [FilledButton(onPressed: cargar, child: const Text('Intentar otra vez'))],
          ),
        ),
      );
    }
    if (e == null) return EsqueletoInicio(conBarra: !ancha);
    if (_bienvenida) return Bienvenida(this, e);
    final cuerpo = ValueListenableBuilder(
      valueListenable: montosOcultos,
      builder: (_, _, _) =>
          Secciones(key: _secciones, actual: seccion, children: [SeccionInicio(this, e), SeccionMovimientos(this, e), SeccionCartera(this, e), SeccionMes(this, e)]),
    );
    return PopScope(
      canPop: seccion == 0,
      onPopInvokedWithResult: (salio, _) {
        if (!salio) ir(0);
      },
      child: Scaffold(
        // En el teléfono, Anotar va en la misma línea del menú y no tapa nada.
        floatingActionButton: !ancha
            ? null
            : Builder(
                builder: (context) => FloatingActionButton(
                  onPressed: () => anotar(desde: context, enCirculo: true),
                  tooltip: 'Anotar',
                  child: const Icon(Iconos.agregar),
                ),
              ),
        bottomNavigationBar: ancha
            ? null
            : Menu(
                actual: seccion,
                alElegir: ir,
                viaje: viaje,
                alAnotar: (desde) => anotar(desde: desde, moneda: true),
              ),
        extendBody: true,
        body: !ancha
            ? cuerpo
            : Row(children: [
                SafeArea(
                  child: NavigationRail(
                    selectedIndex: seccion,
                    onDestinationSelected: ir,
                    labelType: NavigationRailLabelType.all,
                    destinations: [for (final (n, i) in secciones) NavigationRailDestination(icon: Icon(i), label: Text(n))],
                  ),
                ),
                Expanded(child: cuerpo),
              ]),
      ),
    );
  }
}
