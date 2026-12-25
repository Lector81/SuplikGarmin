# Suplik Garmin – notatki z rozmowy

Stan na 25 grudnia 2026. To streszczenie ustaleń, nie dosłowny zapis rozmowy.

## Zasady współpracy

- Po polsku, prosto i zwięźle. Użytkownik (Lector81) nie jest programistą.
- „Tylko pytam” oznacza: odpowiedzieć i niczego nie zmieniać.
- Nigdy nie prosić o token, hasło ani klucz w rozmowie. Nie mogą trafić do repozytorium, dzienników ani publicznych plików.
- Niczego nie publikować w sklepie Garmin i nie zakładać kont.
- Z siostrzanego projektu Lector81/SuplaWear można brać pomysły, ikony i układ ekranów, ale nie kod.

## Cel

Nieoficjalna, darmowa aplikacja „Suplik – Supla na zegarku” na zegarki Garmin (Connect IQ, Monkey C).
Jeden wspólny kod, różnice między modelami w zasobach. Pierwszy zegarek: Instinct 2X Solar.

1. Pierwsza próba: jedna lampa, stan oraz włącz/wyłącz.
2. Gdy zadziała na zegarku: do ok. 10 wybranych kanałów, bramy, furtki, światło, rolety, temperatura.
3. Później: termostaty, ściemniacze i kolejne modele zegarków.

UP/DOWN przewija, GPS zatwierdza, BACK wraca. Brama: wybór, a potem osobne pytanie „Otworzyć?”.
Nic nie może otworzyć się jednym naciśnięciem ani samo przy ponawianiu zapytania.

## Sprawdzone fakty

- Instinct 2X Solar: 176x176, 2 kolory, API 3.4, 96 kB pamięci na aplikację.
- Położenie małego okienka podaje `WatchUi.getSubscreen()`.
- Garmin nie ma metody PATCH. Zamiast niej: POST z nagłówkiem `X-HTTP-Method-Override: PATCH`.
  Potwierdzone w kodzie serwera SUPLA i na klasie Symfony, nie na prawdziwym serwerze.
- Token osobisty nie wygasa i działa na wszystkie kanały konta. Dostęp OAuth wygasa po ok. godzinie i wymaga odświeżania.
- Domyślny limit SUPLA: 1000 zapytań na godzinę. Dany serwer może mieć inny.
- Ustawienia aplikacji nie działają przy wgraniu pliku .prg kablem.
- Pliki zegarka do kompilacji wymagają zalogowania na konto Garmin.

## Decyzje

- Token osobisty z prawami `channels_r` i `channels_ea`. Użytkownik wpisuje go sam w `Zbuduj.bat`.
- Token jest zapisany w gotowym `Suplik.prg`, więc tego pliku nie wolno nikomu wysyłać.
- Budowanie na komputerze użytkownika, nie w GitHub Actions (tam trzeba by zapisać hasło do Garmina).

## Stan

**Pierwsza próba udana (25 grudnia 2026).** Według użytkownika aplikacja kompiluje się na jego komputerze (Windows),
działa na Instinct 2X Solar i steruje prawdziwym kanałem. Obejście braku PATCH działa więc z jego serwerem SUPLA.

**Wersja z listą działa na zegarku użytkownika (25 grudnia 2026).**
Kanały użytkownika: brama, roleta, oświetlenie (w tej kolejności). Wybiera je w `Zbuduj.bat` z listy pobranej z SUPLA.

Niesprawdzone: wygląd ekranów na zdjęciu, zużycie pamięci, zachowanie przy słabym połączeniu.

## Nowy cel: udostępnianie innym

Użytkownik chce jednej aplikacji dla wszystkich, bez budowania osobno dla każdego. Token i kanały mają być podawane po instalacji.
- Ustawienia w telefonie działają tylko dla aplikacji zainstalowanej ze sklepu Connect IQ, nie dla pliku .prg.
- Wersja beta w sklepie jest dostępna tylko dla konta autora.
- Użytkownik zgodził się na przygotowanie wersji do sklepu, na początek bety. Wgrywa ją sam ze swojego konta.
- Token i numery kanałów wpisuje się w ustawieniach w telefonie. Nazwy i rodzaje zegarek pobiera po jednym kanale
  (API v2.3.0) i zapamiętuje, bo cała lista mogłaby nie zmieścić się w pamięci.
- Beta i wersja publiczna mają różne identyfikatory (stałe w `Buduj.java`). Nie zmieniać ich.
- Klucz z folderu `SuplikGarmin-klucz` jest potrzebny do każdej aktualizacji.

**Stan:** beta 0.3 działa na zegarku użytkownika (25 grudnia 2026), z tokenem i kanałami wpisanymi w telefonie.
Wersje 0.1 i 0.2 miały kłopot z tokenem: ucięty przy kopiowaniu albo bez "=" na końcu. Wersja 0.3 sama uzupełnia "=".
Limit: 10 kanałów, a pole z numerami i nazwami mieści 250 znaków.

**Wersja 0.4 (25 grudnia 2026): wszystkie zegarki.** Użytkownik chce obsługi wszystkich modeli z rynku.
Listę modeli tworzy `Buduj.java` z folderu Devices programu SDK Manager. Osobny układ dla ekranów okrągłych i prostokątnych,
obsługa dotyku, na Instinct układ bez zmian. Sprawdzone testami i podglądem, jeszcze nie prawdziwym kompilatorem ani na innym zegarku.
Wersja 0.4 się kompiluje (użytkownik wgrał ją do sklepu jako betę).

**Wersja 0.5: kolory** na ekranach okrągłych i prostokątnych. Ekrany o ściętych rogach (Instinct) zostają czarno-białe.
Światło żółte/szare, brama zielona (zamknięta) / pomarańczowa (otwarta), roleta niebieska, zaznaczenie zielone, błędy czerwone.

## Następne kroki

1. Użytkownik buduje betę 0.5 i sprawdza ją na swoim zegarku.
2. Sprawdzenie kilku modeli w symulatorze (np. Fenix 7, Forerunner 265, Venu 3).
3. Zrzuty ekranu, pełny opis i wersja publiczna, na początek z „(beta)” w nazwie.
