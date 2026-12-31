import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

// Wersja do sklepu: token i numery kanałów użytkownik wpisuje w telefonie, w ustawieniach aplikacji.
// Tokenu nie wolno nigdzie wypisywać (System.println).
module Konto {
    var start as StartView or Null = null;

    function ustawienie(nazwa as String) as String {
        var w = Application.Properties.getValue(nazwa);
        return w instanceof String ? w : "";
    }

    function token() as String {
        return (new Parser()).pelnyToken(ustawienie("Token"));
    }

    function serwer() as String {
        var s = (new Parser()).serwer(token());
        return s == null ? "" : s;
    }

    // Pytanie o bramę, furtkę i scenę: czy od razu zaznaczone jest "Tak".
    function szybko() as Boolean {
        var w = Application.Properties.getValue("Szybko");
        return w instanceof Boolean ? w : false;
    }

    // Zmienia się, gdy użytkownik zmieni token albo kanały. Liczba na początku: po zmianie
    // sposobu nadawania nazw zwiększ ją, a zegarek po aktualizacji pobierze kanały od nowa.
    function podpis() as Number {
        return ("3|" + token() + "|" + ustawienie("Kanaly")).hashCode();
    }

    function pierwszyEkran() {
        var kanaly = Application.Storage.getValue("kanaly");
        if (kanaly instanceof Array && kanaly.size() > 0 && podpis() == Application.Storage.getValue("podpis")) {
            return Ekrany.lista(kanaly);
        }
        var widok = new StartView();
        start = widok;
        return [widok, new StartDelegate(widok)];
    }

    function zmianaUstawien() as Void {
        var s = start;
        if (s != null) {
            s.odNowa();
        }
    }
}
