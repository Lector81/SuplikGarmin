import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Pierwsze uruchomienie i każda zmiana ustawień: pobiera z SUPLA nazwy i rodzaje kanałów,
// po jednym (cała lista naraz mogłaby nie zmieścić się w pamięci), i zapamiętuje je w zegarku.
class StartView extends WatchUi.View {
    private var _tekst as String = "";
    private var _kanaly as Array = [];
    private var _gotowe as Array = [];
    private var _podpis as Number = 0;
    private var _ktory as Number = 0;
    private var _pominiete as String = "";
    private var _powod as String = "";
    private var _dalej as Boolean = false;
    private var _trwa as Boolean = false;
    private var _odNowa as Boolean = false;
    private var _pierwszyRaz as Boolean = true;

    function initialize() {
        View.initialize();
    }

    function onShow() as Void {
        if (_pierwszyRaz) {
            _pierwszyRaz = false;
            zacznij();
        }
    }

    function odNowa() as Void {
        if (_trwa) {
            // Zaczniemy od nowa po odpowiedzi, na którą właśnie czekamy.
            _odNowa = true;
        } else {
            zacznij();
        }
    }

    private function koniec(tekst as String) as Void {
        _trwa = false;
        _tekst = tekst;
        WatchUi.requestUpdate();
    }

    private function zacznij() as Void {
        _odNowa = false;
        _gotowe = [];
        _ktory = 0;
        _pominiete = "";
        _powod = "";
        _dalej = false;
        _podpis = Konto.podpis();
        var wpis = Konto.ustawienie("Kanaly");
        if (Konto.token().equals("")) {
            koniec("Wpisz token w telefonie: Connect IQ, Suplik, Ustawienia");
            return;
        }
        if (Konto.serwer().equals("")) {
            koniec((new Parser()).opisZlegoTokenu(Konto.token()));
            return;
        }
        var k = (new Parser()).kanaly(wpis);
        if (k == null) {
            koniec("Popraw numery, np. 12, 34, S5, G7");
            return;
        }
        if (k.size() == 0) {
            koniec("Wpisz w telefonie numery kanałów");
            return;
        }
        _kanaly = k;
        _trwa = true;
        nastepny();
    }

    private function nastepny() as Void {
        var i = _ktory;
        if (i == _kanaly.size()) {
            if (_gotowe.size() == 0) {
                koniec(_powod);
                return;
            }
            _gotowe = (new Parser()).rozroznij(_gotowe);
            Application.Storage.setValue("kanaly", _gotowe);
            Application.Storage.setValue("podpis", _podpis);
            if (_pominiete.equals("")) {
                pokazListe();
            } else {
                _dalej = true;
                koniec("Pominięte: " + _pominiete + ". " + Rysunki.nazwaPrzycisku() + ": dalej");
            }
            return;
        }
        _tekst = "Pobieram kanały " + (i + 1) + "/" + _kanaly.size();
        WatchUi.requestUpdate();
        var klient = new Klient((_kanaly[i] as Array)[0] as Number, (_kanaly[i] as Array)[2] as String);
        klient.opis(method(:poOpisie));
    }

    private function pokazListe() as Void {
        _trwa = false;
        Konto.start = null;
        var ekran = Ekrany.lista(_gotowe);
        WatchUi.switchToView(ekran[0], ekran[1], WatchUi.SLIDE_IMMEDIATE);
    }

    function zatwierdz() as Void {
        if (_dalej) {
            pokazListe();
        } else {
            odNowa();
        }
    }

    // Kanał, którego nie da się użyć, nie może zablokować pozostałych.
    private function pomin(numer as String, powod as String) as Void {
        _pominiete = _pominiete + (_pominiete.equals("") ? "" : ", ") + numer;
        _powod = powod;
        _ktory = _ktory + 1;
        nastepny();
    }

    function poOpisie(kod as Number, dane as Dictionary or String or Null) as Void {
        if (!_trwa) {
            return;
        }
        if (_odNowa) {
            zacznij();
            return;
        }
        var k = _kanaly[_ktory] as Array;
        var typ = k[2] as String;
        // Tak, jak wpisał to użytkownik: 12, S5 albo G7.
        var numer = typ + (k[0] as Number).toString();
        if (kod != 200 || !(dane instanceof Dictionary)) {
            var opis = (new Model(RODZAJ_SWIATLO)).opisBledu(kod);
            if (kod == 403 && !typ.equals("")) {
                // Token sprzed wersji 0.7 nie ma praw do scen i grup.
                pomin(numer + " (token bez praw)", "Token bez praw do " + (typ.equals("S") ? "scen" : "grup") + ". Utwórz nowy");
            } else if (kod == 403 || kod == 404) {
                pomin(numer, opis + ": " + numer);
            } else {
                koniec(opis + ". " + Rysunki.nazwaPrzycisku() + ": ponów");
            }
            return;
        }
        var f = dane["functionId"];
        var rodzaj = null;
        if (typ.equals("S")) {
            rodzaj = RODZAJ_SCENA;
        } else if (f instanceof Number) {
            rodzaj = typ.equals("G") ? (new Parser()).rodzajGrupy(f) : (new Parser()).rodzaj(f);
        }
        if (rodzaj == null) {
            pomin(numer, numer + ": zegarek tego nie obsługuje");
            return;
        }
        var nazwa = k[1] as String;
        var c = dane["caption"];
        if (nazwa.equals("") && c instanceof String) {
            nazwa = c;
        }
        if (nazwa.equals("")) {
            if (typ.equals("")) {
                nazwa = (new Parser()).nazwaDomyslna(f as Number);
            } else {
                nazwa = typ.equals("S") ? "Scena" : "Grupa";
            }
        }
        _gotowe.add([k[0], rodzaj, nazwa]);
        _ktory = _ktory + 1;
        nastepny();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        var okno = Rysunki.okienko();
        if (okno == null) {
            var y = h * 22 / 100;
            Rysunki.wiersz(dc, y, Graphics.FONT_SMALL, "Suplik");
            var u = Graphics.fitTextToArea(_tekst, Graphics.FONT_XTINY, w * 76 / 100, h * 46 / 100, true);
            dc.drawText(w / 2, h * 55 / 100, Graphics.FONT_XTINY, u == null ? "" : u,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }
        var gora = okno.y + okno.height;
        var tytulX = okno.x / 2 + 6;
        Rysunki.pytajnik(dc, okno.x + okno.width / 2, okno.y + okno.height / 2);
        Rysunki.napis(dc, tytulX, gora / 2 + 6, w / 2, Graphics.FONT_XTINY, "Suplik");
        var t = Graphics.fitTextToArea(_tekst, Graphics.FONT_XTINY, w - 28, h - gora - 14, true);
        dc.drawText(w / 2, gora + (h - gora) / 2 - 4, Graphics.FONT_XTINY, t == null ? "" : t,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class StartDelegate extends ZatwierdzDelegate {
    private var _widok as StartView;

    function initialize(widok as StartView) {
        ZatwierdzDelegate.initialize();
        _widok = widok;
    }

    function zatwierdz() as Void {
        _widok.zatwierdz();
    }
}
