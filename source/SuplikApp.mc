import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class SuplikApp extends Application.AppBase {
    private var _sterownik as Sterownik or Null = null;

    function initialize() {
        AppBase.initialize();
    }

    function onStop(state as Dictionary?) as Void {
        var s = _sterownik;
        if (s != null) {
            s.zatrzymaj();
        }
    }

    function getInitialView() {
        var s = new Sterownik();
        _sterownik = s;
        return [new KanalView(s), new KanalDelegate(s)];
    }
}
