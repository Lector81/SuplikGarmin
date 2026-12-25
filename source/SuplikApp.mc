import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class SuplikApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        // Listę kanałów (moduł Kanaly) tworzy Buduj.java w katalogu tymczasowym.
        // Każdy kanał to [numer w SUPLA, rodzaj, nazwa].
        var kanaly = Kanaly.lista();
        var nazwy = [] as Array<String>;
        for (var i = 0; i < kanaly.size(); i++) {
            nazwy.add((kanaly[i] as Array)[2] as String);
        }
        var lista = new ListaView("Suplik", "", nazwy);
        return [lista, new KanalyDelegate(lista, kanaly)];
    }
}
