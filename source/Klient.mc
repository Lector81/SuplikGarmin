import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

// Rozmowa z SUPLA Cloud. Tokenu nie wolno nigdzie wypisywać (System.println).
class Klient {
    private var _url as String;
    private var _token as String;

    function initialize() {
        // Wersja 2.1.0 API oddaje przy odczycie samo {connected, enabled, on, ...},
        // a nowsze także całą konfigurację kanału, zbędną w pamięci zegarka.
        _url = (WatchUi.loadResource(Rez.Strings.Serwer) as String)
            + "/api/v2.1.0/channels/"
            + (WatchUi.loadResource(Rez.Strings.Kanal) as String);
        _token = WatchUi.loadResource(Rez.Strings.Token) as String;
    }

    function czytaj(odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        Communications.makeWebRequest(_url, null, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => {
                "Authorization" => "Bearer " + _token,
                "Accept" => "application/json"
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, odbiorca);
    }

    function wykonaj(akcja as String, odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        // SUPLA wymaga PATCH, którego Garmin nie ma. Serwer (Symfony) traktuje
        // POST z tym nagłówkiem jak PATCH.
        Communications.makeWebRequest(_url, { "action" => akcja }, {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => {
                "Authorization" => "Bearer " + _token,
                "Accept" => "application/json",
                "X-HTTP-Method-Override" => "PATCH",
                "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, odbiorca);
    }
}
