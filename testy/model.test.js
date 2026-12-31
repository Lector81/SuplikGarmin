const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const { drzewo, wczytajModel } = require("./monkeyc.js");
const zrodla = path.join(__dirname, "..", "source");
const M = wczytajModel(path.join(zrodla, "Model.mc"));
const ROZKAZY = [M.ROB_WLACZ, M.ROB_WYLACZ, M.ROB_IMPULS_BRAMY, M.ROB_OTWORZ_FURTKE, M.ROB_ODSLON, M.ROB_STOP, M.ROB_ZASLON, M.ROB_JASNOSC, M.ROB_URUCHOM, M.ROB_PRZERWIJ];

function nowy(rodzaj) {
  const m = new M.Model();
  m.initialize(rodzaj);
  const odczyt = m.poOdczycie.bind(m);
  m.poOdczycie = (kod, polaczony, stan, poz, tekst = null) => odczyt(kod, polaczony, stan, poz ?? null, tekst);
  return m;
}
function zeStanem(wlaczona, rodzaj = M.RODZAJ_SWIATLO, poz = null) {
  const m = nowy(rodzaj);
  assert.equal(m.odswiez(), M.ROB_ODCZYT);
  assert.equal(m.poOdczycie(200, true, wlaczona, poz), M.ROB_NIC);
  return m;
}

for (const f of ["source", "wersja-wlasna", "wersja-sklep"]) {
  const k = path.join(__dirname, "..", f);
  for (const p of fs.readdirSync(k).filter((x) => x.endsWith(".mc"))) test(`składnia ${f}/${p}`, () => { drzewo(path.join(k, p)); });
}

test("światło: odczyt, włączenie, potwierdzenie odczytem", () => {
  assert.equal(zeStanem(true).opisPrzycisku(), "wyłącz");
  const m = zeStanem(false);
  assert.equal(m.nacisnietoStart(true), M.ROB_WLACZ);
  assert.equal(m.poRozkazie(200), M.ROB_CZEKAJ);
  assert.equal(m.poCzekaniu(), M.ROB_ODCZYT);
  assert.equal(m.poOdczycie(200, true, true, null), M.ROB_NIC);
  assert.equal(m.opisStanu(), "Włączone");
});

test("światło: przy nieznanym stanie przycisk tylko odczytuje", () => {
  assert.equal(nowy(M.RODZAJ_SWIATLO).nacisnietoStart(true), M.ROB_ODCZYT);
});

test("drugie naciśnięcie w trakcie rozkazu jest pomijane", () => {
  const m = zeStanem(false);
  m.nacisnietoStart(true);
  assert.equal(m.nacisnietoStart(true), M.ROB_NIC);
  m.poRozkazie(200);
  assert.equal(m.nacisnietoStart(true), M.ROB_NIC);
});

test("odmowa i brak telefonu: komunikat, bez ponawiania", () => {
  for (const kod of [400, 401, 403, 404, 429, -104]) {
    const m = zeStanem(false);
    m.nacisnietoStart(true);
    assert.equal(m.poRozkazie(kod), M.ROB_NIC);
    assert.notEqual(m.komunikat, "");
    assert.equal(m.czyBlad(), true);
    assert.equal(m.nacisnietoStart(true), M.ROB_ODCZYT);
  }
});

test("niepewny wynik prowadzi do odczytu, nie do powtórki", () => {
  for (const kod of [-300, -400, -2, 500, 503]) {
    const m = zeStanem(true, M.RODZAJ_BRAMA);
    m.nacisnietoStart(true);
    m.potwierdzono(true);
    assert.equal(m.poRozkazie(kod), M.ROB_CZEKAJ);
    assert.equal(m.poCzekaniu(), M.ROB_ODCZYT);
    assert.equal(m.poOdczycie(200, true, true, null), M.ROB_NIC);
    assert.equal(m.komunikat, "Nie potwierdzono");
  }
});

test("gdy lampa nie reaguje, kończy po trzech odczytach", () => {
  const m = zeStanem(false);
  m.nacisnietoStart(true);
  let r = m.poRozkazie(200), odczyty = 0;
  while (r === M.ROB_CZEKAJ) { m.poCzekaniu(); odczyty++; r = m.poOdczycie(200, true, false, null); }
  assert.equal(odczyty, 3);
  assert.equal(m.komunikat, "Bez zmiany");
});

