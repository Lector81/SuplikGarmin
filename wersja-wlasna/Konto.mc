import Toybox.Lang;
import Toybox.WatchUi;

// Wersja własna (Zbuduj.bat): token i kanały są wbudowane w plik Suplik.prg.
module Konto {
    function serwer() as String {
        return WatchUi.loadResource(Rez.Strings.Serwer) as String;
    }

    function token() as String {
        return WatchUi.loadResource(Rez.Strings.Token) as String;
    }

    function szybko() as Boolean {
        return false;
    }

    function pierwszyEkran() {
        return Ekrany.lista(Kanaly.lista());
    }

    function zmianaUstawien() as Void {
    }
}
