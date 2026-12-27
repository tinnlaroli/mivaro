/**
 * Puente entre la app MiVaro y tu hoja de Google.
 * Se pega en la hoja: Extensiones > Apps Script. Ver docs/guias/hoja-de-calculo.md.
 */
const PRIMERA = 7; // primera fila de movimientos en cada mes
const ULTIMA = 299; // hasta donde suman el Resumen y Grupos
const COL_ID = 9;  // columna I, oculta: identifica cada fila para no duplicarla
const COL_CUENTA = 10; // columna J: tarjeta o efectivo de donde salió; la usa la app desde la versión 0.2
const COLS = COL_CUENTA;
const HOJA_APP = 'App'; // cuentas, pases, límites, categorías y grupos
const MESES = ['Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio', 'Julio', 'Agosto',
  'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'];

/** Ejecuta esto después de implementar: muestra el código que se pega en la app. */
function mostrarCodigo() {
  const p = PropertiesService.getScriptProperties();
  if (!p.getProperty('clave')) p.setProperty('clave', (Utilities.getUuid() + Utilities.getUuid()).replace(/-/g, ''));
  SpreadsheetApp.getActiveSpreadsheet().getName(); // hace que Google pida aquí el permiso de la hoja
  const url = ScriptApp.getService().getUrl();
  Logger.log(url && url.endsWith('/exec')
    ? 'Código para la app:\n' + url + '#' + p.getProperty('clave')
    : 'Primero implementa como aplicación web. Si ya lo hiciste, pega en la app la URL que termina en /exec seguida de:\n#'
      + p.getProperty('clave'));
}

/** Si alguien más vio el código, ejecuta esto y vuelve a conectar la app. */
function cambiarClave() {
  PropertiesService.getScriptProperties().deleteProperty('clave');
  mostrarCodigo();
}

function doPost(e) {
  const lock = LockService.getScriptLock();
  try {
    const p = JSON.parse(e.postData.contents);
    const clave = PropertiesService.getScriptProperties().getProperty('clave');
    if (!clave || p.clave !== clave) {
      return responder({ ok: false, error: 'La clave no coincide. Vuelve a conectar la app.' });
    }
    lock.waitLock(30000);
    const ss = SpreadsheetApp.getActiveSpreadsheet();
    ponerIds(ss);
    if (p.extras) renombrar(ss, p.extras);
    const hechos = [], errores = {};
    (p.cambios || []).forEach(c => {
      try {
        if (c.borrar) borrar(ss, c.id); else guardar(ss, c);
        hechos.push(c.id);
      } catch (err) {
        errores[c.id] = String(err.message || err);
      }
    });
    // La versión 0.1 no manda extras y no necesita esa pestaña.
    const extras = p.extras && guardarExtras(ss, p.extras, hechos, errores);
    SpreadsheetApp.flush();
    return responder({ ok: true, hechos, errores, movimientos: leerTodo(ss), extras });
  } catch (err) {
    return responder({ ok: false, error: String(err.message || err) });
  } finally {
    lock.releaseLock();
  }
}

function responder(o) {
  return ContentService.createTextOutput(JSON.stringify(o)).setMimeType(ContentService.MimeType.JSON);
}

/** Las pestañas de este año pueden no llevarlo ("Diciembre"); las demás sí ("Enero 2027"). */
const ANIO_CORTO = 2026;
function nombreMes(anio, mes) {
  return anio === ANIO_CORTO ? MESES[mes - 1] : MESES[mes - 1] + ' ' + anio;
}

function hojasMes(ss) {
  return ss.getSheets().filter(h => MESES.indexOf(h.getName().split(' ')[0]) >= 0);
}

/** Pestaña del mes. Si falta, la crea a partir del mes anterior. */
function hojaDe(ss, fecha) {
  const [a, m] = fecha.split('-').map(Number);
  const nombre = nombreMes(a, m);
  const ya = ss.getSheetByName(nombre);
  if (ya) return ya;
  const antes = ss.getSheetByName(m === 1 ? nombreMes(a - 1, 12) : nombreMes(a, m - 1));
  if (!antes) throw new Error('La hoja no tiene la pestaña "' + nombre + '"');
  const h = antes.copyTo(ss).setName(nombre);
  h.showSheet();
  h.getRange('A1').setValue(ss.getName() + ': ' + nombre);
  h.getRange('B4').setFormula("='" + antes.getName() + "'!F4");
  vaciar(h, PRIMERA, h.getMaxRows() - PRIMERA + 1);
  ss.setActiveSheet(h);
  ss.moveActiveSheet(antes.getIndex() + 1);
  return h;
}

