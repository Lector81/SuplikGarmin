const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const { wczytajModel } = require("./monkeyc.js");
const k = path.join(__dirname, "..");
const M = wczytajModel(path.join(k, "source", "Model.mc"), path.join(k, "wersja-sklep", "Parser.mc"));
const p = new M.Parser();
const tok = (a) => "MzFhNjY0NGI." + Buffer.from(a).toString("base64");

test("adres serwera z tokenu", () => {
  for (const a of ["https://svr1.supla.org", "https://svr12.supla.org", "https://svr123.supla.org", "https://moj.dom.pl:8443"]) {
    assert.equal(p.serwer(tok(a)), a);
    assert.equal(p.serwer(tok(a).replace(/=+$/, "")), a);
    assert.equal(p.serwer(tok(a + "/")), a);
  }
  for (const zly of ["", "abc", ".abc", "abc.", "abc.@@@", tok("http://svr1.supla.org"), tok("zażółć gęślą jaźń")]) assert.equal(p.serwer(zly), null);
  assert.equal(p.bezOdstepow(" a b\r\n\tc\u00a0\u200b "), "abc");
  const t = tok("https://svr12.supla.org");
  assert.equal(p.bezOdstepow(t), t, "litery t, r, n zostają");
  assert.equal(p.opisZlegoTokenu("abc"), "Token bez kropki, znaków: 3. Skopiuj cały.");
  assert.equal(p.opisZlegoTokenu("abc.de"), "Zły koniec tokenu, znaków: 3+2. Skopiuj cały.");
});

test("znaki = na końcu tokenu są uzupełniane", () => {
  for (const a of ["https://svr1.supla.org", "https://svr12.supla.org", "https://svr123.supla.org"]) {
    const t = tok(a), goly = t.replace(/=+$/, "");
    for (const w of [t, goly, goly + "=", " " + goly + "== \n"]) assert.equal(p.pelnyToken(w), t);
    assert.equal(p.serwer(p.pelnyToken(goly)), a);
  }
  assert.equal(p.pelnyToken("abc=="), "abc");
  assert.equal(p.pelnyToken(""), "");
});

test("numery i nazwy kanałów", () => {
  assert.deepEqual(p.kanaly("12, 34 Brama, 56"), [[12, "", ""], [34, "Brama", ""], [56, "", ""]]);
  assert.deepEqual(p.kanaly("12 34 56"), [[12, "", ""], [34, "", ""], [56, "", ""]]);
  assert.deepEqual(p.kanaly("12=Lampa mała;34: Roleta\n56 - Furtka,"), [[12, "Lampa mała", ""], [34, "Roleta", ""], [56, "Furtka", ""]]);
  assert.deepEqual(p.kanaly("5,5,6"), [[5, "", ""], [6, "", ""]]);
  assert.deepEqual(p.kanaly(" "), []);
  assert.deepEqual(p.kanaly("12, S5, g7 Rolety, S 8: Noc, 5"), [[12, "", ""], [5, "", "S"], [7, "Rolety", "G"], [8, "Noc", "S"], [5, "", ""]]);
  assert.deepEqual(p.kanaly("S5,s5"), [[5, "", "S"]]);
  assert.equal(p.kanaly("Salon"), null);
  assert.equal(p.kanaly("12, G"), null);
  assert.equal(p.kanaly("Brama"), null);
  assert.equal(p.kanaly("12, Brama"), null);
  assert.equal(p.kanaly("12345678901"), null);
  assert.equal(p.kanaly([...Array(15).keys()].join(",")).length, 10);
});

test("rodzaje kanałów takie same jak w Buduj.java", () => {
  const java = fs.readFileSync(path.join(k, "narzedzia", "Buduj.java"), "utf8");
  const mapa = new Map([...java.matchAll(/Map\.entry\((\d+), (\d)\)/g)].map((x) => [+x[1], +x[2]]));
  assert.equal(mapa.size, 26);
  for (let f = 0; f <= 1100; f++) assert.equal(p.rodzaj(f), mapa.get(f) ?? null);
});

test("nazwy domyślne i rozróżnianie takich samych", () => {
  assert.equal(p.nazwaDomyslna(20), "Brama");
  assert.equal(p.nazwaDomyslna(110), "Roleta");
  assert.equal(p.nazwaDomyslna(180), "Ściemniacz");
  assert.equal(p.nazwaDomyslna(60), "Czujnik");
  for (let f = 0; f <= 1100; f++) if (p.rodzaj(f) !== null) assert.notEqual(p.nazwaDomyslna(f), "Kanał", String(f));
  assert.deepEqual(p.rozroznij([[1, 1, "Brama"], [2, 0, "Lampa"], [3, 1, "Brama"]]), [[1, 1, "Brama 1"], [2, 0, "Lampa"], [3, 1, "Brama 3"]]);
  assert.deepEqual(p.rozroznij([]), []);
});

test("grupy: światła i rolety tak, bramy i furtki nie", () => {
  for (const f of [130, 140, 180]) assert.equal(p.rodzajGrupy(f), M.RODZAJ_GRUPA_SWIATEL);
  assert.equal(p.rodzajGrupy(110), M.RODZAJ_GRUPA_ROLET);
  for (const f of [10, 20, 30, 90, 40, 60, 400]) assert.equal(p.rodzajGrupy(f), null);
});
