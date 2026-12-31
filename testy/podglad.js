// Rysuje ekrany z prawdziwego kodu (ListaView, KanalView, Rysunki) do pliku HTML.
// Kroje pisma są przybliżone, więc to sprawdzian układu, a nie wierny obraz zegarka.
//   node testy/podglad.js plik.html
const fs = require("fs");
const path = require("path");
const { drzewo, js } = require("./monkeyc.js");
const z = (p) => path.join(__dirname, "..", p);
const kod = ["source/Model.mc", "source/Rysunki.mc", "source/Dotyk.mc", "source/ListaView.mc", "source/KanalView.mc"]
  .map((p) => js(drzewo(z(p)), { czlonkowie: new Set() })).join("\n");
const Graphics = { COLOR_WHITE: "#fff", COLOR_BLACK: "#000", COLOR_TRANSPARENT: -1, FONT_XTINY: 0, FONT_SMALL: 1, TEXT_JUSTIFY_CENTER: 1, TEXT_JUSTIFY_VCENTER: 4 };
const problemy = [];

function ekran(o, rysuj, opis) {
  const wys = [o.xt, o.sm], W = (t, f) => t.length * wys[f] * 0.47;
  const el = [], uzyte = new Set();
  let kolor = "#fff", gr = 1;
  const okrag = o.kszt === 1;
  const wSrodku = (x, y) => !okrag || Math.hypot(x - o.w / 2, y - o.h / 2) <= o.w / 2 + 1;
  const dc = {
    getWidth: () => o.w, getHeight: () => o.h, getFontHeight: (f) => wys[f], setPenWidth: (g) => { gr = g; },
    setColor: (a) => { kolor = typeof a === "number" ? "#" + a.toString(16).padStart(6, "0") : a; uzyte.add(kolor); }, clear: () => {},
    fillRectangle: (x, y, w, h) => el.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${kolor}"/>`),
    drawRectangle: (x, y, w, h) => el.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="none" stroke="${kolor}" stroke-width="${gr}"/>`),
    drawRoundedRectangle: (x, y, w, h, r) => el.push(`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="none" stroke="${kolor}" stroke-width="${gr}"/>`),
    fillPolygon: (p) => el.push(`<polygon points="${p.map((q) => q.join(",")).join(" ")}" fill="${kolor}"/>`),
    drawLine: (a, b, c, d) => el.push(`<line x1="${a}" y1="${b}" x2="${c}" y2="${d}" stroke="${kolor}" stroke-width="${gr}"/>`),
    fillCircle: (x, y, r) => el.push(`<circle cx="${x}" cy="${y}" r="${r}" fill="${kolor}"/>`),
    drawCircle: (x, y, r) => el.push(`<circle cx="${x}" cy="${y}" r="${r}" fill="none" stroke="${kolor}" stroke-width="${gr}"/>`),
    drawText: (x, y, f, t) => {
      const sz = W(t, f) / 2, h = wys[f] * 0.36;
      if (t && ![[x - sz, y - h], [x + sz, y - h], [x - sz, y + h], [x + sz, y + h]].every(([a, b]) => a >= 0 && a <= o.w && b >= 0 && b <= o.h && wSrodku(a, b))) problemy.push(`${o.n} / ${opis}: "${t}" wychodzi poza ekran`);
      el.push(`<text x="${x}" y="${y + wys[f] * 0.27}" font-size="${wys[f] * 0.78}" text-anchor="middle" fill="${kolor}">${t}</text>`);
    },
  };
  const G = { ...Graphics, fitTextToArea: (t, f, w) => {
    if (W(t, f) <= w) return t;
    problemy.push(`${o.n} / ${opis}: "${t}" skrócone`);
    return t.slice(0, Math.max(0, Math.floor(w / wys[f] / 0.47) - 2)) + "…";
  } };
  const WatchUi = { View: class { initialize() {} }, BehaviorDelegate: class { initialize() {} }, requestUpdate() {} };
  if (o.okno) WatchUi.getSubscreen = () => o.okno;
  const System = { SCREEN_SHAPE_ROUND: 1, SCREEN_SHAPE_RECTANGLE: 3, getDeviceSettings: () => ({ screenShape: o.kszt, isTouchScreen: !!o.dotyk, requiresBurnInProtection: o.w > 300 }) };
  dodaj(Number, "toNumber", function () { return Math.trunc(this); });
  dodaj(String, "toUpper", function () { return this.toUpperCase(); });
  new Function("Graphics", "WatchUi", "System", "rysuj", "dc", kod + "\nrysuj({ ListaView, KanalView, Model, Rysunki }, dc);")(G, WatchUi, System, rysuj, dc);
  if (o.kszt === 4 && [...uzyte].some((k) => k !== "#fff" && k !== "#000")) problemy.push(`${o.n} / ${opis}: kolor na dwukolorowym ekranie`);
  const maska = okrag ? `<circle cx="${o.w / 2}" cy="${o.h / 2}" r="${o.w / 2}"/>` : `<rect width="${o.w}" height="${o.h}" rx="${o.w / 12}"/>`;
  const id = "m" + Math.random().toString(36).slice(2);
  const okno = o.okno ? `<rect x="${o.okno.x}" y="${o.okno.y}" width="${o.okno.width}" height="${o.okno.height}" rx="31" fill="none" stroke="#555"/>` : "";
  return `<figure><svg width="170" viewBox="0 0 ${o.w} ${o.h}"><clipPath id="${id}">${maska}</clipPath><g clip-path="url(#${id})"><rect width="${o.w}" height="${o.h}"/>${el.join("")}${okno}</g></svg><figcaption>${o.n}<br>${opis}</figcaption></figure>`;
}
function dodaj(typ, n, f) { if (!typ.prototype[n]) Object.defineProperty(typ.prototype, n, { value: f }); }

const zegarki = [
  { n: "Instinct 2X", w: 176, h: 176, kszt: 4, xt: 19, sm: 25, okno: { x: 113, y: 0, width: 62, height: 62 } },
  { n: "dwukolorowy bez okienka", w: 176, h: 176, kszt: 4, xt: 19, sm: 25 },
  { n: "okrągły 218", w: 218, h: 218, kszt: 1, xt: 21, sm: 27 },
  { n: "okrągły 260", w: 260, h: 260, kszt: 1, xt: 23, sm: 31 },
  { n: "okrągły 454, dotyk", w: 454, h: 454, kszt: 1, xt: 40, sm: 54, dotyk: true },
  { n: "prostokąt 240", w: 240, h: 240, kszt: 3, xt: 23, sm: 31, dotyk: true },
  { n: "prostokąt 320x360", w: 320, h: 360, kszt: 3, xt: 33, sm: 42, dotyk: true },
];
const lista = (t, o, p, w) => (K, dc) => { const v = new K.ListaView(t, o, p); v.wybrany = w; v.onUpdate(dc); };
const kanal = (rodzaj, stan, poz, nazwa, kom, pomiar) => (K, dc) => {
  const m = new K.Model();
  m.initialize(rodzaj);
  if (stan !== "?") { m.odswiez(); m.poOdczycie(200, true, stan, poz, pomiar); }
  if (kom) m.komunikat = kom;
  new K.KanalView({ model: m, nazwa }).onUpdate(dc);
};
const ekrany = [
  ["lista", lista("Suplik", "", ["Brama wjazdowa", "Roleta salon", "Oświetlenie"], 1)],
  ["pytanie", lista("Brama wjazdowa", "Otworzyć?", ["Nie", "Tak"], 0)],
  ["pytanie tak", lista("Brama", "Otworzyć?", ["Nie", "Tak"], 1)],
  ["roleta wybór", lista("Roleta", "Zamkn. 40%", ["Otwórz", "Stop", "Zamknij"], 1)],
  ["światło", kanal(0, true, null, "Oświetlenie")],
  ["światło wył.", kanal(0, false, null, "Oświetlenie")],
  ["brama", kanal(1, true, null, "Brama wjazdowa")],
  ["brama otwarta", kanal(1, false, null, "Brama wjazdowa")],
  ["roleta", kanal(3, null, 40, "Roleta salon")],
  ["ściemniacz", kanal(4, true, 50, "Salon")],
  ["jasność", lista("Salon", "Jasność", ["Wyłącz", "25%", "50%", "75%", "100%"], 2)],
  ["temperatura", kanal(5, null, null, "Temp. na dworze", "", "-12,5°C 100%")],
  ["czujnik", kanal(6, false, null, "Okno kuchnia")],
  ["grupa świateł", kanal(7, true, null, "Parter", "", "Włączone 2/5")],
  ["grupa rolet", kanal(8, false, 60, "Rolety", "", "Zamkn. 10/12")],
  ["scena", kanal(9, false, null, "Wychodzę z domu")],
  ["scena trwa", kanal(9, true, null, "Wychodzę z domu")],
  ["scena pytanie", lista("Noc", "Uruchomić?", ["Nie", "Tak"], 0)],
  ["błąd", kanal(1, "?", null, "Brama", "Nie potwierdzono")],
];
const html = ekrany.map(([o, f]) => `<section>${zegarki.map((g) => ekran(g, f, o)).join("")}</section>`).join("");
if (process.argv[2]) fs.writeFileSync(process.argv[2], `<meta charset="utf-8"><style>body{background:#999;font-family:"DejaVu Sans Condensed",sans-serif;margin:8px}section{display:flex;gap:8px}figure{margin:4px;text-align:center;font-size:11px}</style>${html}`);
console.log(problemy.length ? problemy.join("\n") : "Układ ekranów w porządku");
