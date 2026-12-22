import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ajustes.dart';
import 'anotar.dart';
import 'carga.dart';
import 'datos.dart';
import 'iconos.dart';
import 'tema.dart';

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'MiVaro',
        debugShowCheckedModeBanner: false,
        theme: tema(Brightness.light),
        darkTheme: tema(Brightness.dark),
        locale: const Locale('es', 'MX'),
        supportedLocales: const [Locale('es', 'MX')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Arranque(hijo: (listo) => Inicio(alListo: listo)),
      );
}

class Inicio extends StatefulWidget {
  /// Avisa cuando ya hay algo que mostrar; `yaMismo` si se abrió directo a un formulario.
  final void Function({bool yaMismo})? alListo;
  const Inicio({super.key, this.alListo});

  @override
  State<Inicio> createState() => _InicioState();
}

class _InicioState extends State<Inicio> with WidgetsBindingObserver {
  Estado? e;
  String? falla;
  bool _formulario = false;
  DateTime mes = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Nativo.alCambiar(cargar);
    cargar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Nativo.alCambiar(null);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) cargar();
  }

  Future<void> cargar() async {
    try {
      final n = await Nativo.estado();
      if (!mounted) return;
      setState(() {
        e = n;
        falla = null;
      });
      // Se deja pendiente si ya hay un formulario abierto, para no perder lo escrito.
      if (_formulario) return;
      final ruta = await Nativo.ruta();
      if (!mounted) return;
      widget.alListo?.call(yaMismo: ruta != null);
      if (ruta == null) return;
      if (ruta == 'nuevo') {
        anotar();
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

  Future<void> anotar({Mov? mov, Detectado? aviso}) async {
    final estado = e;
    if (estado == null || _formulario) return;
    _formulario = true;
    final hecho = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => Anotar(estado: estado, mov: mov, aviso: aviso)),
    );
    _formulario = false;
    await cargar();
    if (hecho != null) decir(hecho);
  }

  void decir(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> hacer(Future<Object?> Function() f, String listo) async {
    try {
      await f();
      decir(listo);
    } on PlatformException catch (x) {
      decir(x.message ?? 'Algo falló');
    }
    await cargar();
  }

  Future<void> abrirAjustes() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PantallaAjustes()));
    Nativo.alCambiar(cargar);
    await cargar();
  }

  @override
  Widget build(BuildContext context) {
    final e = this.e;
    return Scaffold(
      appBar: AppBar(
        title: const Text('MiVaro'),
        actions: [IconButton(onPressed: abrirAjustes, icon: const Icon(Iconos.ajustes), tooltip: 'Ajustes')],
      ),
      floatingActionButton: e == null
          ? null
          : FloatingActionButton.extended(onPressed: anotar, icon: const Icon(Iconos.agregar), label: const Text('Anotar')),
      body: falla != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(falla!, textAlign: TextAlign.center)))
          : e == null
              ? const Center(child: LogoAnimado())
              : RefreshIndicator(
                  onRefresh: () async {
                    await Nativo.hacer('sincronizar');
                    await cargar();
                  },
                  child: _lista(e),
                ),
    );
  }

  Widget _lista(Estado e) {
    final clave = iso(mes).substring(0, 7);
    final delMes = e.movimientos.where((m) => m.fecha.startsWith(clave)).toList();
    final filas = <Widget>[];
    String? dia;
    for (final m in delMes) {
      if (m.fecha != dia) {
        dia = m.fecha;
        filas.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(diaBonito(m.fecha), style: Theme.of(context).textTheme.labelLarge),
        ));
      }
      filas.add(_fila(e, m));
    }
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        _saldo(e),
        if (!e.detecta)
          _nota(Iconos.sinAvisos, 'Falta activar la detección de gastos', 'Activar', abrirAjustes),
        if (!e.conectado)
          _nota(Iconos.hoja, 'Falta conectar la hoja de Google', 'Conectar', abrirAjustes),
        if (e.pendientes.isNotEmpty) _titulo('Por aprobar (${e.pendientes.length})'),
        for (final d in e.pendientes) _pendiente(e, d),
        if (e.sinLeer.isNotEmpty) _sinLeer(e),
        _resumenMes(e, delMes),
        if (delMes.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('No hay movimientos en este mes.', textAlign: TextAlign.center)),
        ...filas,
      ],
    );
  }

  Widget _titulo(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Text(s, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _nota(IconData i, String s, String boton, VoidCallback f) => ListTile(
        leading: Icon(i),
        title: Text(s),
        trailing: TextButton(onPressed: f, child: Text(boton)),
      );

  Widget _saldo(Estado e) {
    final t = Theme.of(context);
    final (icono, texto) = switch (e) {
      Estado(conectado: false) => (Iconos.telefono, 'Guardado en el teléfono'),
      Estado(:final error) when error.isNotEmpty => (Iconos.nubeFalla, error),
      Estado(porSubir: 1) => (Iconos.nubeSubir, '1 movimiento por subir a la hoja'),
      Estado(:final porSubir) when porSubir > 0 => (Iconos.nubeSubir, '$porSubir movimientos por subir a la hoja'),
      _ => (Iconos.nubeLista, 'Al día con la hoja'),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Quedan', style: t.textTheme.bodyLarge),
        Text(
          pesos(e.saldo),
          style: t.textTheme.displayMedium?.copyWith(
            color: e.saldo < 0 ? t.colorScheme.error : null,
          ),
        ),
        const SizedBox(height: 4),
        Row(children: [
          Icon(icono, size: 16, color: t.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(child: Text(texto, style: t.textTheme.bodySmall)),
        ]),
      ]),
    );
  }

  Widget _pendiente(Estado e, Detectado d) {
    final t = Theme.of(context);
    return Card.filled(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(d.titulo, style: t.textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text('${d.ingreso ? '+' : ''}${pesos(d.centavos)}${d.dolares ? ' USD' : ''}', style: t.textTheme.titleMedium!.monto),
            ),
          ]),
          Row(children: [
            if (d.categoria.isNotEmpty) ...[
              Icon(Iconos.de(e.iconos[d.categoria]), size: 16, color: t.colorScheme.primary),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                [d.categoria, d.app, diaBonito(iso(d.momento))].where((s) => s.isNotEmpty).join(' · '),
                style: t.textTheme.bodySmall,
              ),
            ),
          ]),
          if (d.aviso.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(d.aviso, style: t.textTheme.bodySmall?.copyWith(color: Tonos.de(context).ahorroTexto)),
            ),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(onPressed: () => hacer(() => Nativo.ignorar(d.id), 'Ignorado'), child: const Text('Ignorar')),
            TextButton(onPressed: () => anotar(aviso: d), child: const Text('Editar')),
            if (!d.dolares)
              FilledButton(
                onPressed: () => hacer(() => Nativo.aprobar(d.id), 'Registrado: ${pesos(d.centavos)}'),
                child: const Text('Registrar'),
              ),
          ]),
        ]),
      ),
    );
  }

  Widget _sinLeer(Estado e) => Plegable(
        titulo: Text('Avisos con monto que no entendí (${e.sinLeer.length})'),
        children: [
          for (final d in e.sinLeer)
            ListTile(
              title: Text(d.texto, maxLines: 4, overflow: TextOverflow.ellipsis),
              subtitle: Text('${d.app} · ${diaBonito(iso(d.momento))}'),
              onTap: () => anotar(aviso: d),
              trailing: IconButton(
                icon: const Icon(Iconos.cerrar),
                tooltip: 'Ignorar',
                onPressed: () => hacer(() => Nativo.ignorar(d.id), 'Ignorado'),
              ),
            ),
        ],
      );

  Widget _resumenMes(Estado e, List<Mov> l) {
    final t = Theme.of(context);
    int suma(Iterable<Mov> x) => x.fold(0, (a, m) => a + m.centavos);
    final gastos = l.where((m) => !m.ingreso);
    final porCategoria = <String, int>{};
    for (final m in gastos) {
      porCategoria[m.categoria] = (porCategoria[m.categoria] ?? 0) + m.centavos;
    }
    final orden = porCategoria.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final nombre = meses[mes.month - 1];
    return Column(children: [
      const SizedBox(height: 12),
      Row(children: [
        IconButton(
          onPressed: () => setState(() => mes = DateTime(mes.year, mes.month - 1)),
          icon: const Icon(Iconos.izquierda),
          tooltip: 'Mes anterior',
        ),
        Expanded(
          child: Text(
            '${nombre[0].toUpperCase()}${nombre.substring(1)} ${mes.year}',
            textAlign: TextAlign.center,
            style: t.textTheme.titleMedium,
          ),
        ),
        IconButton(
          onPressed: () => setState(() => mes = DateTime(mes.year, mes.month + 1)),
          icon: const Icon(Iconos.derecha),
          tooltip: 'Mes siguiente',
        ),
      ]),
      Plegable(
        titulo: Text('Gastado ${pesos(suma(gastos))}', style: t.textTheme.titleMedium!.monto),
        detalle: Text('Entró ${pesos(suma(l.where((m) => m.ingreso)))}'),
        children: [
          for (final c in orden) 
            ListTile(
              dense: true,
              leading: _icono(e, c.key),
              title: Text(c.key),
              trailing: Text(pesos(c.value), style: t.textTheme.bodyMedium!.monto)),
        ],
      ),
    ]);
  }

  Widget _icono(Estado e, String categoria) {
    final c = Theme.of(context).colorScheme;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: c.primary.withValues(alpha: .14), shape: BoxShape.circle),
      child: Icon(Iconos.de(e.iconos[categoria]), size: 22, color: c.primary),
    );
  }

  Widget _fila(Estado e, Mov m) {
    final t = Theme.of(context);
    return ListTile(
      leading: _icono(e, m.categoria),
      title: Text(m.concepto),
      subtitle: Text(
        m.error.isNotEmpty ? 'No se subió: ${m.error}' : '${m.categoria}${m.porSubir ? ' · por subir' : ''}',
        style: m.error.isNotEmpty ? TextStyle(color: t.colorScheme.error) : null,
      ),
      trailing: Text(
        '${m.ingreso ? '+' : '−'}${pesos(m.centavos)}',
        style: t.textTheme.titleMedium!.monto.copyWith(color: m.ingreso ? t.colorScheme.primary : Tonos.de(context).gastoTexto),
      ),
      onTap: () => anotar(mov: m),
    );
  }
}

/// Lista que se abre y se cierra, con la flecha del paquete de iconos.
class Plegable extends StatefulWidget {
  final Widget titulo;
  final Widget? detalle;
  final List<Widget> children;
  const Plegable({super.key, required this.titulo, this.detalle, required this.children});

  @override
  State<Plegable> createState() => _PlegableState();
}

class _PlegableState extends State<Plegable> {
  bool abierto = false;

  @override
  Widget build(BuildContext context) => ExpansionTile(
        shape: const Border(),
        title: widget.titulo,
        subtitle: widget.detalle,
        trailing: Icon(abierto ? Iconos.arriba : Iconos.abajo),
        onExpansionChanged: (a) => setState(() => abierto = a),
        children: widget.children,
      );
}
