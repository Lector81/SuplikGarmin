import Toybox.Lang;

// Cała logika jednego kanału bez ekranu i sieci. Ten plik jest sprawdzany w testy/model.test.js,
// dlatego używa tylko prostych konstrukcji języka.

enum {
    FAZA_WOLNA = 0,
    FAZA_ODCZYT = 1,
    FAZA_ROZKAZ = 2,
    FAZA_CZEKANIE = 3
}

// Te same numery wpisuje narzedzia/Buduj.java.
enum {
    RODZAJ_SWIATLO = 0,
    RODZAJ_BRAMA = 1,
    RODZAJ_FURTKA = 2,
    RODZAJ_ROLETA = 3,
    RODZAJ_SCIEMNIACZ = 4,
    RODZAJ_POMIAR = 5,
    RODZAJ_CZUJNIK = 6,
    RODZAJ_GRUPA_SWIATEL = 7,
    RODZAJ_GRUPA_ROLET = 8,
    RODZAJ_SCENA = 9
}

enum {
    ROB_NIC = 0,
    ROB_ODCZYT = 1,
    ROB_WLACZ = 2,
    ROB_WYLACZ = 3,
    ROB_CZEKAJ = 4,
    ROB_PYTAJ = 5,
    ROB_WYBIERZ = 6,
    ROB_IMPULS_BRAMY = 7,
    ROB_OTWORZ_FURTKE = 8,
    ROB_ODSLON = 9,
    ROB_STOP = 10,
    ROB_ZASLON = 11,
    ROB_JASNOSC = 12,
    ROB_URUCHOM = 13,
    ROB_PRZERWIJ = 14
}

// Każda metoda zwraca, co ma teraz zrobić reszta aplikacji (ROB_...).
// Rozkazy zwracają WYŁĄCZNIE metody wywołane przyciskiem:
//   nacisnietoStart() - światło, potwierdzono() - brama, furtka i scena,
//   wybranoRolete() - roleta i grupa rolet, wybranoJasnosc() - ściemniacz, wybranoGrupe() - grupa świateł. Pomiary i czujniki nie wysyłają żadnych rozkazów.
// Odpowiedź serwera, błąd ani upływ czasu nigdy nie powodują wysłania rozkazu.
class Model {
    var rodzaj as Number = 0;
    var faza as Number = 0;
    // Światło, ściemniacz i grupa świateł: czy włączone. Scena: czy trwa. Brama, furtka, czujnik: czy zamknięte (null, gdy nie wiadomo).
    var stan as Boolean or Null = null;
    // Roleta: ile procent zamknięcia. Ściemniacz: ile procent jasności.
    var pozycja as Number or Null = null;
    // Pomiar albo stan grupy gotowy do pokazania, np. "21,5°C" albo "Włączone 2/5".
    var pomiar as String = "";
    // Jasność do wysłania przy ROB_JASNOSC.
    var jasnosc as Number = 0;
    var odczytany as Boolean = false;
    var komunikat as String = "";
    private var _cel as Boolean or Null = null;
    private var _celJasnosc as Number or Null = null;
    private var _przed as Number or Null = null;
    private var _odczyty as Number = 0;
    private var _pytaj as Boolean = false;
    private var _wynik as String = "";

    function initialize(ktoryRodzaj as Number) {
        rodzaj = ktoryRodzaj;
    }

    function odswiez() as Number {
        if (faza != FAZA_WOLNA) {
            return ROB_NIC;
        }
        _cel = null;
        _celJasnosc = null;
        _pytaj = false;
        _wynik = "";
        faza = FAZA_ODCZYT;
        return ROB_ODCZYT;
    }

    // swiezy: czy ostatni udany odczyt był przed chwilą.
    function nacisnietoStart(swiezy as Boolean) as Number {
        if (czyRoleta()) {
            // STOP musi być dostępny także wtedy, gdy trwa odczyt położenia.
            return faza == FAZA_ROZKAZ ? ROB_NIC : ROB_WYBIERZ;
        }
        if (faza != FAZA_WOLNA) {
            return ROB_NIC;
        }
        if (czyPytanie()) {
            // Pytanie zawsze opiera się na świeżym stanie.
            if (odczytany && swiezy) {
                return ROB_PYTAJ;
            }
            odswiez();
            _pytaj = true;
            return ROB_ODCZYT;
        }
        if (rodzaj == RODZAJ_GRUPA_SWIATEL) {
            return ROB_WYBIERZ;
        }
        // Gdy nie wiadomo, co się dzieje z lampą, przycisk tylko odczytuje stan. Pomiary i czujniki zawsze.
        if (stan == null || rodzaj == RODZAJ_POMIAR || rodzaj == RODZAJ_CZUJNIK) {
            return odswiez();
        }
        if (rodzaj == RODZAJ_SCIEMNIACZ) {
            return ROB_WYBIERZ;
        }
        _cel = !stan;
        rozkaz();
        return _cel ? ROB_WLACZ : ROB_WYLACZ;
    }

