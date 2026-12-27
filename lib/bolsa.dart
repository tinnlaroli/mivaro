import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'avisos.dart';
import 'datos.dart';
import 'iconos.dart';
import 'main.dart';
import 'piezas.dart';

/// Conecta los precios de acciones, fondos e índices con la clave gratuita de cada persona.
class PantallaBolsa extends StatefulWidget {
  final PrincipalState app;
  const PantallaBolsa(this.app, {super.key});

  @override
  State<PantallaBolsa> createState() => _PantallaBolsaState();
}

class _PantallaBolsaState extends State<PantallaBolsa> {
  final clave = TextEditingController();
  bool conectando = false, visible = false;
  String? falla;
  int? creditos;

  @override
  void initState() {
    super.initState();
    if (widget.app.estado.value!.conBolsa) contar();
  }

  /// Si no se puede saber, no se dice nada: los precios no dependen de esto.
  Future<void> contar() async {
    try {
      final n = await Nativo.creditosBolsa();
      if (mounted) setState(() => creditos = n);
    } on PlatformException catch (_) {}
  }

  @override
  void dispose() {
    clave.dispose();
    super.dispose();
  }

  Future<void> conectar() async {
    FocusScope.of(context).unfocus();
    setState(() {
      conectando = true;
      falla = null;
    });
    try {
      await Nativo.texto('ponerClaveBolsa', clave.text);
      clave.clear();
      await widget.app.cargar();
      contar();
      widget.app.decir(const Hecho('Listo. Ya puedes buscar acciones'));
      widget.app.precios(forzar: true, callado: true);
    } on PlatformException catch (x) {
      if (mounted) setState(() => falla = x.message ?? 'No se pudo conectar');
    } finally {
      if (mounted) setState(() => conectando = false);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: widget.app.estado,
        builder: (context, estado, _) {
          final t = Theme.of(context), app = widget.app;
          return Scaffold(
            appBar: AppBar(title: const Text('Precios de acciones')),
            body: ListView(padding: const EdgeInsets.fromLTRB(margen, 4, margen, 32), children: [
              if (estado!.conBolsa) ...[
                Row(children: [
                  const IconoCirculo(Iconos.listo),
                  const SizedBox(width: 14),
                  Expanded(child: Text('Conectado con DataBursatil', style: t.textTheme.titleMedium)),
                ]),
                const SizedBox(height: 14),
                Text('Busca acciones, fondos e índices en Cartera > Inversiones, tocando la lupa.', style: t.textTheme.bodyLarge),
                const SizedBox(height: 14),
                if (creditos != null)
                  Text('Te quedan ${pesos(creditos! * 100).substring(1)} créditos este mes.', style: t.textTheme.titleMedium),
                Text(
                  'DataBursatil da 200,000 gratis cada mes. Para gastar pocos, MiVaro solo pide lo que falta y no pregunta con la bolsa cerrada.',
                  style: t.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () => app.hacer(
                    () => Nativo.hacer('quitarClaveBolsa'),
                    const Hecho('Se quitó la clave. Conservas lo que sigues y su último precio.', null, Tono.nota),
                  ),
                  child: const Text('Quitar la clave de este teléfono'),
                ),
              ] else ...[
                Text(
                  'Mira precios e historial de acciones mexicanas y de otros países, y de índices como el IPC. '
                  'Vienen de DataBursatil, un servicio gratuito que pide una cuenta por persona.',
                  style: t.textTheme.bodyLarge,
                ),
                const SizedBox(height: 14),
                for (final (i, s) in const [
                  'Entra a databursatil.com y crea tu cuenta.',
                  'Inicia sesión y abre tu Dashboard.',
                  'Copia tu token, de 30 letras y números, y pégalo aquí.',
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
                  child: TextButton(onPressed: () => Nativo.texto('abrir', 'https://databursatil.com/'), child: const Text('Abrir databursatil.com')),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const Key('clave bolsa'),
                  controller: clave,
                  obscureText: !visible,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  enabled: !conectando,
                  onChanged: (_) => setState(() => falla = null),
                  decoration: InputDecoration(
                    labelText: 'Tu token de DataBursatil',
                    helperText: 'Se guarda solo en este teléfono y nada más se envía a DataBursatil. No lo compartas.',
                    helperMaxLines: 4,
                    errorText: falla,
                    errorMaxLines: 4,
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => visible = !visible),
                      icon: Icon(visible ? Iconos.ocultar : Iconos.ver),
                      tooltip: visible ? 'Ocultar token' : 'Mostrar token',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: clave.text.trim().isEmpty || conectando ? null : conectar,
                  child: Text(conectando ? 'Bajando la lista de acciones' : 'Conectar'),
                ),
                if (conectando) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
              ],
              const SizedBox(height: 18),
              Text(
                'DataBursatil sabe qué acciones consultas, nunca cuánto tienes. Los precios pueden llegar con retraso o tener errores: '
                'son para informarte, no para decidir una compra.',
                style: t.textTheme.bodySmall,
              ),
            ]),
          );
        },
      );
}