test("brama i furtka: GPS tylko pyta, rusza dopiero potwierdzenie", () => {
  for (const [rodzaj, rozkaz] of [[M.RODZAJ_BRAMA, M.ROB_IMPULS_BRAMY], [M.RODZAJ_FURTKA, M.ROB_OTWORZ_FURTKE]]) {
    const m = zeStanem(true, rodzaj);
    assert.equal(m.opisPytania(), "Otworzyć?");
    assert.equal(m.nacisnietoStart(true), M.ROB_PYTAJ);
    assert.equal(m.potwierdzono(true), rozkaz);
    assert.equal(m.potwierdzono(true), M.ROB_NIC);
    m.poRozkazie(200); m.poCzekaniu();
    assert.equal(m.poOdczycie(200, true, false, null), M.ROB_NIC);
    assert.equal(m.komunikat, "Wysłano");
    assert.equal(m.czyBlad(), false);
  }
});

test("brama: stary stan jest najpierw odświeżany, a spóźnione Tak nie działa", () => {
  const m = zeStanem(true, M.RODZAJ_BRAMA);
  assert.equal(m.nacisnietoStart(false), M.ROB_ODCZYT);
  assert.equal(m.poOdczycie(200, true, false, null), M.ROB_PYTAJ);
  assert.equal(m.opisPytania(), "Ruszyć?");
  assert.equal(m.potwierdzono(false), M.ROB_NIC);
});

test("brama offline: bez pytania i bez rozkazu", () => {
  const m = nowy(M.RODZAJ_BRAMA);
  m.nacisnietoStart(false);
  assert.equal(m.poOdczycie(200, false, null, null), M.ROB_NIC);
  assert.equal(m.potwierdzono(true), M.ROB_NIC);
  m.odswiez();
  assert.equal(m.poOdczycie(200, true, null, null), M.ROB_NIC, "stare pytanie nie wraca");
});

test("roleta: otwórz, stop, zamknij; stop działa podczas śledzenia ruchu", () => {
  const m = zeStanem(null, M.RODZAJ_ROLETA, 100);
  assert.equal(m.nacisnietoStart(true), M.ROB_WYBIERZ);
  assert.equal(m.wybranoRolete(0), M.ROB_ODSLON);
  assert.equal(m.wybranoRolete(2), M.ROB_NIC);
  m.poRozkazie(200);
  assert.equal(m.nacisnietoStart(true), M.ROB_WYBIERZ);
  assert.equal(m.wybranoRolete(1), M.ROB_STOP);
  m.poRozkazie(200); m.poCzekaniu();
  assert.equal(m.nacisnietoStart(true), M.ROB_WYBIERZ);
  assert.equal(m.wybranoRolete(2), M.ROB_ZASLON);
});

test("roleta: śledzenie kończy się po zatrzymaniu i zawsze ma koniec", () => {
  for (const pozycje of [[90, 60, 30, 0, 0, 0], [...Array(30).keys()]]) {
    const m = zeStanem(null, M.RODZAJ_ROLETA, 100);
    m.wybranoRolete(0);
    let r = m.poRozkazie(200), i = 0;
    while (r === M.ROB_CZEKAJ) { m.poCzekaniu(); r = m.poOdczycie(200, true, null, pozycje[i++]); }
    assert.ok(i <= 10);
    if (pozycje.length === 6) { assert.equal(i, 5); assert.equal(m.opisStanu(), "Otwarta"); }
    assert.equal(m.komunikat, "");
  }
});

test("ściemniacz: wybór, jasność i powolne rozjaśnianie", () => {
  const m = zeStanem(false, M.RODZAJ_SCIEMNIACZ, 0);
  assert.equal(m.opisStanu(), "Wyłączony");
  assert.equal(m.nacisnietoStart(true), M.ROB_WYBIERZ);
  assert.equal(m.wybranoJasnosc(0), M.ROB_WLACZ);
  m.poRozkazie(200); m.poCzekaniu();
  assert.equal(m.poOdczycie(200, true, true, 100), M.ROB_NIC);
  assert.equal(m.wybranoJasnosc(2), M.ROB_JASNOSC);
  assert.equal(m.jasnosc, 50);
  assert.equal(m.poRozkazie(200), M.ROB_CZEKAJ);
  m.poCzekaniu();
  assert.equal(m.poOdczycie(200, true, true, 80), M.ROB_CZEKAJ);
  m.poCzekaniu();
  assert.equal(m.poOdczycie(200, true, true, 50), M.ROB_NIC);
  assert.equal(m.opisStanu(), "Jasność 50%");
  assert.equal(m.komunikat, "");
  m.wybranoJasnosc(4);
  let r = m.poRozkazie(200), n = 0;
  while (r === M.ROB_CZEKAJ) { m.poCzekaniu(); n++; r = m.poOdczycie(200, true, true, 50); }
  assert.equal(n, 4);
  assert.equal(m.komunikat, "Bez zmiany");
});

