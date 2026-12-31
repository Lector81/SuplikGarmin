import Toybox.Lang;

// Odczytuje to, co użytkownik wpisał w telefonie. Sprawdzany w testy/parser.test.js,
// dlatego używa tylko prostych konstrukcji języka.
class Parser {
    private function znak(s as String, i as Number) as String {
        return s.substring(i, i + 1) as String;
    }

    private function kodZnaku(z as String) as Number {
        return z.toCharArray()[0].toNumber();
    }

    // Separator kanałów: przecinek, średnik, nowy wiersz.
    private function koniecWpisu(z as String) as Boolean {
        return z.equals(",") || z.equals(";") || kodZnaku(z) < 32;
    }

    // Zostawia tylko zwykłe znaki, z których składa się token. Usuwa spacje, nowe wiersze
    // i niewidoczne znaki, które czasem dokleja kopiowanie.
    function bezOdstepow(s as String) as String {
        var w = "";
        for (var i = 0; i < s.length(); i++) {
            var z = s.substring(i, i + 1) as String;
            var kod = kodZnaku(z);
            if (kod > 32 && kod < 127) {
                w = w + z;
            }
        }
        return w;
    }

    // Token z ustawień: bez zbędnych znaków i z uzupełnionymi "=" na końcu. Serwer porównuje
    // cały token, a "=" łatwo zgubić przy kopiowaniu.
    function pelnyToken(wpis as String) as String {
        var t = bezOdstepow(wpis);
        while (t.length() > 0 && znak(t, t.length() - 1).equals("=")) {
            t = t.substring(0, t.length() - 1) as String;
        }
        var kropka = t.find(".");
        if (kropka == null) {
            return t;
        }
        var reszta = (t.length() - kropka - 1) % 4;
        if (reszta == 2) {
            return t + "==";
        }
        return reszta == 3 ? t + "=" : t;
    }

    // Druga część tokenu SUPLA (po kropce) to adres serwera zapisany w base64.
    // null = to nie jest token SUPLA albo serwer nie używa https.
    function serwer(token as String) as String or Null {
        var kropka = token.find(".");
        if (kropka == null || kropka == 0) {
            return null;
        }
        var znaki = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
        var adres = "";
        var bity = 0;
        var ile = 0;
        for (var i = kropka + 1; i < token.length(); i++) {
            var z = token.substring(i, i + 1) as String;
            if (z.equals("=")) {
                break;
            }
            var n = znaki.find(z);
            if (n == null) {
                return null;
            }
            bity = bity * 64 + n;
            ile = ile + 6;
            if (ile >= 8) {
                ile = ile - 8;
                var dzielnik = 1;
                for (var j = 0; j < ile; j++) {
                    dzielnik = dzielnik * 2;
                }
                var kod = bity / dzielnik;
                bity = bity % dzielnik;
                if (kod < 33 || kod > 126) {
                    return null;
                }
                adres = adres + kod.toChar().toString();
            }
        }
        while (adres.length() > 0 && znak(adres, adres.length() - 1).equals("/")) {
            adres = adres.substring(0, adres.length() - 1) as String;
        }
        if (adres.length() < 12 || !(adres.substring(0, 8) as String).equals("https://")) {
            return null;
        }
        return adres;
    }

    // Podpowiedź, co jest nie tak. Podaje tylko długość, nigdy treść tokenu.
    function opisZlegoTokenu(token as String) as String {
        var kropka = token.find(".");
        if (kropka == null) {
            return "Token bez kropki, znaków: " + token.length() + ". Skopiuj cały.";
        }
        return "Zły koniec tokenu, znaków: " + kropka + "+" + (token.length() - kropka - 1) + ". Skopiuj cały.";
    }

