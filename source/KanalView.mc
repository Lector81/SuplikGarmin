import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Ekran jednego kanału: nazwa, stan i podpowiedź, co zrobi GPS.
class KanalView extends WatchUi.View {
    private var _sterownik as Sterownik;
    private var _pierwszyRaz as Boolean = true;

    function initialize(sterownik as Sterownik) {
        View.initialize();
        _sterownik = sterownik;
    }

    function onShow() as Void {
        if (_pierwszyRaz) {
            _pierwszyRaz = false;
            _sterownik.odswiez();
        }
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var model = _sterownik.model;
        var w = dc.getWidth();
        var h = dc.getHeight();

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var okno = null;
        if (WatchUi has :getSubscreen) {
            okno = WatchUi.getSubscreen();
        }
        var gora = h / 4;
        var tytulX = w / 2;
        if (okno != null) {
            tytulX = okno.x / 2 + 6;
            gora = okno.y + okno.height;
            Rysunki.stan(dc, okno.x + okno.width / 2, okno.y + okno.height / 2, okno.width / 4, model);
        }
        Rysunki.napis(dc, tytulX, gora / 2 + 6, w / 2, Graphics.FONT_XTINY, "Suplik");

        // Trzy wiersze poniżej okienka.
        var wiersz = (h - gora) / 4;
        var dol = model.komunikat.equals("") ? model.opisPrzycisku() : model.komunikat;
        Rysunki.napis(dc, w / 2, gora + wiersz / 2, w - 8, Graphics.FONT_XTINY, _sterownik.nazwa);
        Rysunki.napis(dc, w / 2, gora + wiersz * 3 / 2 + 4, w - 4, Graphics.FONT_SMALL, model.opisStanu());
        Rysunki.napis(dc, w / 2, gora + wiersz * 5 / 2 + 6, w - 16, Graphics.FONT_XTINY, dol);
    }
}

// GPS = zatwierdź, UP/DOWN = odśwież, BACK = powrót do listy.
class KanalDelegate extends WatchUi.BehaviorDelegate {
    private var _sterownik as Sterownik;

    function initialize(sterownik as Sterownik) {
        BehaviorDelegate.initialize();
        _sterownik = sterownik;
    }

    function onSelect() as Boolean {
        _sterownik.start();
        return true;
    }

    function onPreviousPage() as Boolean {
        _sterownik.odswiez();
        return true;
    }

    function onNextPage() as Boolean {
        _sterownik.odswiez();
        return true;
    }

    function onBack() as Boolean {
        _sterownik.zamknij();
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
        return true;
    }
}
