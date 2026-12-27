import 'package:flutter/material.dart';

import 'animar.dart';
import 'avisos.dart';
import 'bolsa.dart';
import 'catalogos.dart';
import 'datos.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';
import 'respaldo.dart';
import 'vista.dart';

const _repo = 'https://github.com/tinnlaroli/mivaro';

void _abrir(BuildContext c, Widget p) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => p));

/// Renglón de ajustes: qué es, cómo está y a dónde lleva.
class _Renglon extends StatelessWidget {
  final IconData icono;
  final String titulo, detalle;
  final VoidCallback alTocar;

  /// Si no es null, marca si ese paso ya quedó.
  final bool? listo;
  const _Renglon(this.icono, this.titulo, this.detalle, this.alTocar, {this.listo});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return MergeSemantics(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: margen),
        minTileHeight: 64,
        leading: IconoCirculo(icono),
        title: Text(titulo, style: t.textTheme.bodyLarge!.copyWith(fontWeight: FontWeight.w600)),
        subtitle: Text(detalle),
        trailing: listo == true
            ? Icon(Iconos.listo, color: t.colorScheme.primary, semanticLabel: 'Listo')
            : const Icon(Iconos.derecha, size: 20),
        onTap: alTocar,
      ),
    );
  }
}

class PantallaAjustes extends StatelessWidget {
  final PrincipalState app;
  const PantallaAjustes(this.app, {super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: app.estado,
        builder: (context, estado, _) {
          final e = estado!;
          final faltan = [e.numApps > 0, e.permisoAvisar, e.permisoLeer].where((x) => !x).length;
          return Scaffold(
            appBar: AppBar(title: const Text('Ajustes')),
            body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              const Seccion('Apariencia'),
              const _Tema(),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                secondary: const IconoCirculo(Iconos.ocultar),
                title: const Text('Ocultar montos al abrir'),
                subtitle: const Text('Se muestran al tocar el ojo'),
                value: e.ocultar,
                onChanged: (v) {
                  montosOcultos.value = v;
                  app.hacer(() => Nativo.ocultar(v));
                },
              ),
              const Seccion('Tus gastos'),
              _Renglon(
                Iconos.aviso,
                'Detección automática',
                e.cortada ? 'Se cortó: toca para reconectar' : faltan == 0 ? 'Activa en ${e.numApps == 1 ? '1 app' : '${e.numApps} apps'}' : faltan == 1 ? 'Falta 1 paso' : 'Faltan $faltan pasos',
                () => _abrir(context, PantallaDeteccion(app)),
                listo: faltan == 0 && !e.cortada,
              ),
              _Renglon(
                Iconos.etiqueta,
                'Categorías y grupos',
                '${cuantos(e.ingresos.length + e.egresos.length, 'categoría')} y ${cuantos(e.grupos.length, 'grupo')}',
                () => _abrir(context, PantallaCatalogos(app)),
              ),
              _Renglon(
                Iconos.repetir,
                'Pagos fijos',
                e.fijos.isEmpty ? 'Renta, luz, suscripciones: te aviso antes' : e.fijos.length == 1 ? '1 guardado' : '${e.fijos.length} guardados',
                app.abrirFijos,
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                secondary: const IconoCirculo(Iconos.calendario),
                title: const Text('Mostrar pagos fijos en Inicio'),
                value: e.verFijos,
                onChanged: (v) => app.hacer(() => Nativo.verFijos(v)),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                secondary: const IconoCirculo(Iconos.meta),
                title: const Text('Mostrar metas de ahorro'),
                subtitle: const Text('Al quitarlas de la vista no se borra nada'),
                value: e.verMetas,
                onChanged: (v) => app.hacer(() => Nativo.verMetas(v)),
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                secondary: const IconoCirculo(Iconos.accion),
                title: const Text('Mostrar inversiones'),
                subtitle: const Text('Al quitarlas de la vista no se borra nada'),
                value: e.verInversiones,
                onChanged: (v) => app.hacer(() => Nativo.verInversiones(v)),
              ),
              if (e.verInversiones)
                _Renglon(
                  Iconos.fondo,
                  'Precios de acciones',
                  e.conBolsa ? 'Conectado con DataBursatil' : 'Opcional: gratis, con tu clave de DataBursatil',
                  () => _abrir(context, PantallaBolsa(app)),
                  listo: e.conBolsa ? true : null,
                ),
              if (e.verInversiones && e.inversiones.any((i) => i.fuenteId.isNotEmpty))
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                  secondary: const IconoCirculo(Iconos.cripto),
                  title: const Text('Actualizar precios solos'),
                  subtitle: const Text('Al abrir la app. Nunca se envía cuánto tienes'),
                  value: e.preciosSolos,
                  onChanged: (v) => app.hacer(() => Nativo.preciosSolos(v)),
                ),
              const Seccion('Tus datos'),
              _Renglon(Iconos.excel, 'Traer de Excel o Google Sheets', 'Agrega los movimientos de un archivo .xlsx', app.importar),
              _Renglon(
                Iconos.hoja,
                'Hoja de Google conectada',
                !e.conectado
                    ? 'Opcional: guarda una copia que se actualiza sola'
                    : e.error.isNotEmpty
                        ? e.error
                        : e.ultimaSync == 0
                            ? 'Todavía no se sincroniza'
                            : 'Al día, ${_hora(e.ultimaSync)}',
                () => _abrir(context, PantallaHoja(app)),
                listo: e.conectado && e.error.isEmpty ? true : null,
              ),
              _Renglon(Iconos.bajar, 'Descargar la plantilla', 'Hoja lista para usar, en GitHub', () => Nativo.texto('abrir', '$_repo/tree/main/plantilla')),
              _Renglon(Iconos.guardar, 'Respaldo en un archivo', 'Con contraseña, para no perder nada', () => _abrir(context, PantallaRespaldo(app))),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                secondary: const IconoCirculo(Iconos.huella),
                title: const Text('Pedir huella al abrir'),
                subtitle: const Text('O el rostro o PIN de tu teléfono'),
                value: e.candado,
                onChanged: (v) => app.hacer(() async {
                  if (await Nativo.ponerCandado(v)) candadoPuesto.value = v;
                  return null;
                }),
              ),
              const Seccion('Actualizaciones'),
              _Renglon(
                Iconos.actualizar,
                e.nueva == null ? 'Buscar una versión nueva' : 'Actualizar a ${e.nueva!.numero}',
                'Tienes la ${e.version}',
                app.verVersion,
              ),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                secondary: const IconoCirculo(Iconos.aviso),
                title: const Text('Buscar sola'),
                subtitle: const Text('Pregunta a GitHub una vez al día'),
                value: e.buscarVersiones,
                onChanged: (v) => app.hacer(() => Nativo.buscarVersiones(v)),
              ),
              const Seccion('Acerca de'),
              _Renglon(Iconos.persona, 'Hecha por tinnlaroli', 'tinnlaroli.dev', () => Nativo.texto('abrir', 'https://tinnlaroli.dev')),
              _Renglon(Iconos.codigo, 'Código abierto', 'Mira cómo funciona o ayuda a mejorarla', () => Nativo.texto('abrir', _repo)),
              _Renglon(
                Iconos.informacion,
                'MiVaro ${e.version}',
                'Licencias de lo que usa',
                () => showLicensePage(context: context, applicationName: 'MiVaro', applicationVersion: e.version),
              ),
            ]),
          );
        },
      );
}

