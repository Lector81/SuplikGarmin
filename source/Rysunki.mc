import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

module Rysunki {
    // Małe okienko Instincta albo null. Jego położenie podaje zegarek, nie wpisujemy go na sztywno.
    function okienko() {
        if (WatchUi has :getSubscreen) {
            return WatchUi.getSubscreen();
        }
        return null;
    }

    // Ekran dwukolorowy mają zegarki z rodziny Instinct o ściętych rogach. Pozostałe są kolorowe.
    function czyKolor() as Boolean {
        var ksztalt = System.getDeviceSettings().screenShape;
        return okienko() == null
            && (ksztalt == System.SCREEN_SHAPE_ROUND || ksztalt == System.SCREEN_SHAPE_RECTANGLE);
    }

    // pelny: kolor dla ekranów AMOLED. paleta: odpowiednik dla ekranów o 64 kolorach
    // (składowe 00, 55, AA, FF), bo inne odcienie zegarek zamieniłby po swojemu.
    function kolor(pelny as Number, paleta as Number) as Number {
        if (!czyKolor()) {
            return Graphics.COLOR_WHITE;
        }
        var u = System.getDeviceSettings();
        if (u has :requiresBurnInProtection && u.requiresBurnInProtection) {
            return pelny;
        }
        return paleta;
    }

    function zielony() as Number {
        return kolor(0x2BD453, 0x00AA55);
    }

    // Grubość linii dopasowana do wielkości ekranu.
    function grubosc(dc as Graphics.Dc) as Number {
        var g = dc.getWidth() / 88;
        return g < 2 ? 2 : g;
    }

    function akcent() as Number {
        return zielony();
    }

    function nazwaPrzycisku() as String {
        if (okienko() != null) {
            return "GPS";
        }
        return System.getDeviceSettings().isTouchScreen ? "Dotknij" : "START";
    }

    // Ile miejsca na napis o wysokości wys jest na wysokości y. Na okrągłej tarczy mniej przy brzegach.
    function miejsce(dc as Graphics.Dc, y as Number, wys as Number) as Number {
        var w = dc.getWidth();
        var margines = w / 20;
        if (System.getDeviceSettings().screenShape != System.SCREEN_SHAPE_ROUND) {
            return w - 2 * margines;
        }
        var r = w / 2;
        var d = y - dc.getHeight() / 2;
        if (d < 0) {
            d = -d;
        }
        d = d + wys / 2;
        if (d >= r) {
            return 0;
        }
        return (2 * Math.sqrt(r * r - d * d)).toNumber() - margines;
    }

    // Napis wyśrodkowany na tarczy, dopasowany do jej kształtu.
    function wiersz(dc as Graphics.Dc, y as Number, font as Graphics.FontDefinition, tekst as String) as Void {
        napis(dc, dc.getWidth() / 2, y, miejsce(dc, y, dc.getFontHeight(font)), font, tekst);
    }

    function zDuzej(s as String) as String {
        if (s.length() < 2) {
            return s;
        }
        return (s.substring(0, 1) as String).toUpper() + (s.substring(1, s.length()) as String);
    }

    // Napis wyśrodkowany, skrócony, gdy się nie mieści.
    function napis(dc as Graphics.Dc, x as Number, y as Number, szer as Number, font as Graphics.FontDefinition, tekst as String) as Void {
        var t = Graphics.fitTextToArea(tekst, font, szer, dc.getFontHeight(font), true);
        dc.drawText(x, y, font, t == null ? "" : t, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Obrazek stanu w małym okienku. r = ćwierć szerokości okienka.
    function stan(dc as Graphics.Dc, x as Number, y as Number, r as Number, model as Model) as Void {
        var s = model.stan;
        var p = model.pozycja;
        var g = grubosc(dc);
        dc.setPenWidth(g);
        if (model.rodzaj == RODZAJ_ROLETA || model.rodzaj == RODZAJ_GRUPA_ROLET) {
            if (p == null) {
                pytajnik(dc, x, y);
            } else {
                dc.setColor(kolor(0x58CCFF, 0x00AAFF), Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(x - r, y - r, r * 2, r * 2 * p / 100);
                dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
                dc.drawRectangle(x - r, y - r, r * 2, r * 2);
            }
        } else if (model.rodzaj == RODZAJ_POMIAR) {
            // Termometr.
            dc.setColor(kolor(0xFF9F2E, 0xFFAA00), Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y + r * 3 / 5, r * 2 / 5);
            dc.fillRectangle(x - r / 6, y - r, r / 3, r * 3 / 2);
        } else if (s == null) {
            pytajnik(dc, x, y);
        } else if (model.rodzaj == RODZAJ_SCENA) {
            // Trójkąt: można uruchomić. Kwadrat: trwa, można przerwać.
            dc.setColor(s ? kolor(0xFF9F2E, 0xFF5500) : zielony(), Graphics.COLOR_TRANSPARENT);
            if (s) {
                dc.fillRectangle(x - r * 3 / 4, y - r * 3 / 4, r * 3 / 2, r * 3 / 2);
            } else {
                dc.fillPolygon([[x - r * 2 / 3, y - r], [x + r, y], [x - r * 2 / 3, y + r]]);
            }
        } else if (model.rodzaj == RODZAJ_SWIATLO || model.rodzaj == RODZAJ_SCIEMNIACZ || model.rodzaj == RODZAJ_GRUPA_SWIATEL) {
            dc.setColor(s ? kolor(0xFFD23C, 0xFFAA00) : kolor(0xAAAAAA, 0xAAAAAA), Graphics.COLOR_TRANSPARENT);
            if (s) {
                dc.fillCircle(x, y, r);
            } else {
                dc.drawCircle(x, y, r);
            }
        } else if (s) {
            dc.setColor(zielony(), Graphics.COLOR_TRANSPARENT);
            // Zamknięta: kraty. Otwarta: same słupki.
            dc.drawRectangle(x - r, y - r, r * 2, r * 2);
            dc.drawLine(x - r / 3, y - r, x - r / 3, y + r);
            dc.drawLine(x + r / 3, y - r, x + r / 3, y + r);
        } else {
            dc.setColor(kolor(0xFF9F2E, 0xFF5500), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x - r, y - r, 2 * g, r * 2);
            dc.fillRectangle(x + r - 2 * g, y - r, 2 * g, r * 2);
        }
        dc.setPenWidth(1);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
    }

    function pytajnik(dc as Graphics.Dc, x as Number, y as Number) as Void {
        dc.drawText(x, y, Graphics.FONT_SMALL, "?", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}
