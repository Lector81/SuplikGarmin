import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Prosta lista: używana dla kanałów, dla pytania "Otworzyć?" i dla ruchów rolety.
class ListaView extends WatchUi.View {
    var wybrany as Number = 0;
    private var _tytul as String;
    private var _opis as String;
    private var _pozycje as Array<String>;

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

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var srodek = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        // Położenie małego okienka podaje zegarek, nie wpisujemy go na sztywno.
        var okno = null;
        if (WatchUi has :getSubscreen) {
            okno = WatchUi.getSubscreen();
        }
        var gora = h / 4;
        var tytulX = w / 2;
        var tytulW = w / 2;
        if (okno != null) {
            gora = okno.y + okno.height;
            tytulX = okno.x / 2 + 6;
            tytulW = okno.x - 20;
            dc.drawText(okno.x + okno.width / 2, okno.y + okno.height / 2, Graphics.FONT_XTINY,
                (wybrany + 1) + "/" + _pozycje.size(), srodek);
        }
        if (_opis.equals("")) {
            Rysunki.napis(dc, tytulX, gora / 2 + 6, tytulW, Graphics.FONT_XTINY, _tytul);
        } else {
            Rysunki.napis(dc, tytulX, gora / 3 + 2, tytulW, Graphics.FONT_XTINY, _tytul);
            Rysunki.napis(dc, tytulX, gora * 3 / 4 + 2, tytulW, Graphics.FONT_XTINY, _opis);
        }

        // Trzy wiersze: poprzedni, wybrany (na białym tle), następny.
        var wiersz = (h - gora) / 3;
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
class ListaDelegate extends WatchUi.BehaviorDelegate {
    protected var _lista as ListaView;

    function initialize(lista as ListaView) {
        BehaviorDelegate.initialize();
        _lista = lista;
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

    function onSelect() as Boolean {
        var k = _kanaly[_lista.wybrany] as Array;
        var s = new Sterownik(k[0] as Number, k[1] as Number, k[2] as String);
        WatchUi.pushView(new KanalView(s), new KanalDelegate(s), WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}

class PytanieDelegate extends ListaDelegate {
    private var _sterownik as Sterownik;

    function initialize(lista as ListaView, sterownik as Sterownik) {
        ListaDelegate.initialize(lista);
        _sterownik = sterownik;
    }

    function onSelect() as Boolean {
        var tak = _lista.wybrany == 1;
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        if (tak) {
            _sterownik.potwierdzono();
        }
        return true;
    }
}

class RoletaDelegate extends ListaDelegate {
    private var _sterownik as Sterownik;

    function initialize(lista as ListaView, sterownik as Sterownik) {
        ListaDelegate.initialize(lista);
        _sterownik = sterownik;
    }

    function onSelect() as Boolean {
        var ktore = _lista.wybrany;
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        _sterownik.wybranoRolete(ktore);
        return true;
    }
}
