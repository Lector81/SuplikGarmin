import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

// Łączy model z siecią i ekranem.
class Sterownik {
    var model as Model;
    private var _klient as Klient;
    private var _timer as Timer.Timer;

    function initialize() {
        model = new Model();
        _klient = new Klient();
        _timer = new Timer.Timer();
    }

    function odswiez() as Void {
        zrob(model.odswiez());
    }

    function start() as Void {
        zrob(model.nacisnietoStart());
    }

    function zatrzymaj() as Void {
        _timer.stop();
    }

    function poOdczycie(kod as Number, dane as Dictionary or String or Null) as Void {
        var polaczony = false;
        var wlaczony = null;
        if (dane instanceof Dictionary) {
            var c = dane["connected"];
            var o = dane["on"];
            if (c instanceof Boolean) {
                polaczony = c;
            }
            if (o instanceof Boolean) {
                wlaczony = o;
            }
        }
        zrob(model.poOdczycie(kod, polaczony, wlaczony));
    }

    function poRozkazie(kod as Number, dane as Dictionary or String or Null) as Void {
        zrob(model.poRozkazie(kod));
    }

    function poCzekaniu() as Void {
        zrob(model.poCzekaniu());
    }

    private function zrob(co as Number) as Void {
        if (co == ROB_ODCZYT) {
            _klient.czytaj(method(:poOdczycie));
        } else if (co == ROB_WLACZ) {
            _klient.wykonaj("TURN_ON", method(:poRozkazie));
        } else if (co == ROB_WYLACZ) {
            _klient.wykonaj("TURN_OFF", method(:poRozkazie));
        } else if (co == ROB_CZEKAJ) {
            _timer.start(method(:poCzekaniu), 1500, false);
        }
        WatchUi.requestUpdate();
    }
}
