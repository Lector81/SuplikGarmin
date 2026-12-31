import Toybox.Communications;
import Toybox.Lang;

// Rozmowa z SUPLA Cloud o jednym kanale, grupie albo scenie. Tokenu nie wolno nigdzie wypisywać (System.println).
class Klient {
    private var _url as String;
    private var _urlOpisu as String;
    private var _token as String;
    private var _parametry as Dictionary or Null = null;

    // typ: "" = kanał, "G" = grupa, "S" = scena.
    function initialize(numer as Number, typ as String) {
        _token = Konto.token();
        if (!typ.equals("")) {
            // Sceny są dopiero w nowszym API. Stan trzeba w nim zamówić osobno.
            _url = Konto.serwer() + (typ.equals("S") ? "/api/v3/scenes/" : "/api/v2.3.0/channel-groups/") + numer;
            _urlOpisu = _url;
            _parametry = { "include" => "state" };
            return;
        }
        // Wersja 2.1.0 API oddaje przy odczycie samo {connected, enabled, on, ...},
        // a nowsze także całą konfigurację kanału, zbędną w pamięci zegarka.
        _url = Konto.serwer() + "/api/v2.1.0/channels/" + numer;
        // Wersja 2.3.0 podaje nazwę i funkcję kanału, ale jeszcze bez konfiguracji.
        _urlOpisu = Konto.serwer() + "/api/v2.3.0/channels/" + numer;
    }

    function czytaj(odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        pobierz(_url, _parametry, odbiorca);
    }

    function opis(odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        pobierz(_urlOpisu, null, odbiorca);
    }

    private function pobierz(url as String, parametry as Dictionary or Null, odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        Communications.makeWebRequest(url, parametry, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :headers => {
                "Authorization" => "Bearer " + _token,
                "Accept" => "application/json"
            },
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, odbiorca);
    }

    function wykonaj(rozkaz as Dictionary, odbiorca as Method(kod as Number, dane as Dictionary or String or Null) as Void) as Void {
        // SUPLA wymaga PATCH, którego Garmin nie ma. Serwer (Symfony) traktuje
        // POST z tym nagłówkiem jak PATCH.
        Communications.makeWebRequest(_url, rozkaz, {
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