    // Użytkownik wybrał "Tak" na osobnym ekranie z pytaniem.
    function potwierdzono(swiezy as Boolean) as Number {
        if (!czyPytanie()) {
            return ROB_NIC;
        }
        if (faza != FAZA_WOLNA || !odczytany) {
            return ROB_NIC;
        }
        if (!swiezy) {
            komunikat = "Za późno, ponów";
            return ROB_NIC;
        }
        rozkaz();
        if (rodzaj == RODZAJ_SCENA) {
            return stan ? ROB_PRZERWIJ : ROB_URUCHOM;
        }
        return rodzaj == RODZAJ_BRAMA ? ROB_IMPULS_BRAMY : ROB_OTWORZ_FURTKE;
    }

    // 0 = otwórz, 1 = stop, 2 = zamknij (kolejność z ekranu wyboru).
    function wybranoRolete(ktore as Number) as Number {
        if (!czyRoleta() || faza == FAZA_ROZKAZ) {
            return ROB_NIC;
        }
        if (ktore < 0 || ktore > 2) {
            return ROB_NIC;
        }
        rozkaz();
        if (ktore == 0) {
            return ROB_ODSLON;
        }
        return ktore == 1 ? ROB_STOP : ROB_ZASLON;
    }

    // 0 = włącz albo wyłącz, 1-4 = 25, 50, 75, 100% (kolejność z ekranu wyboru).
    function wybranoJasnosc(ktore as Number) as Number {
        if (rodzaj != RODZAJ_SCIEMNIACZ || faza != FAZA_WOLNA || stan == null) {
            return ROB_NIC;
        }
        if (ktore < 0 || ktore > 4) {
            return ROB_NIC;
        }
        rozkaz();
        if (ktore == 0) {
            _cel = !stan;
            return _cel ? ROB_WLACZ : ROB_WYLACZ;
        }
        _cel = null;
        jasnosc = ktore * 25;
        _celJasnosc = jasnosc;
        _przed = pozycja;
        return ROB_JASNOSC;
    }

    // 0 = włącz wszystkie, 1 = wyłącz wszystkie (kolejność z ekranu wyboru).
    function wybranoGrupe(ktore as Number) as Number {
        if (rodzaj != RODZAJ_GRUPA_SWIATEL || faza != FAZA_WOLNA) {
            return ROB_NIC;
        }
        if (ktore < 0 || ktore > 1) {
            return ROB_NIC;
        }
        rozkaz();
        return ktore == 0 ? ROB_WLACZ : ROB_WYLACZ;
    }

    private function czyRoleta() as Boolean {
        return rodzaj == RODZAJ_ROLETA || rodzaj == RODZAJ_GRUPA_ROLET;
    }

    // Rodzaje, które przed rozkazem zawsze pytają na osobnym ekranie.
    private function czyPytanie() as Boolean {
        return rodzaj == RODZAJ_BRAMA || rodzaj == RODZAJ_FURTKA || rodzaj == RODZAJ_SCENA;
    }

    private function czySwiatlo() as Boolean {
        return rodzaj == RODZAJ_SWIATLO || rodzaj == RODZAJ_SCIEMNIACZ;
    }

    private function rozkaz() as Void {
        _celJasnosc = null;
        _odczyty = 0;
        _pytaj = false;
        _wynik = "";
        komunikat = "";
        faza = FAZA_ROZKAZ;
    }

    private function zapomnij() as Void {
        stan = null;
        pozycja = null;
        pomiar = "";
        odczytany = false;
        _cel = null;
        _celJasnosc = null;
        _pytaj = false;
        _wynik = "";
    }

