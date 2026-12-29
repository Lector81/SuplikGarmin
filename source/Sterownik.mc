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

    // Pozycja z ekranu wyboru rolety albo ściemniacza.
    function wybrano(ktore as Number) as Void {
        zrob(model.rodzaj == RODZAJ_SCIEMNIACZ ? model.wybranoJasnosc(ktore) : model.wybranoRolete(ktore));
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
        var tekst = null;
        var swiatlo = model.rodzaj == RODZAJ_SWIATLO || model.rodzaj == RODZAJ_SCIEMNIACZ;
        if (dane instanceof Dictionary) {
            var c = dane["connected"];
            // Czujnik bramy: "hi" = true oznacza, że jest zamknięta.
            var o = dane[swiatlo ? "on" : "hi"];
            var s = dane[model.rodzaj == RODZAJ_SCIEMNIACZ ? "brightness" : "shut"];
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
            tekst = opisPomiaru(dane["temperature"], dane["humidity"]);
        }
        if (kod == 200) {
            _czasOdczytu = System.getTimer();
        }
        zrob(model.poOdczycie(kod, polaczony, wlaczony, polozenie, tekst));
    }

    // Bez pomiaru serwer podaje temperaturę poniżej -270 albo wilgotność poniżej zera.
    private function opisPomiaru(t, w) as String {
        var wynik = "";
        if ((t instanceof Number || t instanceof Float || t instanceof Double) && t > -270) {
            var liczba = t.toFloat().format("%.1f");
            var kropka = liczba.find(".");
            if (kropka != null) {
                liczba = (liczba.substring(0, kropka) as String) + "," + (liczba.substring(kropka + 1, liczba.length()) as String);
            }
            wynik = liczba + "°C";
        }
        if ((w instanceof Number || w instanceof Float || w instanceof Double) && w >= 0) {
            wynik = wynik + (wynik.equals("") ? "" : " ") + w.toFloat().format("%.0f") + "%";
        }
        return wynik;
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
            _timer.start(method(:poCzekaniu), model.rodzaj == RODZAJ_SWIATLO || model.rodzaj == RODZAJ_SCIEMNIACZ ? 1500 : 3000, false);
        } else if (co == ROB_PYTAJ) {
            // Zaznaczone jest "Nie". Żeby ruszyć bramę, trzeba przejść na "Tak" i zatwierdzić.
            // Przy szybkim potwierdzaniu (ustawienie w telefonie) od razu zaznaczone jest "Tak".
            var pytanie = new ListaView(nazwa, model.opisPytania(), ["Nie", "Tak"]);
            pytanie.wybrany = Konto.szybko() ? 1 : 0;
            WatchUi.pushView(pytanie, new PytanieDelegate(pytanie, self), WatchUi.SLIDE_IMMEDIATE);
        } else if (co == ROB_WYBIERZ) {
            var pozycje = ["Otwórz", "Stop", "Zamknij"] as Array<String>;
            var opis = model.opisStanu();
            if (model.rodzaj == RODZAJ_SCIEMNIACZ) {
                pozycje = [model.stan ? "Wyłącz" : "Włącz", "25%", "50%", "75%", "100%"] as Array<String>;
                opis = "Jasność";
            }
            var wybor = new ListaView(nazwa, opis, pozycje);
            wybor.wybrany = model.rodzaj == RODZAJ_SCIEMNIACZ ? 0 : 1;
            WatchUi.pushView(wybor, new WyborDelegate(wybor, self), WatchUi.SLIDE_IMMEDIATE);
        } else if (co != ROB_NIC) {
            _timer.stop();
            var rozkaz = { "action" => akcja(co) } as Dictionary;
            if (co == ROB_JASNOSC) {
                rozkaz["brightness"] = model.jasnosc;
            }
            _klient.wykonaj(rozkaz, method(:poRozkazie));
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
        if (co == ROB_JASNOSC) {
            return "SET_RGBW_PARAMETERS";
        }
        return "STOP";
    }
}
