import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'animar.dart';
import 'carga.dart';
import 'datos.dart';
import 'iconos.dart';
import 'vista.dart';

/// Cuánto puede estar fuera de la vista sin volver a pedir la huella.
const _gracia = 60000;

/// Tapa la app hasta que Android confirme que es su dueño. Lo que estaba abierto se queda como estaba.
/// Va por fuera de MaterialApp para enterarse antes que el navegador del botón de regresar.
class Candado extends StatefulWidget {
  /// Recibe con qué envolver las pantallas.
  final Widget Function(TransitionBuilder tapa) hijo;
  const Candado({super.key, required this.hijo});

  @override
  State<Candado> createState() => _CandadoState();
}

class _CandadoState extends State<Candado> with WidgetsBindingObserver {
  /// [cerrado]: falta la huella. [tapado]: solo no se ve, mientras se sabe cuánto tiempo pasó.
  late final cerrado = ValueNotifier(candadoPuesto.value);
  final tapado = ValueNotifier(false);
  bool _pidiendo = false, _porPedir = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (cerrado.value) _alVerse();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cerrado.dispose();
    tapado.dispose();
    super.dispose();
  }

  /// Android rechaza la huella si la app todavía no está al frente.
  void _alVerse() {
    final s = WidgetsBinding.instance.lifecycleState;
    if (s == null || s == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => pedir());
    } else {
      _porPedir = true;
    }
  }

  Future<void> pedir() async {
    if (_pidiendo || !mounted) return;
    _pidiendo = true;
    try {
      if (await Nativo.desbloquear()) cerrado.value = false;
    } on PlatformException catch (_) {
      // Sigue cerrado, con el botón para volver a intentar.
    } finally {
      _pidiendo = false;
    }
  }

  @override
  Future<void> didChangeAppLifecycleState(AppLifecycleState s) async {
    if (!candadoPuesto.value || _pidiendo) return;
    if (s == AppLifecycleState.hidden || s == AppLifecycleState.paused) {
      tapado.value = true;
    } else if (s == AppLifecycleState.resumed) {
      if (_porPedir) {
        _porPedir = false;
        tapado.value = false;
        return pedir();
      }
      if (!tapado.value) return;
      final fuera = await Nativo.fuera();
      if (!mounted) return;
      if (fuera > _gracia) {
        FocusManager.instance.primaryFocus?.unfocus();
        cerrado.value = true;
      }
      tapado.value = false;
      if (cerrado.value && fuera > 3000) await pedir();
    }
  }

  /// Regresar no debe cerrar lo que hay debajo.
  @override
  Future<bool> didPopRoute() async {
    if (!cerrado.value) return false;
    await SystemNavigator.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.hijo((context, pantallas) => ListenableBuilder(
        listenable: Listenable.merge([cerrado, tapado]),
        builder: (context, _) {
          final no = cerrado.value || tapado.value;
          return Stack(fit: StackFit.expand, children: [
            ExcludeFocus(excluding: no, child: ExcludeSemantics(excluding: no, child: IgnorePointer(ignoring: no, child: pantallas))),
            // Tapa de golpe y se abre suave.
            if (no) Positioned.fill(child: _Tapa(cerrado.value ? pedir : null)) else const _Abriendo(),
          ]);
        },
      ));
}

class _Tapa extends StatelessWidget {
  final VoidCallback? alAbrir;
  const _Tapa(this.alAbrir);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              LogoTitulo(color: t.colorScheme.primary, pulso: 0),
              if (alAbrir != null) ...[
                const SizedBox(height: 28),
                Icon(Iconos.candado, size: 40, color: t.colorScheme.primary),
                const SizedBox(height: 10),
                Text('Está cerrada', style: t.textTheme.titleLarge),
                const SizedBox(height: 20),
                FilledButton.icon(onPressed: alAbrir, icon: const Icon(Iconos.huella), label: const Text('Desbloquear')),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// Lo último que se ve de la tapa al irse.
class _Abriendo extends StatelessWidget {
  const _Abriendo();

  @override
  Widget build(BuildContext context) => candadoPuesto.value
      ? IgnorePointer(
          child: TweenAnimationBuilder(
            tween: Tween(begin: 1.0, end: 0.0),
            duration: dura(context, media),
            builder: (context, v, _) => v == 0 ? const SizedBox() : ColoredBox(color: Theme.of(context).colorScheme.surface.withValues(alpha: v)),
          ),
        )
      : const SizedBox();
}