String _hora(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${diaBonito(iso(d)).toLowerCase()} a las ${d.hour}:${'${d.minute}'.padLeft(2, '0')}';
}

class _Tema extends StatelessWidget {
  const _Tema();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 0, margen, 8),
        child: SegmentedButton<ThemeMode>(
          expandedInsets: EdgeInsets.zero,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, icon: Icon(Iconos.telefono), label: Text('Auto')),
            ButtonSegment(value: ThemeMode.light, icon: Icon(Iconos.claro), label: Text('Claro')),
            ButtonSegment(value: ThemeMode.dark, icon: Icon(Iconos.oscuro), label: Text('Oscuro')),
          ],
          selected: {temaElegido.value},
          onSelectionChanged: (s) {
            temaElegido.value = s.first;
            Nativo.texto('ponerTema', temas.entries.firstWhere((x) => x.value == s.first).key);
          },
        ),
      );
}

/// Los tres pasos para leer los avisos del banco.
class PantallaDeteccion extends StatefulWidget {
  final PrincipalState app;
  const PantallaDeteccion(this.app, {super.key});

  @override
  State<PantallaDeteccion> createState() => _PantallaDeteccionState();
}

class _PantallaDeteccionState extends State<PantallaDeteccion> {
  late final nombre = TextEditingController(text: widget.app.estado.value!.nombre);

