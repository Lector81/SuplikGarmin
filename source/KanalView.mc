import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class KanalView extends WatchUi.View {
    private var _sterownik as Sterownik;
    private var _nazwa as String;
    private var _pierwszyRaz as Boolean = true;

    function initialize(sterownik as Sterownik) {
        View.initialize();
        _sterownik = sterownik;
        _nazwa = WatchUi.loadResource(Rez.Strings.Nazwa) as String;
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
        if (okno != null) {
            tytulX = okno.x / 2 + 6;
            gora = okno.y + okno.height;
            rysujLampe(dc, okno.x + okno.width / 2, okno.y + okno.height / 2, okno.width / 4, model.stan);
        }
        dc.drawText(tytulX, gora / 2 + 6, Graphics.FONT_XTINY, "Suplik", srodek);

        // Trzy wiersze poniżej okienka.
        var wiersz = (h - gora) / 4;
        var dol = model.komunikat.equals("") ? model.opisPrzycisku() : model.komunikat;
        var nazwa = Graphics.fitTextToArea(_nazwa, Graphics.FONT_XTINY, w - 8, dc.getFontHeight(Graphics.FONT_XTINY), true);
        dc.drawText(w / 2, gora + wiersz / 2, Graphics.FONT_XTINY, nazwa == null ? "" : nazwa, srodek);
        dc.drawText(w / 2, gora + wiersz * 3 / 2 + 4, Graphics.FONT_SMALL, model.opisStanu(), srodek);
        dc.drawText(w / 2, gora + wiersz * 5 / 2 + 6, Graphics.FONT_XTINY, dol, srodek);
    }

    private function rysujLampe(dc as Graphics.Dc, x as Number, y as Number, r as Number, stan as Boolean or Null) as Void {
        if (stan == null) {
            dc.drawText(x, y, Graphics.FONT_SMALL, "?", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else if (stan) {
            dc.fillCircle(x, y, r);
        } else {
            dc.setPenWidth(2);
            dc.drawCircle(x, y, r);
            dc.setPenWidth(1);
        }
    }
}

// GPS = zatwierdź, UP/DOWN = odśwież, BACK = wyjście (domyślne zachowanie).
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
}
