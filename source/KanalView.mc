import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Ekran jednego kanału: nazwa, stan i podpowiedź, co zrobi GPS.
class KanalView extends WatchUi.View {
    private var _sterownik as Sterownik;
    private var _pierwszyRaz as Boolean = true;
    private var _wysokosc as Number = 0;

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

    // Zegarki bez małego okienka: okrągłe i prostokątne. Czynność jest narysowana jak przycisk.
    private function rysujDuzyEkran(dc as Graphics.Dc, w as Number, h as Number) as Void {
        var model = _sterownik.model;
        Rysunki.stan(dc, w / 2, h * 18 / 100, h * 8 / 100, model);
        Rysunki.wiersz(dc, h * 36 / 100, Graphics.FONT_XTINY, _sterownik.nazwa);
        Rysunki.wiersz(dc, h * 51 / 100, Graphics.FONT_SMALL, model.opisStanu());
        var y = h * 73 / 100;
        var czynnosc = model.opisPrzycisku();
        if (!model.komunikat.equals("")) {
            if (model.czyBlad()) {
                dc.setColor(Rysunki.kolor(0xFF5A4F, 0xFF5555), Graphics.COLOR_TRANSPARENT);
            }
            Rysunki.wiersz(dc, y, Graphics.FONT_XTINY, model.komunikat);
        } else if (!czynnosc.equals("")) {
            var wys = dc.getFontHeight(Graphics.FONT_XTINY) * 3 / 2;
            var szer = w / 2;
            dc.setColor(Rysunki.akcent(), Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(Rysunki.grubosc(dc));
            dc.drawRoundedRectangle(w / 2 - szer / 2, y - wys / 2, szer, wys, wys / 2);
            dc.setPenWidth(1);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            Rysunki.napis(dc, w / 2, y, szer - wys / 2, Graphics.FONT_XTINY, Rysunki.zDuzej(czynnosc));
        }
    }

    // Na zegarku dotykowym działa tylko dolna część ekranu, tam gdzie jest przycisk.
    function czyPrzycisk(y as Number) as Boolean {
        return y > _wysokosc * 60 / 100;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var model = _sterownik.model;
        var w = dc.getWidth();
        var h = dc.getHeight();
        _wysokosc = h;

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var okno = Rysunki.okienko();
        if (okno == null) {
            rysujDuzyEkran(dc, w, h);
            return;
        }
        var tytulX = okno.x / 2 + 6;
        var gora = okno.y + okno.height;
        Rysunki.stan(dc, okno.x + okno.width / 2, okno.y + okno.height / 2, okno.width / 4, model);
        Rysunki.napis(dc, tytulX, gora / 2 + 6, w / 2, Graphics.FONT_XTINY, "Suplik");

        // Trzy wiersze poniżej okienka.
        var wiersz = (h - gora) / 4;
        var dol = model.komunikat;
        if (dol.equals("") && !model.opisPrzycisku().equals("")) {
            dol = "GPS: " + model.opisPrzycisku();
        }
        Rysunki.napis(dc, w / 2, gora + wiersz / 2, w - 8, Graphics.FONT_XTINY, _sterownik.nazwa);
        Rysunki.napis(dc, w / 2, gora + wiersz * 3 / 2 + 4, w - 4, Graphics.FONT_SMALL, model.opisStanu());
        Rysunki.napis(dc, w / 2, gora + wiersz * 5 / 2 + 6, w - 16, Graphics.FONT_XTINY, dol);
    }
}

// GPS = zatwierdź, UP/DOWN = odśwież, BACK = powrót do listy.
class KanalDelegate extends ZatwierdzDelegate {
    private var _widok as KanalView;
    private var _sterownik as Sterownik;

    function initialize(widok as KanalView, sterownik as Sterownik) {
        ZatwierdzDelegate.initialize();
        _widok = widok;
        _sterownik = sterownik;
    }

    function zatwierdz() as Void {
        _sterownik.start();
    }

    function dotknieto(y as Number) as Void {
        if (_widok.czyPrzycisk(y)) {
            zatwierdz();
        }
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
