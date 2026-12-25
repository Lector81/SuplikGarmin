# Suplik – Supla na zegarku

Nieoficjalna, hobbystyczna i darmowa aplikacja na zegarki Garmin do sterowania domem przez SUPLA.

**Stan:** lista kanałów (światła, bramy, furtki, rolety) działa na zegarku.

Pierwszy zegarek: Garmin Instinct 2X Solar.

## Przyciski

| Ekran | GPS | UP / DOWN | BACK |
|---|---|---|---|
| Lista kanałów | wejdź w kanał | przewiń | wyjście |
| Światło | włącz lub wyłącz | odśwież stan | lista |
| Brama, furtka | pokaż pytanie | odśwież stan | lista |
| Pytanie „Otworzyć?” | zatwierdź zaznaczone (na początku „Nie”) | zmień Nie/Tak | anuluj |
| Roleta | wybór: otwórz, stop, zamknij | odśwież stan | lista |

Rozkaz dla bramy to jeden impuls, jak z pilota: może ją otworzyć, zamknąć albo zatrzymać.
„Otworzyć?” widać, gdy czujnik podaje, że brama jest zamknięta. W innym razie pytanie brzmi „Ruszyć?”,
bo bez działającego czujnika nie wiadomo, w którą stronę pojedzie.

## Jak zbudować (Windows)

1. Zainstaluj [Temurin JDK 21](https://adoptium.net) i [Garmin SDK Manager](https://developer.garmin.com/connect-iq/sdk/).
   W SDK Managerze zaloguj się swoim kontem Garmin, pobierz najnowsze SDK, a w zakładce *Devices* model Instinct 2X Solar.
2. W SUPLA Cloud utwórz osobisty token dostępu (*Moje konto → Integracje → Osobiste tokeny dostępu*)
   tylko z prawami `channels_r` (odczyt kanałów) i `channels_ea` (wykonywanie akcji na kanałach).
3. Uruchom `Zbuduj.bat`. Zapyta o token, pokaże listę Twoich kanałów z SUPLA (tylko odczyt), a Ty wybierzesz
   najwyżej 10 i ich kolejność. Potem zbuduje `wynik/Suplik.prg`.
4. Podłącz zegarek kablem USB i skopiuj ten plik do folderu `GARMIN\APPS`.

`Zbuduj.bat --proba` sprawdza samą kompilację, bez tokenu.

## Wersja do sklepu Garmin

`Zbuduj-do-sklepu.bat` tworzy plik `.iq` bez tokenu i bez kanałów. Każdy użytkownik wpisuje je w telefonie,
w ustawieniach aplikacji. Instrukcja, opis i grafiki są w folderze `sklep`.

## Bezpieczeństwo

- Token wpisujesz sam, na swoim komputerze. Nie trafia do projektu ani na ekran, ale **jest zapisany w gotowym
  `Suplik.prg`**. Nie wysyłaj nikomu tego pliku.
- Token SUPLA nie wygasa. Działa na wszystkie kanały konta, nie tylko na te wybrane. Po zgubieniu zegarka usuń go w SUPLA Cloud.
- Klucz podpisu powstaje w folderze domowym `SuplikGarmin-klucz`, poza projektem.
- Aplikacja nigdy sama nie ponawia rozkazu. Po niepewnej odpowiedzi tylko odczytuje stan.

## Dla programisty

- `source/Model.mc` – logika kanału, `Klient.mc` – sieć, `Sterownik.mc` – łączy je z ekranami `ListaView.mc` i `KanalView.mc`.
- `wersja-wlasna` i `wersja-sklep` – pliki dokładane przez `Buduj.java`: skąd aplikacja bierze token i kanały.
- `Kanaly.mc` z wybranymi kanałami tworzy `Buduj.java` w katalogu tymczasowym.
- Bramy: `OPEN_CLOSE`, a nie `OPEN`, bo `OPEN` i `CLOSE` serwer SUPLA sam ponawia (domyślnie 5 razy co minutę).
- Bramy rolowane (funkcja 950) są pominięte: miałyby sterowanie rolety, bez pytania.
- Garmin nie ma metody PATCH, której SUPLA używa do akcji. Wysyłamy POST z nagłówkiem
  `X-HTTP-Method-Override: PATCH`, który serwer (Symfony) traktuje jak PATCH.
- Zegarek używa API `v2.1.0`, bo jego odpowiedź to samo `{connected, enabled, on, …}`.
- Domyślny limit SUPLA w kodzie serwera: 1000 zapytań na godzinę na użytkownika. Publiczne serwery mogą mieć inny.
- Testy: `npm install && npm test` (składnia i logika) oraz `sh testy/buduj.sh` (narzędzie budujące, udawany kompilator).