  @override
  void dispose() {
    nombre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: widget.app.estado,
        builder: (context, estado, _) {
          final e = estado!, t = Theme.of(context), app = widget.app;
          return Scaffold(
            appBar: AppBar(title: const Text('Detección automática')),
            body: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 0, margen, 8),
                child: Text(
                  'Cuando tu banco avisa de un movimiento, MiVaro lo lee y te pregunta si lo registra. Nada sale del teléfono.',
                  style: t.textTheme.bodyLarge,
                ),
              ),
              _Renglon(
                Iconos.banco, 'Elige tus bancos', e.numApps == 0 ? 'Solo se leen las apps que marques' : 'Elegidas: ${e.numApps}',
                () async {
                  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ElegirApps()));
                  await app.cargar();
                },
                listo: e.numApps > 0,
              ),
              _Renglon(
                Iconos.aviso, 'Permite que te avise', 'Para preguntarte por cada movimiento',
                () => app.hacer(() => Nativo.hacer('pedirAvisar')),
                listo: e.permisoAvisar,
              ),
              _Renglon(
                Iconos.leer, 'Permite leer los avisos', 'Android abre su pantalla: activa MiVaro ahí',
                () => app.hacer(() => Nativo.hacer('pedirLeer')),
                listo: e.permisoLeer,
              ),
              if (!e.permisoLeer)
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 8, margen, 0),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Iconos.informacion, size: 20),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Si dice "Configuración restringida", abre Información de la app, toca los tres puntos '
                              'y elige "Permitir configuración restringida".'),
                        ),
                      ]),
                    ),
                  ),
                ),
              if (e.cortada) Reconectar(app),
              if (e.permisoLeer)
                _Renglon(
                  Iconos.ajustes, 'Evita que Android la duerma', 'Abre Batería y elige "Sin restricciones"',
                  () => app.hacer(() => Nativo.hacer('pedirBateria')),
                  listo: e.sinLimite,
                ),
              if (e.detecta)
                Padding(
                  padding: const EdgeInsets.fromLTRB(margen, 10, margen, 0),
                  child: Text(_ultimo(e), style: t.textTheme.bodyMedium),
                ),
              const Seccion('Afínala'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: margen),
                child: TextField(
                  controller: nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Iconos.persona),
                    labelText: 'Tu nombre como sale en el banco',
                    helperText: 'Opcional. Sirve para reconocer pases entre tus propias cuentas.',
                    helperMaxLines: 3,
                  ),
                  onChanged: (s) => Nativo.texto('nombre', s),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: margen),
                child: OutlinedButton(
                  onPressed: () => app.hacer(
                    () => Nativo.hacer('probar'),
                    const Hecho('Baja la barra de notificaciones. Es de prueba: tócale Ignorar.', null, Tono.nota),
                  ),
                  child: const Text('Enviar aviso de prueba'),
                ),
              ),
            ]),
          );
        },
      );
}

/// Qué fue lo último que avisó un banco, para saber si la lectura funciona.
String _ultimo(Estado e) {
  if (e.ultimoAviso == 0) return 'Todavía no llega ningún aviso de tus bancos.';
  final d = DateTime.fromMillisecondsSinceEpoch(e.ultimoAviso);
  final hora = '${d.hour}:${d.minute.toString().padLeft(2, '0')}';
  return 'Último aviso: ${e.ultimoAvisoApp}, ${diaBonito(iso(d)).toLowerCase()} a las $hora.'
      '${switch (e.ultimoAvisoProblema) { '' => '', 'sin monto' => ' No traía un monto, así que no se pudo detectar nada.', final p => ' No se pudo leer ($p).' }}';
}

/// Aviso de que Android dejó de pasar las notificaciones.
class Reconectar extends StatelessWidget {
  final PrincipalState app;
  const Reconectar(this.app, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 12, margen, 0),
        child: Card(
          child: ListTile(
            leading: const IconoCirculo(Iconos.falta),
            title: const Text('Dejé de recibir los avisos de tu banco'),
            subtitle: const Text('Toca para reconectar. Revisa si falta alguna compra.'),
            onTap: () => app.hacer(
              () => Nativo.hacer('reconectar'),
              const Hecho('Reconectando. Tarda unos segundos.', null, Tono.nota),
            ),
          ),
        ),
      );
}

/// Conexión opcional con una hoja de Google.
class PantallaHoja extends StatefulWidget {
  final PrincipalState app;
  const PantallaHoja(this.app, {super.key});

  @override
  State<PantallaHoja> createState() => _PantallaHojaState();
}

class _PantallaHojaState extends State<PantallaHoja> {
  final codigo = TextEditingController();

