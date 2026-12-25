import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Moduł Konto (token, kanały, pierwszy ekran) pochodzi z folderu wersja-wlasna albo wersja-sklep.
// Dokłada go narzedzia/Buduj.java.
class SuplikApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        var ekran = Konto.pierwszyEkran();
        return [ekran[0], ekran[1]];
    }

    function onSettingsChanged() as Void {
        Konto.zmianaUstawien();
    }
}

module Ekrany {
    // Każdy kanał to [numer w SUPLA, rodzaj, nazwa].
    function lista(kanaly as Array) {
        var nazwy = [] as Array<String>;
        for (var i = 0; i < kanaly.size(); i++) {
            nazwy.add((kanaly[i] as Array)[2] as String);
        }
        var widok = new ListaView("Suplik", "", nazwy);
        return [widok, new KanalyDelegate(widok, kanaly)];
    }
}
