import Toybox.Communications;
import Toybox.Lang;

// Rozmowa z SUPLA Cloud o jednym kanale. Tokenu nie wolno nigdzie wypisywać (System.println).
class Klient {
    private var _url as String;
    private var _urlOpisu as String;
    private var _token as String;

    function initialize(numer as Number) {
        // Wersja 2.1.0 API oddaje przy odczycie samo {connected, enabled, on, ...},
        // a nowsze także całą konfigurację kanału, zbędną w pamięci zegarka.
        _url = Konto.serwer() + "/api/v2.1.0/channels/" + numer;
        // Wersja 2.3.0 podaje nazwę i funkcję kanału, ale jeszcze bez konfiguracji.
        _urlOpisu = Konto.serwer() + "/api/v2.3.0/channels/" + numer;
        _token = Konto.token();
    }

    function czytaj(odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        pobierz(_url, odbiorca);
    }

    function opis(odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        pobierz(_urlOpisu, odbiorca);
    }

    private function pobierz(url as String, odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        Communications.makeWebRequest(url, null, {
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
