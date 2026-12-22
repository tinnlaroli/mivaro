import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'datos.dart';

class PantallaAjustes extends StatefulWidget {
  const PantallaAjustes({super.key});

  @override
  State<PantallaAjustes> createState() => _PantallaAjustesState();
}

class _PantallaAjustesState extends State<PantallaAjustes> with WidgetsBindingObserver {
  Estado? e;
  final codigo = TextEditingController(), nombre = TextEditingController();
  bool _nombreListo = false;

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
    codigo.dispose();
    nombre.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) cargar();
  }

  Future<void> cargar() async {
    final n = await Nativo.estado();
    if (!mounted) return;
    setState(() {
      e = n;
      if (!_nombreListo) {
        nombre.text = n.nombre;
        _nombreListo = true;
      }
    });
  }

  Future<void> hacer(Future<void> Function() f, [String? listo]) async {
    String? s = listo;
    try {
      await f();
    } on PlatformException catch (x) {
      s = x.message ?? 'Algo falló';
    }
    await cargar();
    if (s == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s)));
  }

  Widget _titulo(String s) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
        child: Text(s, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _paso(bool listo, String titulo, String detalle, VoidCallback f) => ListTile(
        leading: Icon(listo ? Icons.check_circle : Icons.radio_button_unchecked,
            color: listo ? Theme.of(context).colorScheme.primary : null),
        title: Text(titulo),
        subtitle: Text(detalle),
        trailing: const Icon(Icons.chevron_right),
        onTap: f,
      );

  @override
  Widget build(BuildContext context) {
    final e = this.e;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: e == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              _titulo('Detectar gastos'),
              _paso(e.numApps > 0, 'Apps de dinero', e.numApps == 0 ? 'Elige tus bancos' : 'Elegidas: ${e.numApps}', () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ElegirApps()));
                await cargar();
              }),
              _paso(e.permisoAvisar, 'Mostrar notificaciones', 'Para pedirte que apruebes cada gasto',
                  () => hacer(() => Nativo.hacer('pedirAvisar'))),
              _paso(e.permisoLeer, 'Leer notificaciones del banco', 'Solo se lee el texto de las apps que elegiste',
                  () => hacer(() => Nativo.hacer('pedirLeer'))),
              if (!e.permisoLeer)
                const Padding(
                  padding: EdgeInsets.fromLTRB(72, 0, 16, 8),
                  child: Text('Si Android dice "Configuración restringida", abre Información de la app, '
                      'toca los tres puntos y elige "Permitir configuración restringida".'),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Tu nombre como sale en el banco (opcional)',
                    helperText: 'Sirve para reconocer pases entre tus propias cuentas',
                    helperMaxLines: 2,
                  ),
                  onChanged: (s) => Nativo.texto('nombre', s),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: OutlinedButton(
                  onPressed: () => hacer(() => Nativo.hacer('probar'), 'Listo: baja la barra de notificaciones. Es de prueba, tócale Ignorar.'),
                  child: const Text('Enviar notificación de prueba'),
                ),
              ),
              _titulo('Hoja de Google'),
              if (e.conectado) ...[
                ListTile(
                  leading: Icon(e.error.isEmpty ? Icons.cloud_done_outlined : Icons.cloud_off),
                  title: Text(e.error.isEmpty ? 'Conectada' : e.error),
                  subtitle: Text(e.ultimaSync == 0 ? 'Todavía no se sincroniza' : 'Última vez: ${_hora(e.ultimaSync)}'),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    FilledButton(
                      onPressed: () => hacer(() => Nativo.hacer('sincronizar'), 'Sincronizando'),
                      child: const Text('Sincronizar ahora'),
                    ),
                    TextButton(
                      onPressed: () => hacer(() => Nativo.hacer('desconectar'), 'Desconectada. Tus datos siguen en el teléfono.'),
                      child: const Text('Desconectar'),
                    ),
                  ]),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    TextField(
                      controller: codigo,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: const InputDecoration(
                        labelText: 'Código de conexión',
                        helperText: 'Sale en Apps Script al ejecutar mostrarCodigo. No lo compartas: da acceso a tu hoja.',
                        helperMaxLines: 3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      onPressed: () => hacer(() async {
                        await Nativo.texto('conectar', codigo.text);
                        codigo.clear();
                      }, 'Conectada. Bajando tus movimientos'),
                      child: const Text('Conectar'),
                    ),
                  ]),
                ),
            ]),
    );
  }

  String _hora(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${diaBonito(iso(d)).toLowerCase()} a las ${d.hour}:${'${d.minute}'.padLeft(2, '0')}';
  }
}

class ElegirApps extends StatefulWidget {
  const ElegirApps({super.key});

  @override
  State<ElegirApps> createState() => _ElegirAppsState();
}

class _ElegirAppsState extends State<ElegirApps> {
  List<Map<String, dynamic>>? apps;

  @override
  void initState() {
    super.initState();
    Nativo.apps().then((l) {
      if (mounted) setState(() => apps = l);
    });
  }

  Future<void> guardar() async {
    await Nativo.elegirApps([
      for (final a in apps!)
        if (a['elegida'] == true) a['paquete'] as String,
    ]);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Apps de dinero')),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(onPressed: apps == null ? null : guardar, child: const Text('Guardar')),
          ),
        ),
        body: apps == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(children: [
                for (final a in apps!)
                  CheckboxListTile(
                    title: Text(a['nombre'] as String),
                    value: a['elegida'] as bool,
                    onChanged: (v) => setState(() => a['elegida'] = v),
                  ),
              ]),
      );
}