/** Filas con concepto o monto, con su número de fila. */
function filas(h) {
  const n = h.getLastRow() - PRIMERA + 1;
  if (n < 1) return [];
  if (h.getMaxColumns() < COLS) h.insertColumnsAfter(h.getMaxColumns(), COLS - h.getMaxColumns());
  return h.getRange(PRIMERA, 1, n, COLS).getValues()
    .map((v, i) => ({ fila: PRIMERA + i, v }))
    .filter(x => x.v[1] !== '' || x.v[3] !== '' || x.v[4] !== '');
}

function ponerIds(ss) {
  const vistos = {};
  hojasMes(ss).forEach(h => {
    const f = filas(h);
    let nuevos = false;
    f.forEach(x => {
      let id = String(x.v[COL_ID - 1]);
      // Una fila copiada a mano trae el mismo id: la copia recibe uno nuevo.
      if (!id || vistos[id]) {
        id = x.v[COL_ID - 1] = Utilities.getUuid();
        nuevos = true;
      }
      vistos[id] = true;
    });
    if (!nuevos) return;
    const ultima = f[f.length - 1].fila;
    const col = Array.from({ length: ultima - PRIMERA + 1 }, () => ['']);
    f.forEach(x => { col[x.fila - PRIMERA][0] = x.v[COL_ID - 1]; });
    h.getRange(PRIMERA, COL_ID, col.length, 1).setValues(col);
    h.getRange(PRIMERA - 1, COL_ID).setValue('ID app');
    h.hideColumns(COL_ID);
  });
}

function buscar(ss, id) {
  for (const h of hojasMes(ss)) {
    const x = filas(h).find(f => String(f.v[COL_ID - 1]) === id);
    if (x) return { h, fila: x.fila };
  }
  return null;
}

function borrar(ss, id) {
  const x = buscar(ss, id);
  if (x) quitarFila(x.h, x.fila);
}

/** Sube las filas de abajo en vez de eliminar la fila, para no mover las fórmulas del Resumen. */
function quitarFila(h, fila) {
  const f = filas(h), ultima = f[f.length - 1].fila;
  if (fila < ultima) {
    const abajo = h.getRange(fila + 1, 1, ultima - fila, COLS).getValues();
    h.getRange(fila, 1, abajo.length, 5).setValues(abajo.map(v => [v[0], texto(v[1]), texto(v[2]), v[3], v[4]]));
    h.getRange(fila, 7, abajo.length, 4).setValues(abajo.map(v => [texto(v[6]), texto(v[7]), texto(v[8]), texto(v[9])]));
  }
  vaciar(h, ultima, 1);
}

/** Borra los datos y conserva la fórmula del total (columna F). */
function vaciar(h, fila, cuantas) {
  h.getRange(fila, 1, cuantas, 5).clearContent();
  h.getRange(fila, 7, cuantas, 4).clearContent();
}

function guardar(ss, c) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(c.fecha) || !(c.centavos > 0)) throw new Error('Movimiento incompleto');
  const h = hojaDe(ss, c.fecha);
  const previo = buscar(ss, c.id);
  // La versión 0.1 no conoce las cuentas: si no la manda, se conserva la que había.
  const cuenta = c.cuenta !== undefined ? c.cuenta
    : previo ? previo.h.getRange(previo.fila, COL_CUENTA, 1, 1).getValues()[0][0] : '';
  const mismaHoja = previo && previo.h.getSheetId() === h.getSheetId();
  let fila;
  if (mismaHoja) {
    fila = previo.fila;
  } else {
    const f = filas(h);
    fila = f.length ? f[f.length - 1].fila + 1 : PRIMERA;
    // Las sumas del Resumen llegan a la fila 299; más abajo no contarían.
    if (fila > ULTIMA) throw new Error('La pestaña "' + h.getName() + '" ya está llena');
  }
  const monto = c.centavos / 100;
  const categoria = comoEnHoja(ss, h, fila, 3, c.categoria), grupo = comoEnHoja(ss, h, fila, 8, c.grupo);
  const fecha = Utilities.parseDate(c.fecha, ss.getSpreadsheetTimeZone(), 'yyyy-MM-dd');
  h.getRange(fila, 1, 1, 5).setValues([[fecha, texto(c.concepto), texto(categoria), c.ingreso ? monto : '', c.ingreso ? '' : monto]]);
  h.getRange(fila, 6).setFormula(
    '=IF(AND(D' + fila + '="",E' + fila + '=""),"",$B$4+SUM(D$7:D' + fila + ')-SUM(E$7:E' + fila + '))');
  h.getRange(fila, 7, 1, 4).setValues([[texto(c.notas), texto(grupo), texto(c.id), texto(cuenta)]]);
  if (cuenta) h.getRange(PRIMERA - 1, COL_CUENTA).setValue('Cuenta');
  h.getRange(PRIMERA - 1, COL_ID).setValue('ID app');
  h.hideColumns(COL_ID);
  if (previo && !mismaHoja) quitarFila(previo.h, previo.fila);
  ordenar(h);
}

