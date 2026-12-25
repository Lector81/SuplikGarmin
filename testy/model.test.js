const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const { drzewo, wczytajModel } = require("./monkeyc.js");
const zrodla = path.join(__dirname, "..", "source");
const M = wczytajModel(path.join(zrodla, "Model.mc"));

function zeStanem(wlaczona) {
  const m = new M.Model();
  assert.equal(m.odswiez(), M.ROB_ODCZYT);
  assert.equal(m.poOdczycie(200, true, wlaczona), M.ROB_NIC);
  return m;
}

for (const p of fs.readdirSync(zrodla)) test("składnia " + p, () => { drzewo(path.join(zrodla, p)); });

test("odczyt pokazuje stan i podpowiedź", () => {
  const m = zeStanem(true);
  assert.equal(m.opisStanu(), "Włączona");
  assert.equal(m.opisPrzycisku(), "GPS: wyłącz");
});

test("włączenie potwierdzone odczytem", () => {
  const m = zeStanem(false);
  assert.equal(m.nacisnietoStart(), M.ROB_WLACZ);
  assert.equal(m.poRozkazie(200), M.ROB_CZEKAJ);
  assert.equal(m.poCzekaniu(), M.ROB_ODCZYT);
  assert.equal(m.poOdczycie(200, true, true), M.ROB_NIC);
  assert.equal(m.stan, true);
});

test("przy nieznanym stanie przycisk tylko odczytuje", () => {
  assert.equal(new M.Model().nacisnietoStart(), M.ROB_ODCZYT);
});

test("drugie naciśnięcie w trakcie rozkazu jest pomijane", () => {
  const m = zeStanem(false);
  m.nacisnietoStart();
  assert.equal(m.nacisnietoStart(), M.ROB_NIC);
  m.poRozkazie(200);
  assert.equal(m.nacisnietoStart(), M.ROB_NIC);
});

test("odmowa i brak telefonu: komunikat, bez ponawiania", () => {
  for (const kod of [400, 401, 403, 404, 429, -104]) {
    const m = zeStanem(false);
    m.nacisnietoStart();
    assert.equal(m.poRozkazie(kod), M.ROB_NIC);
    assert.notEqual(m.komunikat, "");
    assert.equal(m.nacisnietoStart(), M.ROB_ODCZYT);
  }
});

test("niepewny wynik prowadzi do odczytu, nie do powtórki", () => {
  for (const kod of [-300, -400, -2, 500, 503]) {
    const m = zeStanem(false);
    m.nacisnietoStart();
    assert.equal(m.poRozkazie(kod), M.ROB_CZEKAJ);
    assert.equal(m.poCzekaniu(), M.ROB_ODCZYT);
  }
});

test("gdy lampa nie reaguje, kończy po trzech odczytach", () => {
  const m = zeStanem(false);
  m.nacisnietoStart();
  let r = m.poRozkazie(200), odczyty = 0;
  while (r === M.ROB_CZEKAJ) { m.poCzekaniu(); odczyty++; r = m.poOdczycie(200, true, false); }
  assert.equal(odczyty, 3);
  assert.equal(m.komunikat, "Bez zmiany");
});

test("losowo: rozkaz powstaje tylko z naciśnięcia przycisku", () => {
  let z = 7;
  const los = (n) => (z = (Math.imul(z, 1103515245) + 12345) >>> 0, (z >>> 16) % n);
  const kody = [200, 202, 401, 404, 500, -104, -300, -400];
  const m = new M.Model();
  let rozkazy = 0;
  for (let i = 0; i < 50000; i++) {
    const k = los(5);
    const r = k === 0 ? m.nacisnietoStart() : k === 1 ? m.odswiez() : k === 2 ? m.poRozkazie(kody[los(8)])
      : k === 3 ? m.poCzekaniu() : m.poOdczycie(kody[los(8)], los(4) > 0, [true, false, null][los(3)]);
    if (r === M.ROB_WLACZ || r === M.ROB_WYLACZ) { assert.equal(k, 0); rozkazy++; }
  }
  assert.ok(rozkazy > 100);
});