    // "12, 34 Brama, S5, G7 Rolety" -> [[12, "", ""], [34, "Brama", ""], [5, "", "S"], [7, "Rolety", "G"]].
    // S = scena, G = grupa. Najwyżej 10 pozycji, bez powtórzeń.
    // null = coś jest wpisane źle.
    function kanaly(tekst as String) as Array or Null {
        var wynik = [] as Array;
        var i = 0;
        var n = tekst.length();
        while (i < n) {
            if (znak(tekst, i).equals(" ") || koniecWpisu(znak(tekst, i))) {
                i = i + 1;
            } else {
                var typ = "";
                if ("SsGg".find(znak(tekst, i)) != null) {
                    typ = "Ss".find(znak(tekst, i)) != null ? "S" : "G";
                    i = i + 1;
                    while (i < n && znak(tekst, i).equals(" ")) {
                        i = i + 1;
                    }
                }
                var od = i;
                while (i < n && "0123456789".find(znak(tekst, i)) != null) {
                    i = i + 1;
                }
                if (i == od || i - od > 9) {
                    return null;
                }
                var numer = (tekst.substring(od, i) as String).toNumber();
                while (i < n && " =:-".find(znak(tekst, i)) != null) {
                    i = i + 1;
                }
                // Nazwa trwa do przecinka. Cyfra w tym miejscu to już następny kanał.
                od = i;
                if (i < n && "0123456789".find(znak(tekst, i)) == null) {
                    while (i < n && !koniecWpisu(znak(tekst, i))) {
                        i = i + 1;
                    }
                }
                var jest = false;
                for (var j = 0; j < wynik.size(); j++) {
                    var w = wynik[j] as Array;
                    if (w[0] == numer && typ.equals(w[2])) {
                        jest = true;
                    }
                }
                if (!jest && wynik.size() < 10) {
                    wynik.add([numer, tekst.substring(od, i) as String, typ]);
                }
            }
        }
        return wynik;
    }

    // Numer funkcji SUPLA -> RODZAJ_... Ta sama lista co FUNKCJE w narzedzia/Buduj.java.
    function rodzaj(funkcja as Number) as Number or Null {
        if (funkcja == 130 || funkcja == 140 || funkcja == 300) {
            return RODZAJ_SWIATLO;
        }
        if (funkcja == 20 || funkcja == 30) {
            return RODZAJ_BRAMA;
        }
        if (funkcja == 10 || funkcja == 90) {
            return RODZAJ_FURTKA;
        }
        if (funkcja == 110 || funkcja == 115 || funkcja == 900 || funkcja == 930 || funkcja == 940) {
            return RODZAJ_ROLETA;
        }
        if (funkcja == 180 || funkcja == 185 || funkcja == 200 || funkcja == 205) {
            return RODZAJ_SCIEMNIACZ;
        }
        if (funkcja == 40 || funkcja == 42 || funkcja == 45) {
            return RODZAJ_POMIAR;
        }
        if (funkcja == 50 || funkcja == 60 || funkcja == 70 || funkcja == 100 || funkcja == 120 || funkcja == 125 || funkcja == 230) {
            return RODZAJ_CZUJNIK;
        }
        return null;
    }

    // Rodzaj grupy. Grup bram i furtek celowo nie ma: jeden rozkaz ruszałby naraz kilkoma bramami.
    function rodzajGrupy(funkcja as Number) as Number or Null {
        var r = rodzaj(funkcja);
        if (r == RODZAJ_SWIATLO || r == RODZAJ_SCIEMNIACZ) {
            return RODZAJ_GRUPA_SWIATEL;
        }
        return r == RODZAJ_ROLETA ? RODZAJ_GRUPA_ROLET : null;
    }

    // Nazwa kanału, któremu nikt nie nadał nazwy w SUPLA Cloud.
    function nazwaDomyslna(funkcja as Number) as String {
        if (funkcja == 10) {
            return "Furtka";
        }
        if (funkcja == 20) {
            return "Brama";
        }
        if (funkcja == 30) {
            return "Garaż";
        }
        if (funkcja == 90) {
            return "Drzwi";
        }
        if (funkcja == 115) {
            return "Okno dachowe";
        }
        if (funkcja == 130) {
            return "Włącznik";
        }
        if (funkcja == 40) {
            return "Temperatura";
        }
        if (funkcja == 42) {
            return "Wilgotność";
        }
        if (funkcja == 45) {
            return "Temp. i wilg.";
        }
        var r = rodzaj(funkcja);
        if (r == RODZAJ_SWIATLO) {
            return "Światło";
        }
        if (r == RODZAJ_ROLETA) {
            return "Roleta";
        }
        if (r == RODZAJ_SCIEMNIACZ) {
            return "Ściemniacz";
        }
        return r == RODZAJ_CZUJNIK ? "Czujnik" : "Kanał";
    }

    // Kanały o tej samej nazwie dostają numer, żeby nie pomylić na przykład dwóch bram.
    // Każdy kanał to [numer, rodzaj, nazwa].
    function rozroznij(lista as Array) as Array {
        var wynik = [] as Array;
        for (var i = 0; i < lista.size(); i++) {
            var k = lista[i] as Array;
            var nazwa = k[2] as String;
            for (var j = 0; j < lista.size(); j++) {
                if (j != i && nazwa.equals((lista[j] as Array)[2])) {
                    nazwa = nazwa + " " + k[0];
                    break;
                }
            }
            wynik.add([k[0], k[1], nazwa]);
        }
        return wynik;
    }
}
