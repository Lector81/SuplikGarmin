import Toybox.Lang;

// Cała logika bez ekranu i sieci. Ten plik jest sprawdzany w testy/model.test.js,
// dlatego używa tylko prostych konstrukcji języka.

enum {
    FAZA_WOLNA = 0,
    FAZA_ODCZYT = 1,
    FAZA_ROZKAZ = 2,
    FAZA_CZEKANIE = 3
}

enum {
    ROB_NIC = 0,
    ROB_ODCZYT = 1,
    ROB_WLACZ = 2,
    ROB_WYLACZ = 3,
    ROB_CZEKAJ = 4
}

// Każda metoda zwraca, co ma teraz zrobić reszta aplikacji (ROB_...).
// ROB_WLACZ i ROB_WYLACZ zwraca WYŁĄCZNIE nacisnietoStart(). Odpowiedź serwera,
// błąd ani upływ czasu nigdy nie powodują wysłania rozkazu.
class Model {
    var faza as Number = 0;
    var stan as Boolean or Null = null;
    var komunikat as String = "";
    private var _cel as Boolean or Null = null;
    private var _odczyty as Number = 0;

    function initialize() {
    }

    function odswiez() as Number {
        if (faza != FAZA_WOLNA) {
            return ROB_NIC;
        }
        _cel = null;
        faza = FAZA_ODCZYT;
        return ROB_ODCZYT;
    }

    function nacisnietoStart() as Number {
        if (faza != FAZA_WOLNA) {
            return ROB_NIC;
        }
        // Gdy nie wiadomo, co się dzieje z lampą, przycisk tylko odczytuje stan.
        if (stan == null) {
            return odswiez();
        }
        _cel = !stan;
        _odczyty = 0;
        komunikat = "";
        faza = FAZA_ROZKAZ;
        return _cel ? ROB_WLACZ : ROB_WYLACZ;
    }

    function poRozkazie(kod as Number) as Number {
        if (faza != FAZA_ROZKAZ) {
            return ROB_NIC;
        }
        if ((kod >= 300 && kod < 500) || kod == -104) {
            // Pewna odmowa: rozkaz nie został wykonany.
            _cel = null;
            stan = null;
            komunikat = opisBledu(kod);
            faza = FAZA_WOLNA;
            return ROB_NIC;
        }
        // Przyjęty albo nie wiadomo (zgubiona odpowiedź, awaria serwera): sprawdzamy stan,
        // ale nie wysyłamy rozkazu drugi raz.
        faza = FAZA_CZEKANIE;
        return ROB_CZEKAJ;
    }

    function poCzekaniu() as Number {
        if (faza != FAZA_CZEKANIE) {
            return ROB_NIC;
        }
        faza = FAZA_ODCZYT;
        return ROB_ODCZYT;
    }

    function poOdczycie(kod as Number, polaczony as Boolean, wlaczony as Boolean or Null) as Number {
        if (faza != FAZA_ODCZYT) {
            return ROB_NIC;
        }
        faza = FAZA_WOLNA;
        if (kod != 200) {
            stan = null;
            _cel = null;
            komunikat = opisBledu(kod);
            return ROB_NIC;
        }
        if (!polaczony) {
            stan = null;
            _cel = null;
            komunikat = "Lampa offline";
            return ROB_NIC;
        }
        if (wlaczony == null) {
            stan = null;
            _cel = null;
            komunikat = "Nieznany stan";
            return ROB_NIC;
        }
        stan = wlaczony;
        komunikat = "";
        if (_cel != null && stan != _cel) {
            _odczyty = _odczyty + 1;
            if (_odczyty < 3) {
                faza = FAZA_CZEKANIE;
                return ROB_CZEKAJ;
            }
            komunikat = "Bez zmiany";
        }
        _cel = null;
        return ROB_NIC;
    }

    function opisBledu(kod as Number) as String {
        if (kod == -104) {
            return "Brak telefonu";
        }
        if (kod == 401) {
            return "Zły token";
        }
        if (kod == 403) {
            return "Brak uprawnień";
        }
        if (kod == 404) {
            return "Brak kanału";
        }
        if (kod == 429) {
            return "Za dużo zapytań";
        }
        if (kod == -300) {
            return "Brak odpowiedzi";
        }
        return "Błąd " + kod;
    }

    function opisStanu() as String {
        if (faza == FAZA_ROZKAZ || faza == FAZA_CZEKANIE) {
            return "Wysyłam...";
        }
        if (faza == FAZA_ODCZYT && stan == null) {
            return "Sprawdzam...";
        }
        if (stan == null) {
            return "?";
        }
        return stan ? "Włączona" : "Wyłączona";
    }

    function opisPrzycisku() as String {
        if (faza != FAZA_WOLNA) {
            return "";
        }
        if (stan == null) {
            return "GPS: sprawdź";
        }
        return stan ? "GPS: wyłącz" : "GPS: włącz";
    }
}
