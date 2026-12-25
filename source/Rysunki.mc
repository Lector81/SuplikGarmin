import Toybox.Graphics;
import Toybox.Lang;

module Rysunki {
    // Napis wyśrodkowany, skrócony, gdy się nie mieści.
    function napis(dc as Graphics.Dc, x as Number, y as Number, szer as Number, font as Graphics.FontDefinition, tekst as String) as Void {
        var t = Graphics.fitTextToArea(tekst, font, szer, dc.getFontHeight(font), true);
        dc.drawText(x, y, font, t == null ? "" : t, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Obrazek stanu w małym okienku. r = ćwierć szerokości okienka.
    function stan(dc as Graphics.Dc, x as Number, y as Number, r as Number, model as Model) as Void {
        var s = model.stan;
        var p = model.pozycja;
        dc.setPenWidth(2);
        if (model.rodzaj == RODZAJ_ROLETA) {
            if (p == null) {
                pytajnik(dc, x, y);
            } else {
                dc.drawRectangle(x - r, y - r, r * 2, r * 2);
                dc.fillRectangle(x - r, y - r, r * 2, r * 2 * p / 100);
            }
        } else if (s == null) {
            pytajnik(dc, x, y);
        } else if (model.rodzaj == RODZAJ_SWIATLO) {
            if (s) {
                dc.fillCircle(x, y, r);
            } else {
                dc.drawCircle(x, y, r);
            }
        } else if (s) {
            // Zamknięta: kraty. Otwarta: same słupki.
            dc.drawRectangle(x - r, y - r, r * 2, r * 2);
            dc.drawLine(x - r / 3, y - r, x - r / 3, y + r);
            dc.drawLine(x + r / 3, y - r, x + r / 3, y + r);
        } else {
            dc.fillRectangle(x - r, y - r, 4, r * 2);
            dc.fillRectangle(x + r - 4, y - r, 4, r * 2);
        }
        dc.setPenWidth(1);
    }

    function pytajnik(dc as Graphics.Dc, x as Number, y as Number) as Void {
        dc.drawText(x, y, Graphics.FONT_SMALL, "?", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
