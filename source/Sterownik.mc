import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Łączy model jednego kanału z siecią i ekranem. Każde wejście w kanał tworzy nowy sterownik.
class Sterownik {
    var model as Model;
    var nazwa as String;
    private var _klient as Klient;
    private var _timer as Timer.Timer;
    private var _czasOdczytu as Number = 0;
    private var _zamkniety as Boolean = false;

    function initialize(numer as Number, rodzaj as Number, nazwaKanalu as String) {
        nazwa = nazwaKanalu;
        model = new Model(rodzaj);
        _klient = new Klient(numer);
        _timer = new Timer.Timer();
    }

    function odswiez() as Void {
        zrob(model.odswiez());
    }

    function start() as Void {
        zrob(model.nacisnietoStart(swiezszyNiz(10000)));
    }

    function potwierdzono() as Void {
        zrob(model.potwierdzono(swiezszyNiz(30000)));
    }

    function wybranoRolete(ktore as Number) as Void {
        zrob(model.wybranoRolete(ktore));
    }

    // Wyjście z ekranu kanału: spóźnione odpowiedzi nie mogą już nic pokazać ani zrobić.
    function zamknij() as Void {
        _zamkniety = true;
        _timer.stop();
    }

    private function swiezszyNiz(ms as Number) as Boolean {
        var wiek = System.getTimer() - _czasOdczytu;
        return model.odczytany && wiek >= 0 && wiek < ms;
    }

    function poOdczycie(kod as Number, dane as Dictionary or String or Null) as Void {
        if (_zamkniety) {
            return;
        }
        var polaczony = false;
        var wlaczony = null;
        var polozenie = null;
        if (dane instanceof Dictionary) {
            var c = dane["connected"];
            // Czujnik bramy: "hi" = true oznacza, że jest zamknięta.
            var o = dane[model.rodzaj == RODZAJ_SWIATLO ? "on" : "hi"];
            var s = dane["shut"];
            if (c instanceof Boolean) {
                polaczony = c;
            }
            if (o instanceof Boolean) {
                wlaczony = o;
            }
            // Przed kalibracją serwer podaje 0, choć położenia nie zna.
            if (s instanceof Number && dane["notCalibrated"] != true) {
                polozenie = s;
            }
        }
        if (kod == 200) {
            _czasOdczytu = System.getTimer();
        }
        zrob(model.poOdczycie(kod, polaczony, wlaczony, polozenie));
    }

    function poRozkazie(kod as Number, dane as Dictionary or String or Null) as Void {
        if (!_zamkniety) {
            zrob(model.poRozkazie(kod));
        }
    }

    function poCzekaniu() as Void {
        if (!_zamkniety) {
            zrob(model.poCzekaniu());
        }
    }

    private function zrob(co as Number) as Void {
        if (co == ROB_ODCZYT) {
            _klient.czytaj(method(:poOdczycie));
        } else if (co == ROB_CZEKAJ) {
            _timer.start(method(:poCzekaniu), model.rodzaj == RODZAJ_SWIATLO ? 1500 : 3000, false);
        } else if (co == ROB_PYTAJ) {
            // Zaznaczone jest "Nie". Żeby ruszyć bramę, trzeba przejść na "Tak" i nacisnąć GPS.
            var pytanie = new ListaView(nazwa, model.opisPytania(), ["Nie", "Tak"]);
            WatchUi.pushView(pytanie, new PytanieDelegate(pytanie, self), WatchUi.SLIDE_IMMEDIATE);
        } else if (co == ROB_WYBIERZ) {
            var wybor = new ListaView(nazwa, model.opisStanu(), ["Otwórz", "Stop", "Zamknij"]);
            wybor.wybrany = 1;
            WatchUi.pushView(wybor, new RoletaDelegate(wybor, self), WatchUi.SLIDE_IMMEDIATE);
        } else if (co != ROB_NIC) {
            _timer.stop();
            _klient.wykonaj(akcja(co), method(:poRozkazie));
        }
        WatchUi.requestUpdate();
    }

    private function akcja(co as Number) as String {
        if (co == ROB_WLACZ) {
            return "TURN_ON";
        }
        if (co == ROB_WYLACZ) {
            return "TURN_OFF";
        }
        if (co == ROB_IMPULS_BRAMY) {
            // Celowo nie "OPEN": przy bramie serwer SUPLA sam ponawia OPEN i CLOSE
            // (domyślnie 5 razy co minutę). OPEN_CLOSE to jeden impuls, jak z pilota.
            return "OPEN_CLOSE";
        }
        if (co == ROB_OTWORZ_FURTKE) {
            return "OPEN";
        }
        if (co == ROB_ODSLON) {
            return "REVEAL";
        }
        if (co == ROB_ZASLON) {
            return "SHUT";
        }
        return "STOP";
    }
}