/**
 * La app manda los nombres sin emojis. Si la hoja ya usa ese nombre con emoji, en su lista desplegable
 * o en otra fila, se escribe igual para que las sumas por categoría sigan cuadrando.
 */
function comoEnHoja(ss, h, fila, col, nombre) {
  const limpio = sinEmoji(nombre);
  if (!limpio) return '';
  const regla = h.getRange(fila, col).getDataValidation();
  const lista = regla ? regla.getCriteriaValues()[0] : null;
  const permitidos = Array.isArray(lista) ? lista : lista && lista.getValues ? lista.getValues().flat() : [];
  const usados = hojasMes(ss).flatMap(x => filas(x).map(f => f.v[col - 1]));
  return [...permitidos, ...usados].map(String).find(v => sinEmoji(v) === limpio) || nombre;
}

function sinEmoji(s) {
  return String(s || '').replace(/[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{E0020}-\u{E007F}\u{FE0F}\u{200D}\u{20E3}]/gu, '')
    .replace(/\s+/g, ' ').trim();
}

/** Ordena por fecha solo si hace falta, para que el total que queda tenga sentido. */
function ordenar(h) {
  const f = filas(h);
  const fechas = f.map(x => x.v[0]);
  if (!fechas.every(d => d instanceof Date)) return;
  if (fechas.every((d, i) => i === 0 || d >= fechas[i - 1])) return;
  h.getRange(PRIMERA, 1, f[f.length - 1].fila - PRIMERA + 1, COLS).sort({ column: 1, ascending: true });
}

