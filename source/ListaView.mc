import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Prosta lista: używana dla kanałów, dla pytania "Otworzyć?" i dla wyboru ruchu rolety albo jasności.
class ListaView extends WatchUi.View {
    var wybrany as Number = 0;
    private var _tytul as String;
    private var _opis as String;
    private var _pozycje as Array<String>;
    private var _goraWierszy as Number = 0;
    private var _wiersz as Number = 1;

    function initialize(tytul as String, opis as String, pozycje as Array<String>) {
        View.initialize();
        _tytul = tytul;
        _opis = opis;
        _pozycje = pozycje;
    }

    function przesun(o as Number) as Void {
        var n = _pozycje.size();
        if (n > 0) {
            wybrany = (wybrany + o + n) % n;
        }
        WatchUi.requestUpdate();
    }

    function przesunBezZawijania(o as Number) as Void {
        if (wybrany + o >= 0 && wybrany + o < _pozycje.size()) {
            przesun(o);
        }
    }

    // Dotknięcie: -1 = wiersz wyżej, 0 = wybrany, 1 = wiersz niżej.
    function dotknietyWiersz(y as Number) as Number {
        if (y < _goraWierszy + _wiersz) {
            return -1;
        }
        return y < _goraWierszy + 2 * _wiersz ? 0 : 1;
    }

    // Zegarki bez małego okienka: okrągłe i prostokątne.
    private function rysujDuzyEkran(dc as Graphics.Dc, w as Number, h as Number) as Void {
        var maly = dc.getFontHeight(Graphics.FONT_XTINY);
        var yTytulu = h * 9 / 100 + maly / 2;
        Rysunki.wiersz(dc, yTytulu, Graphics.FONT_XTINY, _tytul);
        var gora = yTytulu + maly / 2;
        if (!_opis.equals("")) {
            Rysunki.wiersz(dc, gora + maly / 2, Graphics.FONT_XTINY, _opis);
            gora = gora + maly;
        }
        gora = gora + h / 50;
        var wiersz = (h * 88 / 100 - gora) / 3;
        _goraWierszy = gora;
        _wiersz = wiersz;
        if (_pozycje.size() == 0) {
            return;
        }
        if (wybrany > 0) {
            Rysunki.wiersz(dc, gora + wiersz / 2, Graphics.FONT_XTINY, _pozycje[wybrany - 1]);
        }
        if (wybrany + 1 < _pozycje.size()) {
            Rysunki.wiersz(dc, gora + wiersz * 5 / 2, Graphics.FONT_XTINY, _pozycje[wybrany + 1]);
        }
        Rysunki.wiersz(dc, h * 94 / 100, Graphics.FONT_XTINY, (wybrany + 1) + "/" + _pozycje.size());
        dc.setColor(Rysunki.akcent(), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, gora + wiersz, w, wiersz);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        Rysunki.wiersz(dc, gora + wiersz * 3 / 2, Graphics.FONT_SMALL, _pozycje[wybrany]);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var srodek = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var okno = Rysunki.okienko();
        if (okno == null) {
            rysujDuzyEkran(dc, w, h);
            return;
        }
        var gora = okno.y + okno.height;
        var tytulX = okno.x / 2 + 6;
        var tytulW = okno.x - 20;
        dc.drawText(okno.x + okno.width / 2, okno.y + okno.height / 2, Graphics.FONT_XTINY,
            (wybrany + 1) + "/" + _pozycje.size(), srodek);
        if (_opis.equals("")) {
            Rysunki.napis(dc, tytulX, gora / 2 + 6, tytulW, Graphics.FONT_XTINY, _tytul);
        } else {
            Rysunki.napis(dc, tytulX, gora / 3 + 2, tytulW, Graphics.FONT_XTINY, _tytul);
            Rysunki.napis(dc, tytulX, gora * 3 / 4 + 2, tytulW, Graphics.FONT_XTINY, _opis);
        }

        // Trzy wiersze: poprzedni, wybrany (na białym tle), następny.
        var wiersz = (h - gora) / 3;
        _goraWierszy = gora;
        _wiersz = wiersz;
        if (wybrany > 0) {
            Rysunki.napis(dc, w / 2, gora + wiersz / 2, w - 24, Graphics.FONT_XTINY, _pozycje[wybrany - 1]);
        }
        if (wybrany + 1 < _pozycje.size()) {
            Rysunki.napis(dc, w / 2, gora + wiersz * 5 / 2 - 2, w - 56, Graphics.FONT_XTINY, _pozycje[wybrany + 1]);
        }
        dc.fillRectangle(0, gora + wiersz, w, wiersz);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        if (_pozycje.size() > 0) {
            Rysunki.napis(dc, w / 2, gora + wiersz * 3 / 2, w - 16, Graphics.FONT_SMALL, _pozycje[wybrany]);
        }
    }
}

// UP/DOWN przewija, BACK wraca (domyślne zachowanie).
class ListaDelegate extends ZatwierdzDelegate {
    protected var _lista as ListaView;

    function initialize(lista as ListaView) {
        ZatwierdzDelegate.initialize();
        _lista = lista;
    }

    // Dotknięcie innego wiersza tylko go zaznacza, a dopiero dotknięcie zaznaczonego zatwierdza.
    function dotknieto(y as Number) as Void {
        var o = _lista.dotknietyWiersz(y);
        if (o == 0) {
            zatwierdz();
        } else {
            _lista.przesunBezZawijania(o);
        }
    }

    function onPreviousPage() as Boolean {
        _lista.przesun(-1);
        return true;
    }

    function onNextPage() as Boolean {
        _lista.przesun(1);
        return true;
    }
}

class KanalyDelegate extends ListaDelegate {
    private var _kanaly as Array;

    function initialize(lista as ListaView, kanaly as Array) {
        ListaDelegate.initialize(lista);
        _kanaly = kanaly;
    }

    function zatwierdz() as Void {
        var k = _kanaly[_lista.wybrany] as Array;
        var s = new Sterownik(k[0] as Number, k[1] as Number, k[2] as String);
        var widok = new KanalView(s);
        WatchUi.pushView(widok, new KanalDelegate(widok, s), WatchUi.SLIDE_IMMEDIATE);
    }
}

class PytanieDelegate extends ListaDelegate {
    private var _sterownik as Sterownik;

    function initialize(lista as ListaView, sterownik as Sterownik) {
        ListaDelegate.initialize(lista);
        _sterownik = sterownik;
    }

    function zatwierdz() as Void {
        var tak = _lista.wybrany == 1;
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        if (tak) {
            _sterownik.potwierdzono();
        }
    }
}

class WyborDelegate extends ListaDelegate {
    private var _sterownik as Sterownik;

    function initialize(lista as ListaView, sterownik as Sterownik) {
        ListaDelegate.initialize(lista);
        _sterownik = sterownik;
    }

    function zatwierdz() as Void {
        var ktore = _lista.wybrany;
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        _sterownik.wybrano(ktore);
    }
}
