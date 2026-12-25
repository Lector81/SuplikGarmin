import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Wspólna obsługa zatwierdzania. Zegarek bez dotyku: przycisk GPS/START (onSelect).
// Zegarek dotykowy: onSelect oznacza też dotknięcie w dowolnym miejscu, dlatego oddajemy je
// do onTap (miejsce dotknięcia) i onKey (prawdziwy przycisk).
class ZatwierdzDelegate extends WatchUi.BehaviorDelegate {
    private var _dotyk as Boolean;

    function initialize() {
        BehaviorDelegate.initialize();
        _dotyk = System.getDeviceSettings().isTouchScreen;
    }

    function zatwierdz() as Void {
    }

    function dotknieto(y as Number) as Void {
        zatwierdz();
    }

    function onSelect() as Boolean {
        if (_dotyk) {
            return false;
        }
        zatwierdz();
        return true;
    }

    function onKey(zdarzenie as WatchUi.KeyEvent) as Boolean {
        var k = zdarzenie.getKey();
        if (_dotyk && (k == WatchUi.KEY_ENTER || k == WatchUi.KEY_START)) {
            zatwierdz();
            return true;
        }
        return false;
    }

    function onTap(zdarzenie as WatchUi.ClickEvent) as Boolean {
        if (!_dotyk) {
            return false;
        }
        dotknieto(zdarzenie.getCoordinates()[1]);
        return true;
    }
}