  @override
  void dispose() {
    codigo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: widget.app.estado,
        builder: (context, estado, _) {
          final e = estado!, t = Theme.of(context), app = widget.app;
          return Scaffold(
            appBar: AppBar(title: const Text('Hoja de Google')),
            body: ListView(padding: const EdgeInsets.fromLTRB(margen, 4, margen, 32), children: [
              if (e.conectado) ...[
                Row(children: [
                  IconoCirculo(e.error.isEmpty ? Iconos.nubeLista : Iconos.nubeFalla, color: e.error.isEmpty ? null : t.colorScheme.error),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e.error.isEmpty ? 'Conectada' : e.error, style: t.textTheme.titleMedium),
                      Text(e.ultimaSync == 0 ? 'Todavía no se sincroniza' : 'Última vez: ${_hora(e.ultimaSync)}', style: t.textTheme.bodySmall),
                      if (e.porSubir > 0) Text('Por subir: ${e.porSubir}', style: t.textTheme.bodySmall),
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => app.hacer(() => Nativo.hacer('sincronizar'), const Hecho('Sincronizando', null, Tono.nota)),
                  child: const Text('Sincronizar ahora'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => app.hacer(() => Nativo.hacer('desconectar'), const Hecho('Desconectada. Tus datos siguen en el teléfono.', null, Tono.nota)),
                  child: const Text('Desconectar'),
                ),
              ] else ...[
                Text('Lo que anotes aquí se copia a tu hoja, y lo que edites allá llega a la app.', style: t.textTheme.bodyLarge),
                const SizedBox(height: 14),
                for (final (i, s) in const [
                  'En una computadora, abre tu hoja o la plantilla de MiVaro en Google Sheets.',
                  'Entra a Extensiones > Apps Script y pega el script de MiVaro.',
                  'Impleméntalo como aplicación web y ejecuta mostrarCodigo.',
                  'Pega aquí el código que te muestra.',
                ].indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 28, child: Text('${i + 1}.', style: t.textTheme.titleMedium)),
                      Expanded(child: Text(s, style: t.textTheme.bodyLarge)),
                    ]),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Nativo.texto('abrir', '$_repo#conectar-una-hoja-de-google'),
                    child: const Text('Ver los pasos completos'),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: codigo,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Código de conexión',
                    helperText: 'No lo compartas: da acceso a tu hoja.',
                    helperMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: codigo.text.trim().isEmpty
                      ? null
                      : () => app.hacer(() async {
                            await Nativo.texto('conectar', codigo.text);
                            codigo.clear();
                            return null;
                          }, const Hecho('Conectada. Bajando tus movimientos')),
                  child: const Text('Conectar'),
                ),
              ],
            ]),
          );
        },
      );
}

class ElegirApps extends StatefulWidget {
  const ElegirApps({super.key});

  @override
  State<ElegirApps> createState() => _ElegirAppsState();
}

class _ElegirAppsState extends State<ElegirApps> {
  List<Map<String, dynamic>>? apps;
  String busca = '';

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
  Widget build(BuildContext context) {
    final n = apps?.where((a) => a['elegida'] == true).length ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Elige tus bancos')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(margen, 8, margen, 10),
          child: FilledButton(
            onPressed: apps == null ? null : guardar,
            child: Text(n == 0 ? 'Guardar sin ninguna' : n == 1 ? 'Guardar 1 app' : 'Guardar $n apps'),
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: dura(context, media),
        child: apps == null
          ? const Esqueleto(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(padding: EdgeInsets.fromLTRB(margen, 4, margen, 8), child: Hueco(alto: 56, radio: 12)),
                Expanded(child: SingleChildScrollView(physics: NeverScrollableScrollPhysics(), child: HuecoFilas(9, conMonto: false))),
              ]),
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(margen, 4, margen, 8),
                child: TextField(
                  onChanged: (s) => setState(() => busca = s.trim().toLowerCase()),
                  decoration: const InputDecoration(hintText: 'Buscar app', prefixIcon: Icon(Iconos.buscar)),
                ),
              ),
              Expanded(
                child: ListView(children: [
                  for (final a in apps!)
                    if ((a['nombre'] as String).toLowerCase().contains(busca))
                      CheckboxListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: margen),
                        title: Text(a['nombre'] as String),
                        value: a['elegida'] as bool,
                        onChanged: (v) => setState(() => a['elegida'] = v),
                      ),
                ]),
              ),
            ]),
      ),
    );
  }
}