    function poRozkazie(kod as Number) as Number {
        if (faza != FAZA_ROZKAZ) {
            return ROB_NIC;
        }
        if ((kod >= 300 && kod < 500) || kod == -104) {
            // Pewna odmowa: rozkaz nie został wykonany.
            zapomnij();
            komunikat = opisBledu(kod);
            faza = FAZA_WOLNA;
            return ROB_NIC;
        }
        // Przyjęty albo nie wiadomo (zgubiona odpowiedź, awaria serwera): sprawdzamy stan,
        // ale nie wysyłamy rozkazu drugi raz.
        if (!czySwiatlo()) {
            _wynik = (kod >= 200 && kod < 300) ? "Wysłano" : "Nie potwierdzono";
        }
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

    // wlaczony: światło - czy włączone, brama i furtka - czy zamknięta (null = brak czujnika).
    // polozenie: roleta - procent zamknięcia, ściemniacz - jasność (null = nieznane).
    // tekst: pomiar gotowy do pokazania (null = brak).
    function poOdczycie(kod as Number, polaczony as Boolean, wlaczony as Boolean or Null, polozenie as Number or Null, tekst as String or Null) as Number {
        if (faza != FAZA_ODCZYT) {
            return ROB_NIC;
        }
        faza = FAZA_WOLNA;
        if (kod != 200) {
            zapomnij();
            komunikat = opisBledu(kod);
            return ROB_NIC;
        }
        if (!polaczony) {
            zapomnij();
            komunikat = "Offline";
            return ROB_NIC;
        }
        if (wlaczony == null && (czySwiatlo() || rodzaj == RODZAJ_CZUJNIK || rodzaj == RODZAJ_SCENA)) {
            zapomnij();
            komunikat = "Nieznany stan";
            return ROB_NIC;
        }
        var poprzednia = pozycja;
        stan = wlaczony;
        pozycja = polozenie;
        pomiar = tekst == null ? "" : tekst;
        odczytany = true;
        komunikat = _wynik;
        if (_pytaj) {
            _pytaj = false;
            return ROB_PYTAJ;
        }
        if (czyRoleta() && !_wynik.equals("")) {
            // Śledzimy ruch rolety, aż stanie (najwyżej 10 odczytów).
            _odczyty = _odczyty + 1;
            if (_odczyty < 3 || (_odczyty < 10 && pozycja != poprzednia)) {
                faza = FAZA_CZEKANIE;
                return ROB_CZEKAJ;
            }
            _wynik = "";
            komunikat = "";
        }
        if (_cel != null && stan != _cel) {
            _odczyty = _odczyty + 1;
            if (_odczyty < 3) {
                faza = FAZA_CZEKANIE;
                return ROB_CZEKAJ;
            }
            komunikat = "Bez zmiany";
        }
        if (_celJasnosc != null && pozycja != _celJasnosc) {
            // Ściemniacz dochodzi do nowej jasności stopniowo.
            _odczyty = _odczyty + 1;
            if (_odczyty < 4) {
                faza = FAZA_CZEKANIE;
                return ROB_CZEKAJ;
            }
            if (pozycja == _przed) {
                komunikat = "Bez zmiany";
            }
        }
        _celJasnosc = null;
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

    // Na kolorowym ekranie taki komunikat jest czerwony.
    function czyBlad() as Boolean {
        return !komunikat.equals("") && !komunikat.equals("Wysłano");
    }

    function opisStanu() as String {
        if (faza == FAZA_ROZKAZ || (faza == FAZA_CZEKANIE && czySwiatlo())) {
            return "Wysyłam...";
        }
        if (!odczytany) {
            return faza == FAZA_WOLNA ? "?" : "Sprawdzam...";
        }
        if (rodzaj == RODZAJ_SWIATLO) {
            return stan ? "Włączone" : "Wyłączone";
        }
        if (rodzaj == RODZAJ_SCIEMNIACZ) {
            if (!stan) {
                return "Wyłączony";
            }
            return pozycja == null ? "Włączony" : "Jasność " + pozycja + "%";
        }
        if (rodzaj == RODZAJ_SCENA) {
            return stan ? "Trwa" : "Gotowa";
        }
        if (rodzaj == RODZAJ_POMIAR || rodzaj == RODZAJ_GRUPA_SWIATEL || rodzaj == RODZAJ_GRUPA_ROLET) {
            return pomiar.equals("") ? "Brak odczytu" : pomiar;
        }
        if (rodzaj == RODZAJ_CZUJNIK) {
            return stan ? "Zamknięte" : "Otwarte";
        }
        if (rodzaj == RODZAJ_ROLETA) {
            if (pozycja == null) {
                return "Gotowa";
            }
            if (pozycja == 0) {
                return "Otwarta";
            }
            return pozycja == 100 ? "Zamknięta" : "Zamkn. " + pozycja + "%";
        }
        if (stan == null) {
            return "Gotowa";
        }
        return stan ? "Zamknięta" : "Otwarta";
    }

    // Co zrobi zatwierdzenie. Nazwę przycisku dodaje ekran.
    function opisPrzycisku() as String {
        if (czyRoleta()) {
            return faza == FAZA_ROZKAZ ? "" : "steruj";
        }
        if (faza != FAZA_WOLNA) {
            return "";
        }
        if (rodzaj == RODZAJ_GRUPA_SWIATEL) {
            return "steruj";
        }
        if (!odczytany) {
            return "sprawdź";
        }
        if (rodzaj == RODZAJ_SWIATLO) {
            return stan ? "wyłącz" : "włącz";
        }
        if (rodzaj == RODZAJ_SCIEMNIACZ) {
            return "steruj";
        }
        if (rodzaj == RODZAJ_POMIAR || rodzaj == RODZAJ_CZUJNIK) {
            return "odśwież";
        }
        if (rodzaj == RODZAJ_SCENA) {
            return stan ? "przerwij" : "uruchom";
        }
        return opisPytania().equals("Otworzyć?") ? "otwórz" : "rusz";
    }

    // Impuls bramy działa jak pilot: raz otwiera, raz zamyka. "Otworzyć?" pokazujemy,
    // gdy czujnik mówi, że jest zamknięta. Furtkę można tylko otworzyć.
    function opisPytania() as String {
        if (rodzaj == RODZAJ_SCENA) {
            return stan ? "Przerwać?" : "Uruchomić?";
        }
        if (rodzaj == RODZAJ_BRAMA && (stan == null || !stan)) {
            return "Ruszyć?";
        }
        return "Otworzyć?";
    }
}