/** Evita que un texto como "=1+1" o "10/12" se vuelva fórmula, número o fecha. */
function texto(s) {
  s = String(s || '');
  return /^[=+\-@\d']/.test(s) ? "'" + s : s;
}

function leerTodo(ss) {
  const zona = ss.getSpreadsheetTimeZone(), todo = [];
  hojasMes(ss).forEach(h => {
    const [mes, anio] = h.getName().split(' ');
    const respaldo = (anio || ANIO_CORTO) + '-' + ('0' + (MESES.indexOf(mes) + 1)).slice(-2) + '-01';
    filas(h).forEach(x => {
      const v = x.v, ingreso = Number(v[3]) > 0;
      const centavos = Math.round(Number(ingreso ? v[3] : v[4]) * 100);
      if (!(centavos > 0)) return;
      todo.push({
        id: String(v[COL_ID - 1]),
        fecha: v[0] instanceof Date ? Utilities.formatDate(v[0], zona, 'yyyy-MM-dd') : respaldo,
        concepto: String(v[1]), categoria: String(v[2]), ingreso, centavos, notas: String(v[6]), grupo: String(v[7]),
        cuenta: String(v[COL_CUENTA - 1])
      });
    });
  });
  return todo;
}

/**
 * Si en la app se le cambió el nombre a una categoría o a un grupo, lo cambia también en las listas de la hoja y en los
 * movimientos, con su emoji si lo tiene. Así las sumas del Resumen siguen cuadrando.
 */
function renombrar(ss, extras) {
  const h = ss.getSheetByName(HOJA_APP);
  const n = h ? h.getLastRow() - 1 : 0;
  if (n < 1) return;
  const guardados = new Map(h.getRange(2, 1, n, 3).getValues().map(v => [String(v[0]), v[2]]));
  [['categoria', 3], ['grupo', 8]].forEach(([tipo, col]) => {
    const nuevos = new Map(), formas = new Map();
    extras.forEach(x => {
      if (x.tipo !== tipo || !x.datos || !x.datos.nombre || !guardados.has(x.id)) return;
      let antes;
      try { antes = JSON.parse(guardados.get(x.id)).nombre; } catch (err) { return; }
      if (antes && antes !== x.datos.nombre) nuevos.set(antes, x.datos.nombre);
    });
    if (!nuevos.size) return;
    const cambiado = v => {
      const antes = sinEmoji(v), ahora = nuevos.get(antes);
      return String(v).includes(antes) ? String(v).replace(antes, () => ahora) : ahora;
    };
    listasDe(ss, tipo, col).forEach(r => {
      const formulas = r.getFormulas();
      r.getValues().forEach((f, i) => f.forEach((v, j) => {
        if (formulas[i][j] || !nuevos.has(sinEmoji(v))) return;
        const ahora = cambiado(v);
        formas.set(nuevos.get(sinEmoji(v)), ahora);
        r.getCell(i + 1, j + 1).setValue(texto(ahora));
      }));
    });
    hojasMes(ss).forEach(m => filas(m).forEach(x => {
      const v = x.v[col - 1], limpio = sinEmoji(v);
      // Los que la app ya mandó con el nombre nuevo toman la misma forma que la lista.
      const ahora = nuevos.has(limpio) ? formas.get(nuevos.get(limpio)) || cambiado(v) : formas.get(limpio);
      if (ahora && ahora !== v) m.getRange(x.fila, col).setValue(texto(ahora));
    }));
  });
}

/** Dónde están escritos los nombres: el rango de la lista desplegable y las pestañas que los suman. */
function listasDe(ss, tipo, col) {
  const todos = [];
  for (const m of hojasMes(ss)) {
    const regla = m.getRange(PRIMERA, col).getDataValidation();
    const lista = regla ? regla.getCriteriaValues()[0] : null;
    if (lista && lista.getSheet) { todos.push(lista); break; }
  }
  // En la plantilla la lista de categorías sale de una columna con fórmulas: los nombres están en A y B.
  const catalogo = ss.getSheetByName('Categorías');
  if (tipo === 'categoria' && catalogo && catalogo.getLastRow() > 4) todos.push(catalogo.getRange(5, 1, catalogo.getLastRow() - 4, 2));
  const grupos = ss.getSheetByName('Grupos');
  if (tipo === 'grupo' && grupos && grupos.getLastRow() > 0 && !todos.some(r => r.getSheet().getName() === 'Grupos')) todos.push(grupos.getRange(1, 1, grupos.getLastRow(), grupos.getMaxColumns()));
  return todos;
}

/** Guarda cuentas, pases, límites, categorías y grupos, y devuelve todos. Cada fila: id, tipo y datos en JSON. */
function guardarExtras(ss, cambios, hechos, errores) {
  let h = ss.getSheetByName(HOJA_APP);
  if (!h) {
    h = ss.insertSheet(HOJA_APP, ss.getSheets().length);
    h.getRange(1, 1, 1, 3).setValues([['ID', 'Tipo', 'Datos de la app. No editar a mano.']]);
    h.hideSheet();
  }
  const n = Math.max(h.getLastRow() - 1, 0);
  const todos = new Map(n ? h.getRange(2, 1, n, 3).getValues().filter(v => v[0] !== '').map(v => [String(v[0]), v]) : []);
  if (cambios.length) {
    cambios.forEach(c => {
      if (c.borrar) todos.delete(c.id);
      else todos.set(c.id, [c.id, c.tipo, JSON.stringify(c.datos)]);
      hechos.push(c.id);
    });
    const filas = [...todos.values()];
    if (filas.length + 1 > h.getMaxRows()) h.insertRowsAfter(h.getMaxRows(), filas.length + 1 - h.getMaxRows());
    // Se escribe encima y luego se limpia lo que sobre, para no dejar la pestaña vacía si algo falla.
    if (filas.length) h.getRange(2, 1, filas.length, 3).setValues(filas.map(v => [texto(v[0]), texto(v[1]), texto(v[2])]));
    if (n > filas.length) h.getRange(2 + filas.length, 1, n - filas.length, 3).clearContent();
  }
  const extras = [];
  todos.forEach((v, id) => {
    try {
      extras.push({ id, tipo: v[1], datos: JSON.parse(v[2]) });
    } catch (err) {
      errores[id] = 'La fila "' + id + '" de la pestaña App está dañada';
    }
  });
  return extras;
}
