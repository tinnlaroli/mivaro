// Prueba Codigo.gs sin Google, con hojas simuladas: node apps-script/prueba.js
const assert = require('assert');
const fs = require('fs');
const vm = require('vm');

class Hoja {
  constructor(nombre, filas = []) {
    this.nombre = nombre;
    this.listas = {};
    this.c = Array.from({ length: 300 }, () => Array(10).fill(''));
    filas.forEach((f, i) => f.forEach((v, j) => { this.c[6 + i][j] = v; }));
  }
  getName() { return this.nombre; }
  setName(n) { this.nombre = n; return this; }
  getSheetId() { return this.nombre; }
  getMaxRows() { return 300; }
  getMaxColumns() { return 10; }
  getIndex() { return 1; }
  hideColumns() {}
  showSheet() {}
  hideSheet() {}
  copyTo(ss) {
    const h = new Hoja('copia');
    h.c = this.c.map(f => f.slice());
    ss.hojas.push(h);
    return h;
  }
  getLastRow() {
    for (let i = 299; i >= 0; i--) if (this.c[i].some(v => v !== '')) return i + 1;
    return 0;
  }
  getRange(f, c, n = 1, m = 1) {
    if (typeof f === 'string') { c = f.charCodeAt(0) - 64; f = Number(f.slice(1)); }
    const h = this;
    return {
      getDataValidation: () => h.listas[c] ? { getCriteriaValues: () => [h.listas[c]] } : null,
      getSheet: () => h,
      getCell: (i, j) => h.getRange(f + i - 1, c + j - 1),
      getFormulas: () => h.c.slice(f - 1, f - 1 + n).map(x => x.slice(c - 1, c - 1 + m).map(v => String(v)[0] === '=' ? v : '')),
      getValues: () => h.c.slice(f - 1, f - 1 + n).map(x => x.slice(c - 1, c - 1 + m)),
      setValues(v) {
        assert.strictEqual(v.length, n);
        v.forEach((x, i) => {
          assert.strictEqual(x.length, m);
          assert.ok(!x.some(y => /^[=+@-]/.test(y)), 'un dato no debe entrar como fórmula');
          x.forEach((y, j) => { h.c[f - 1 + i][c - 1 + j] = typeof y === 'string' ? y.replace(/^'/, '') : y; });
        });
      },
      setValue(v) { h.c[f - 1][c - 1] = v; },
      setFormula(v) { h.c[f - 1][c - 1] = v; },
      clearContent() { for (let i = 0; i < n; i++) h.c[f - 1 + i].fill('', c - 1, c - 1 + m); },
      sort() {
        const r = h.c.slice(f - 1, f - 1 + n).map((x, i) => [x, i]).sort((a, b) => a[0][0] - b[0][0] || a[1] - b[1]);
        r.forEach(([x], i) => { h.c[f - 1 + i] = x; });
      },
    };
  }
}

const dia = s => new Date(s + 'T00:00:00');
const ss = {
  hojas: [
    new Hoja('Resumen'),
    new Hoja('Noviembre', [[dia('2026-11-02'), 'Pollo', '\u{1F357} Comida', '', 100, '', '', '']]),
    new Hoja('Diciembre', [
      [dia('2026-12-01'), 'Sueldo', '\u{1F4BC} Sueldo', 500, '', '', '', ''],
      [dia('2026-12-10'), 'Taxi', '\u{1F68C} Transporte y viajes', '', 50.5, '', '', ''],
    ]),
  ],
  getName: () => 'Mis cuentas',
  getSheets() { return this.hojas; },
  getSheetByName(n) { return this.hojas.find(h => h.nombre === n) || null; },
  getSpreadsheetTimeZone: () => 'X',
  insertSheet(n) { const h = new Hoja(n); this.hojas.push(h); return h; },
  setActiveSheet() {},
  moveActiveSheet() {},
};
let n = 0;
const ctx = vm.createContext({
  Date,
  SpreadsheetApp: { getActiveSpreadsheet: () => ss, flush() {} },
  LockService: { getScriptLock: () => ({ waitLock() {}, releaseLock() {} }) },
  PropertiesService: { getScriptProperties: () => ({ getProperty: () => 'secreta' }) },
  ContentService: { MimeType: {}, createTextOutput: t => ({ setMimeType: () => t }) },
  Utilities: {
    getUuid: () => 'uuid-' + ++n,
    parseDate: dia,
    formatDate: d => [d.getFullYear(), String(d.getMonth() + 1).padStart(2, '0'), String(d.getDate()).padStart(2, '0')].join('-'),
  },
});
vm.runInContext(fs.readFileSync(__dirname + '/Codigo.gs', 'utf8'), ctx);
const enviar = (cambios, clave = 'secreta', extras) =>
  JSON.parse(ctx.doPost({ postData: { contents: JSON.stringify({ clave, cambios, extras }) } }));
const mov = (o) => ({ borrar: false, fecha: '2026-12-05', concepto: 'Pan', categoria: '\u{1F357} Comida', ingreso: false, centavos: 4550, notas: '', grupo: '', ...o });
const conceptos = r => r.movimientos.map(m => m.concepto).join();

assert.strictEqual(enviar([], 'mala').ok, false);

let r = enviar([]);
assert.strictEqual(r.movimientos.length, 3);
assert.strictEqual(new Set(r.movimientos.map(m => m.id)).size, 3);
assert.deepStrictEqual(enviar([]).movimientos, r.movimientos, 'los ids no cambian');
const taxi = r.movimientos[2];
assert.strictEqual(taxi.centavos, 5050);

r = enviar([mov({ id: 'a', concepto: '10/12' })]);
assert.deepStrictEqual(r.hechos, ['a']);
assert.strictEqual(conceptos(r), 'Pollo,Sueldo,10/12,Taxi', 'queda en orden de fecha');
assert.strictEqual(conceptos(enviar([mov({ id: 'a', concepto: 'Pan' })])), 'Pollo,Sueldo,Pan,Taxi', 'reenviar no duplica');

r = enviar([mov({ id: 'a', fecha: '2026-11-20' })]);
assert.strictEqual(conceptos(r), 'Pollo,Pan,Sueldo,Taxi', 'cambia de mes');

r = enviar([{ id: r.movimientos[2].id, borrar: true }]);
assert.strictEqual(conceptos(r), 'Pollo,Pan,Taxi');
assert.strictEqual(r.movimientos[2].id, taxi.id, 'borrar conserva el id de las demás');
assert.deepStrictEqual(enviar([{ id: 'no-existe', borrar: true }]).hechos, ['no-existe']);

r = enviar([mov({ id: 'b', fecha: '2027-01-03' })]);
assert.strictEqual(conceptos(r), 'Pollo,Pan,Taxi,Pan', 'crea el mes que falta');
assert.strictEqual(ss.getSheetByName('Enero 2027').c[3][1], "='Diciembre'!F4");

r = enviar([mov({ id: 'c', fecha: '2020-01-01' }), mov({ id: 'd' })]);
assert.ok(r.errores.c.includes('Enero 2020'));
assert.deepStrictEqual(r.hechos, ['d'], 'un error no detiene a los demás');

// Versión 0.2: cuenta por movimiento y pestaña App.
r = enviar([mov({ id: 'e', cuenta: 'Efectivo', fecha: '2026-12-02' })]);
const cuentaDe = (resp, id) => resp.movimientos.find(m => m.id === id).cuenta;
assert.strictEqual(cuentaDe(r, 'e'), 'Efectivo');
assert.strictEqual(r.extras, undefined, 'Android no recibe extras');
r = enviar([mov({ id: 'e', concepto: 'Desde Android', fecha: '2026-12-20' })]);
assert.strictEqual(cuentaDe(r, 'e'), 'Efectivo', 'Android no borra la cuenta');
r = enviar([{ id: 'd', borrar: true }]);
assert.strictEqual(cuentaDe(r, 'e'), 'Efectivo', 'al subir filas la cuenta va con su movimiento');

// La app no usa emojis, pero respeta los de la hoja.
const categoriaDe = (resp, id) => resp.movimientos.find(m => m.id === id).categoria;
r = enviar([mov({ id: 'f', categoria: 'Comida' }), mov({ id: 'g', categoria: 'Mascotas' })]);
assert.strictEqual(categoriaDe(r, 'f'), '\u{1F357} Comida', 'como en las demás filas');
assert.strictEqual(categoriaDe(r, 'g'), 'Mascotas');
ss.getSheetByName('Diciembre').listas[3] = ['\u{1F48A} Salud'];
assert.strictEqual(categoriaDe(enviar([mov({ id: 'g', categoria: 'Salud' })]), 'g'), '\u{1F48A} Salud', 'como en la lista desplegable');

const extra = (id, datos = { x: 1 }) => ({ id, tipo: 'cuenta', datos });
r = enviar([], undefined, [extra('Banco'), extra('Efectivo')]);
assert.deepStrictEqual(r.extras.map(x => x.id), ['Banco', 'Efectivo']);
assert.deepStrictEqual(r.hechos, ['Banco', 'Efectivo']);
r = enviar([], undefined, [{ id: 'Banco', borrar: true }, extra('Efectivo', { x: 2 })]);
assert.deepStrictEqual(r.extras, [extra('Efectivo', { x: 2 })]);
assert.strictEqual(enviar([], undefined, []).extras.length, 1);
assert.ok(!r.movimientos.some(m => m.concepto === 'cuenta'), 'la pestaña App no se lee como mes');

// Renombrar en la app cambia también las listas de la hoja, con su emoji.
const resumen = ss.getSheetByName('Resumen'), grupos = new Hoja('Grupos', [['\u{1F333} Terreno'], ['=A7']]);
ss.hojas.push(grupos);
[['\u{1F357} Comida'], ['Viajes'], ['=A7']].forEach(([v], i) => { resumen.c[33 + i][0] = v; });
ss.getSheetByName('Noviembre').listas[3] = resumen.getRange(34, 1, 3, 1);
const rubro = (id, tipo, nombre) => ({ id, tipo, datos: { nombre } });
enviar([mov({ id: 'h', categoria: 'Viajes', grupo: 'Terreno' })], undefined, [rubro('c', 'categoria', 'Comida'), rubro('v', 'categoria', 'Viajes'), rubro('t', 'grupo', 'Terreno')]);
// Una tanda anterior ya trae un movimiento con el nombre nuevo, sin emoji.
enviar([mov({ id: 'i', categoria: 'Alimentos $&' })]);
r = enviar([], undefined, [rubro('c', 'categoria', 'Alimentos $&'), rubro('v', 'categoria', 'Paseos'), rubro('t', 'grupo', 'Rancho')]);
assert.deepStrictEqual(resumen.c.slice(33, 36).map(f => f[0]), ['\u{1F357} Alimentos $&', 'Paseos', '=A7']);
assert.strictEqual(grupos.c[6][0], '\u{1F333} Rancho');
assert.ok(!r.movimientos.some(m => m.categoria.includes('Comida') || m.categoria === 'Viajes'));
assert.strictEqual(categoriaDe(r, 'i'), '\u{1F357} Alimentos $&', 'igual que en la lista');
assert.strictEqual(r.movimientos.find(m => m.id === 'h').grupo, '\u{1F333} Rancho');
// Intercambiar dos nombres no los revuelve.
r = enviar([], undefined, [rubro('c', 'categoria', 'Paseos'), rubro('v', 'categoria', 'Alimentos $&')]);
assert.deepStrictEqual(resumen.c.slice(33, 35).map(f => f[0]), ['\u{1F357} Paseos', 'Alimentos $&']);
assert.strictEqual(categoriaDe(r, 'h'), 'Alimentos $&');
r = enviar([mov({ id: 'j', categoria: 'Paseos' })]);
assert.strictEqual(categoriaDe(r, 'j'), '\u{1F357} Paseos');

// Nada de lo que llega se vuelve fórmula, tampoco al mover filas.
const formula = '=IMPORTXML("https://ejemplo.test")';
r = enviar([mov({ id: formula, concepto: formula, categoria: formula, grupo: formula, notas: formula, cuenta: formula })], undefined, [{ id: 'x', tipo: formula, datos: 1 }]);
assert.strictEqual(categoriaDe(r, formula), formula);
enviar([{ id: 'j', borrar: true }]);

console.log('Codigo.gs: todo bien');