test("pomiar i czujnik: tylko odczyt", () => {
  const t = nowy(M.RODZAJ_POMIAR);
  t.odswiez();
  t.poOdczycie(200, true, null, null, "21,5°C 45%");
  assert.equal(t.opisStanu(), "21,5°C 45%");
  assert.equal(t.nacisnietoStart(true), M.ROB_ODCZYT);
  t.poOdczycie(200, true, null, null, "");
  assert.equal(t.opisStanu(), "Brak odczytu");
  const c = zeStanem(false, M.RODZAJ_CZUJNIK);
  assert.equal(c.opisStanu(), "Otwarte");
  assert.equal(c.nacisnietoStart(true), M.ROB_ODCZYT);
});

test("scena: pytanie, uruchomienie i przerwanie", () => {
  const m = zeStanem(false, M.RODZAJ_SCENA);
  assert.equal(m.opisStanu(), "Gotowa");
  assert.equal(m.nacisnietoStart(true), M.ROB_PYTAJ);
  assert.equal(m.opisPytania(), "Uruchomić?");
  assert.equal(m.potwierdzono(true), M.ROB_URUCHOM);
  assert.equal(m.poRozkazie(202), M.ROB_CZEKAJ);
  m.poCzekaniu();
  assert.equal(m.poOdczycie(200, true, true, null), M.ROB_NIC);
  assert.equal(m.opisStanu(), "Trwa");
  assert.equal(m.nacisnietoStart(true), M.ROB_PYTAJ);
  assert.equal(m.opisPytania(), "Przerwać?");
  assert.equal(m.potwierdzono(true), M.ROB_PRZERWIJ);
});

test("grupy: światła i rolety", () => {
  const m = nowy(M.RODZAJ_GRUPA_SWIATEL);
  m.odswiez();
  m.poOdczycie(200, true, true, null, "Włączone 2/5");
  assert.equal(m.opisStanu(), "Włączone 2/5");
  assert.equal(m.nacisnietoStart(true), M.ROB_WYBIERZ);
  assert.equal(m.wybranoGrupe(1), M.ROB_WYLACZ);
  assert.equal(m.poRozkazie(202), M.ROB_CZEKAJ);
  m.poCzekaniu();
  assert.equal(m.poOdczycie(200, true, false, null, "Włączone 0/5"), M.ROB_NIC);
  const r = nowy(M.RODZAJ_GRUPA_ROLET);
  r.odswiez();
  r.poOdczycie(200, true, false, 40, "Zamkn. 1/3");
  assert.equal(r.nacisnietoStart(true), M.ROB_WYBIERZ);
  assert.equal(r.wybranoRolete(2), M.ROB_ZASLON);
  assert.equal(r.poRozkazie(202), M.ROB_CZEKAJ);
  assert.equal(r.wybranoRolete(1), M.ROB_STOP, "stop działa od razu");
});

test("losowo: rozkaz powstaje tylko z właściwego przycisku", () => {
  let z = 7;
  const los = (n) => (z = (Math.imul(z, 1103515245) + 12345) >>> 0, (z >>> 16) % n);
  const kody = [200, 202, 401, 404, 500, -104, -300, -400];
  const skad = { 0: "start", 1: "tak", 2: "tak", 3: "roleta", 4: "jasnosc", 7: "grupa", 8: "roleta", 9: "tak" };
  for (const rodzaj of [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]) {
    const m = nowy(rodzaj);
    let rozkazy = 0;
    for (let i = 0; i < 50000; i++) {
      const k = ["start", "tak", "roleta", "odswiez", "poRozkazie", "poCzekaniu", "poOdczycie", "jasnosc", "grupa"][los(9)];
      const r = k === "start" ? m.nacisnietoStart(los(2) > 0) : k === "tak" ? m.potwierdzono(los(2) > 0)
        : k === "roleta" ? m.wybranoRolete(los(4)) : k === "grupa" ? m.wybranoGrupe(los(3)) : k === "jasnosc" ? m.wybranoJasnosc(los(6)) : k === "odswiez" ? m.odswiez()
        : k === "poRozkazie" ? m.poRozkazie(kody[los(8)]) : k === "poCzekaniu" ? m.poCzekaniu()
        : m.poOdczycie(kody[los(3)], los(4) > 0, [true, false, null][los(3)], [null, 0, 50, 100][los(4)]);
      if (ROZKAZY.includes(r)) { assert.equal(k, skad[rodzaj]); rozkazy++; }
      m.opisStanu(); m.opisPrzycisku();
    }
    if (rodzaj === 5 || rodzaj === 6) assert.equal(rozkazy, 0); else assert.ok(rozkazy > 100);
  }
});
