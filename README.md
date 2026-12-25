# Suplik – Supla na zegarku

Nieoficjalna, hobbystyczna i darmowa aplikacja na zegarki Garmin do sterowania domem przez SUPLA.

**Stan: pierwsza próba działa na zegarku.** Jedna lampa: podgląd stanu oraz włączanie i wyłączanie.

Pierwszy zegarek: Garmin Instinct 2X Solar.

## Przyciski

| Przycisk | Działanie |
|---|---|
| GPS | włącz lub wyłącz (to, co jest napisane na ekranie) |
| UP / DOWN | odśwież stan |
| BACK | wyjście |

## Jak zbudować (Windows)

1. Zainstaluj [Temurin JDK 21](https://adoptium.net) i [Garmin SDK Manager](https://developer.garmin.com/connect-iq/sdk/).
   W SDK Managerze zaloguj się swoim kontem Garmin, pobierz najnowsze SDK, a w zakładce *Devices* model Instinct 2X Solar.
2. W SUPLA Cloud utwórz osobisty token dostępu (*Moje konto → Integracje → Osobiste tokeny dostępu*)
   tylko z prawami `channels_r` (odczyt kanałów) i `channels_ea` (wykonywanie akcji na kanałach).
   Numer kanału lampy widać w adresie strony tego kanału.
3. Uruchom `Zbuduj.bat`. Zapyta o numer kanału i token, sprawdzi je w SUPLA (tylko odczyt) i zbuduje `wynik/Suplik.prg`.
4. Podłącz zegarek kablem USB i skopiuj ten plik do folderu `GARMIN\APPS`.

`Zbuduj.bat --proba` sprawdza samą kompilację, bez tokenu.

## Bezpieczeństwo

- Token wpisujesz sam, na swoim komputerze. Nie trafia do projektu ani na ekran, ale **jest zapisany w gotowym
  `Suplik.prg`**. Nie wysyłaj nikomu tego pliku.
- Token SUPLA nie wygasa. Działa na wszystkie kanały konta, nie tylko na jedną lampę. Po zgubieniu zegarka usuń go w SUPLA Cloud.
- Klucz podpisu powstaje w folderze domowym `SuplikGarmin-klucz`, poza projektem.
- Aplikacja nigdy sama nie ponawia rozkazu. Po niepewnej odpowiedzi tylko odczytuje stan.

## Dla programisty

- `source/Model.mc` – logika, `Klient.mc` – sieć, `Sterownik.mc` – łączy je z ekranem `KanalView.mc`.
- Garmin nie ma metody PATCH, której SUPLA używa do akcji. Wysyłamy POST z nagłówkiem
  `X-HTTP-Method-Override: PATCH`, który serwer (Symfony) traktuje jak PATCH.
- Zegarek używa API `v2.1.0`, bo jego odpowiedź to samo `{connected, enabled, on, …}`.
- Domyślny limit SUPLA w kodzie serwera: 1000 zapytań na godzinę na użytkownika. Publiczne serwery mogą mieć inny.
- Testy: `npm install && npm test` (składnia i logika) oraz `sh testy/buduj.sh` (narzędzie budujące, udawany kompilator).
