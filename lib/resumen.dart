import 'datos.dart';

/// Cuentas para las pantallas y las gráficas. Todo en centavos.

DateTime primero(DateTime d) => DateTime(d.year, d.month);
DateTime mesDe(String fecha) => DateTime(int.parse(fecha.substring(0, 4)), int.parse(fecha.substring(5, 7)));
int _suma(Iterable<Mov> l) => l.fold(0, (a, m) => a + m.centavos);
int _signo(Mov m) => m.ingreso ? m.centavos : -m.centavos;

class ResumenMes {
  final DateTime mes;
  final List<Mov> movimientos;

  /// Lo que había al empezar el mes.
  final int empezo;

  /// Lo que se puso en inversiones este mes; negativo si se recuperó más de lo que se puso.
  final int invertido;

  ResumenMes(List<Mov> todos, DateTime mes, {List<(String, int)> flujos = const []})
      : mes = primero(mes),
        movimientos = [for (final m in todos) if (m.fecha.startsWith(iso(mes).substring(0, 7))) m],
        empezo = todos.where((m) => m.fecha.compareTo(iso(primero(mes))) < 0).fold(0, (a, m) => a + _signo(m)) +
            flujos.where((f) => f.$1.compareTo(iso(primero(mes))) < 0).fold(0, (a, f) => a + f.$2),
        invertido = -flujos.where((f) => f.$1.startsWith(iso(mes).substring(0, 7))).fold(0, (a, f) => a + f.$2);

  late final entro = _suma(movimientos.where((m) => m.ingreso));
  late final gastado = _suma(movimientos.where((m) => !m.ingreso));
  int get quedo => empezo + entro - gastado - invertido;

  /// Gasto por categoría o por grupo, del más grande al más chico.
  List<MapEntry<String, int>> gastos({bool porGrupo = false}) {
    final r = <String, int>{};
    for (final m in movimientos) {
      if (!m.ingreso) r.update(porGrupo ? m.grupo : m.categoria, (v) => v + m.centavos, ifAbsent: () => m.centavos);
    }
    return r.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  }

  /// Gasto de cada día del mes.
  late final List<int> porDia = () {
    final r = List.filled(DateTime(mes.year, mes.month + 1, 0).day, 0);
    for (final m in movimientos) {
      if (!m.ingreso) r[int.parse(m.fecha.substring(8, 10)) - 1] += m.centavos;
    }
    return r;
  }();

  int gastadoHasta(int dia) => porDia.take(dia).fold(0, (a, b) => a + b);
}

/// Saldo al cierre de cada día, desde [desde] hasta [hasta], ambos incluidos.
List<(DateTime, int)> saldos(List<Mov> todos, DateTime desde, DateTime hasta, {List<(String, int)> flujos = const []}) {
  final cambios = <String, int>{};
  var saldo = 0;
  final inicio = iso(desde);
  for (final (fecha, n) in [for (final m in todos) (m.fecha, _signo(m)), ...flujos]) {
    if (fecha.compareTo(inicio) < 0) {
      saldo += n;
    } else {
      cambios.update(fecha, (v) => v + n, ifAbsent: () => n);
    }
  }
  return [
    for (var d = desde; !d.isAfter(hasta); d = DateTime(d.year, d.month, d.day + 1)) (d, saldo += cambios[iso(d)] ?? 0),
  ];
}

/// Los [n] meses que terminan en [fin].
List<DateTime> mesesHasta(DateTime fin, int n) => [for (var i = n - 1; i >= 0; i--) DateTime(fin.year, fin.month - i)];

String _plano(String s) {
  const de = 'áéíóúüñ', a = 'aeiouun';
  var r = s.toLowerCase();
  for (var i = 0; i < de.length; i++) {
    r = r.replaceAll(de[i], a[i]);
  }
  return r;
}

/// Busca sin importar mayúsculas ni acentos. Un número también busca por monto.
bool coincide(Mov m, String buscado) {
  final b = _plano(buscado.trim());
  if (b.isEmpty) return true;
  final n = b.replaceAll(RegExp(r'[,\s$]'), '');
  return _plano('${m.concepto} ${m.categoria} ${m.grupo} ${m.notas}').contains(b) ||
      (RegExp(r'^[\d.]+$').hasMatch(n) && pesos(m.centavos).replaceAll(RegExp(r'[,$]'), '').startsWith(n));
}
