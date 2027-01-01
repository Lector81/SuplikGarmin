# Suplik – Supla na zegarku Garmin

![Suplik – SUPLA na zegarku Garmin](grafiki/baner.png)


Włącz światło, otwórz bramę i zamknij rolety prosto z nadgarstka.
Suplik to darmowa, nieoficjalna aplikacja na zegarki Garmin dla użytkowników systemu SUPLA.

**[Pobierz ze sklepu Connect IQ](https://apps.garmin.com/pl-PL/apps/e3cd4e9b-335a-4c5e-9dc7-112ebd98b830?tid=0)**

![Ekrany Suplika: u góry zegarek z kolorowym ekranem, na dole Instinct](grafiki/ekrany.png)

*Grafiki są poglądowe. Na Twoim zegarku czcionki, rozmiary i odcienie mogą się trochę różnić.*

**Spis treści:**
[Co potrafi](#co-potrafi) ·
[Czego potrzebujesz](#czego-potrzebujesz) ·
[Zegarki](#obsługiwane-zegarki) ·
[Instalacja](#1-zainstaluj-aplikację) ·
[Token](#2-pobierz-token-z-supla-cloud) ·
[ID kanałów](#3-znajdź-id-kanałów) ·
[Ustawienia](#4-wpisz-ustawienia-w-telefonie) ·
[Obsługa](#5-uruchom-suplika-na-zegarku) ·
[Problemy](#coś-nie-działa) ·
[Bezpieczeństwo](#bezpieczeństwo-i-prywatność)

## Co potrafi

| Kanał | Co zrobisz z zegarka |
|---|---|
| 💡 Światła i włączniki | włączysz, wyłączysz, sprawdzisz stan |
| 🔆 Ściemniacze | włączysz, wyłączysz, ustawisz jasność 25, 50, 75 lub 100% |
| 🚗 Bramy i furtki | otworzysz lub ruszysz, zawsze po osobnym pytaniu |
| 🪟 Rolety | otworzysz, zatrzymasz, zamkniesz, sprawdzisz położenie |
| 🌡️ Termometry i higrometry | sprawdzisz temperaturę i wilgotność |
| 🚪 Czujniki otwarcia | sprawdzisz, czy otwarte, czy zamknięte |
| ▶️ Sceny | uruchomisz lub przerwiesz, zawsze po osobnym pytaniu |
| 👥 Grupy świateł i rolet | sterujesz wszystkimi naraz, sprawdzisz, ile jest włączonych lub zamkniętych |

Grup bram i furtek celowo nie ma, żeby jedno kliknięcie nie ruszyło kilku bram naraz.

Na zegarku możesz mieć razem do **10 kanałów, scen i grup**, w wybranej przez siebie kolejności.

## Czego potrzebujesz

- [obsługiwanego zegarka Garmin](#obsługiwane-zegarki),
- telefonu połączonego z zegarkiem i z internetem, z aplikacjami **Garmin Connect** i **Connect IQ**,
- konta w **SUPLA Cloud** z dodanymi urządzeniami.

## Obsługiwane zegarki

Aplikację można zainstalować na ponad 100 modelach, między innymi:

| Seria | Modele |
|---|---|
| Fenix | 5, 5 Plus, 6, 7, 8, 9, E |
| Epix | Gen 2, Pro |
| Forerunner | 55, 70, 165, 170, 245, 255, 265, 570, 645, 645 Music, 745, 935, 945, 955, 965, 970 |
| Instinct | 2, 2S, 2X, 3, E, Crossover |
| Venu | Venu, 2, 3, 4, Sq, Sq 2, X1 |
| Vivoactive | 3 Music, 4, 5, 6 |
| Inne | Enduro, MARQ, Descent, tactix, quatix, D2, Approach S50, S70 i S72 |

**[Pełna lista zgodnych urządzeń w sklepie Connect IQ](https://apps.garmin.com/pl-PL/apps/e3cd4e9b-335a-4c5e-9dc7-112ebd98b830?tid=1)**

> <img src="grafiki/etykieta-uwaga.svg" alt="Uwaga" height="24">
>
> To wersja testowa. Według użytkowników działa na zegarkach:
> - **Instinct** 2X Solar i 3 Solar,
> - **Fenix** 5, 7X Solar, 7X Sapphire Solar, 8 i 8 Pro,
> - **Forerunner** 265,
> - **Venu** i **Venu 2**.
>
> Masz inny model? Napisz w [Issues](https://github.com/Lector81/SuplikGarmin/issues), jak działa.

## 1. Zainstaluj aplikację

1. Otwórz **w telefonie** [stronę Suplika w sklepie Connect IQ](https://apps.garmin.com/pl-PL/apps/e3cd4e9b-335a-4c5e-9dc7-112ebd98b830?tid=0). Powinna otworzyć się w aplikacji Connect IQ.
2. Naciśnij **Pobierz** i wybierz swój zegarek, jeśli aplikacja o to zapyta.
3. Zsynchronizuj zegarek w Garmin Connect.

## 2. Pobierz token z SUPLA Cloud

Token to klucz, dzięki któremu zegarek może sterować Twoimi kanałami. Najwygodniej zrobić to **w przeglądarce w telefonie**, bo tam go potem wkleisz.

1. Zaloguj się do [SUPLA Cloud](https://cloud.supla.org).
2. Wejdź w **Moje konto → Bezpieczeństwo → Osobiste tokeny dostępu**.
3. Utwórz nowy token i nazwij go np. `Suplik`.
4. W części **Kanały** włącz dwa prawa:
   - ✅ **odczyt** (`channels_r`),
   - ✅ **wykonywanie akcji** (`channels_ea`).

   Jeśli chcesz używać **scen** lub **grup**, włącz też odczyt i wykonywanie akcji przy nich:
   - sceny: `scenes_r` i `scenes_ea`,
   - grupy kanałów: `channelgroups_r` i `channelgroups_ea`.

   Resztę zostaw wyłączoną.

5. Zapisz i skopiuj token **przyciskiem kopiowania**.

> <img src="grafiki/etykieta-wazne.svg" alt="Ważne" height="24">
>
> SUPLA pokazuje token tylko raz. Zapisz go od razu, najlepiej w menedżerze haseł. Jeśli go zgubisz, utwórz nowy, a stary unieważnij.

![Budowa tokenu: początek, kropka i dalszy ciąg](grafiki/token.png)

Znaki `==` na końcu też należą do tokenu.

### Własny serwer SUPLA

Masz SUPLA Cloud na własnym serwerze? Adresu nie trzeba nigdzie wpisywać, bo jest zapisany w tokenie, w części po kropce. Utwórz token na swoim serwerze i wklej go tak samo jak zwykły.

- Serwer musi mieć adres **https** z certyfikatem, któremu ufa telefon, np. Let's Encrypt. Sam adres `http://192.168...` nie zadziała, a zegarek pokaże wtedy „Zły koniec tokenu”.
- Jeśli serwer jest dostępny tylko w domu, telefon musi być w domowej sieci WiFi.

To połączenie nie było jeszcze sprawdzone na zegarku. Jeśli go używasz, napisz w [Issues](https://github.com/Lector81/SuplikGarmin/issues), jak działa.

## 3. Znajdź ID kanałów

1. W SUPLA Cloud otwórz listę kanałów.
2. Na kafelku kanału znajdź napis **ID** i liczbę, np. `ID 1234`.
3. Zapisz ID każdego kanału, który chcesz mieć na zegarku.

To samo ID jest na końcu adresu strony kanału: `.../channels/1234`.

ID sceny i grupy znajdziesz tak samo, na ich stronach w SUPLA Cloud.

> <img src="grafiki/etykieta-uwaga.svg" alt="Uwaga" height="24">
>
> Na kafelku jest też ID lokalizacji, obok jej nazwy. Tego nie wpisuj.

## 4. Wpisz ustawienia w telefonie

1. Otwórz aplikację **Connect IQ** i wejdź w swój zegarek.
2. Na liście aplikacji wybierz **Suplik → Ustawienia**.
3. W polu **Token SUPLA** wklej cały token.
4. W polu **Numery kanałów, scen i grup** wpisz kanały na jeden z dwóch sposobów.

![Dwa sposoby wpisania kanałów: same ID albo ID z nazwą](grafiki/ustawienia.png)

### Sposób 1: same ID

```
1234, 1250, 1301
```

Zegarek pobierze nazwy z SUPLA Cloud. To najszybszy sposób. Kanał bez nazwy w SUPLA Cloud dostanie prostą nazwę, np. „Brama”.

### Sposób 2: ID z własną nazwą

```
1234 Brama, 1250 Roleta, 1301 Oświetlenie
```

Zegarek pokaże Twoje nazwy, a w SUPLA nic się nie zmieni. Przydaje się, gdy nazwy w SUPLA są długie.

### Sceny i grupy

Przed ID sceny wpisz literę **S**, a przed ID grupy literę **G**:

```
1234 Brama, S5 Wychodzę, G7 Rolety
```

Potrzebny jest token z prawami do scen lub grup. Token utworzony wcześniej, tylko z prawami do kanałów, ich nie obsłuży, więc utwórz nowy i wklej go w ustawieniach. Jeśli używasz samych kanałów, stary token wystarczy.

### Zasady

- Kanały oddzielaj **przecinkami**.
- Kolejność w tym polu to kolejność na zegarku.
- Oba sposoby możesz łączyć: `1234 Brama, 1250, 1301`.
- Najlepiej wyglądają nazwy do ok. 12 znaków. Dłuższe zegarek skróci.
- Nazwa nie może zaczynać się od cyfry. Zamiast `1250 2 piętro` wpisz `1250 Piętro 2`.

### Szybkie potwierdzanie

Przed ruszeniem bramy, otwarciem furtki i uruchomieniem sceny zegarek pyta, a zaznaczone jest „Nie”. Jeśli włączysz to ustawienie, od razu zaznaczone będzie „Tak”, więc wystarczą dwa kliknięcia. Domyślnie jest wyłączone, bo łatwiej wtedy o przypadkowe otwarcie.

Na koniec zapisz ustawienia i **zsynchronizuj zegarek** w Garmin Connect.

## 5. Uruchom Suplika na zegarku

Za pierwszym razem zobaczysz „Pobieram kanały”, a potem swoją listę.

| Chcę | Zegarek z przyciskami | Zegarek dotykowy |
|---|---|---|
| przewinąć listę | UP / DOWN | przesuń palcem w górę lub w dół |
| zatwierdzić | START (na Instinct: GPS) | dotknij zaznaczonego wiersza lub przycisku |
| wrócić | BACK | przesuń palcem w prawo lub BACK |
| odświeżyć stan kanału | UP / DOWN na ekranie kanału | przesuń palcem na ekranie kanału |

**Brama i furtka:** zegarek najpierw pyta, a zaznaczone jest „Nie”. Przejdź na „Tak” i zatwierdź. Brama dostaje jeden impuls, jak z pilota. Gdy czujnik nie potwierdza, że jest zamknięta, zobaczysz pytanie „Ruszyć?”, bo może wtedy ruszyć w dowolną stronę.

> <img src="grafiki/etykieta-ostrzezenie.svg" alt="Ostrzeżenie" height="24">
>
> Ruszaj bramą tylko wtedy, gdy ją widzisz i nikogo nie ma na jej drodze.

Na Instinctach z dwukolorowym ekranem Suplik jest czarno-biały, tak jak w dolnym rzędzie na [grafice z ekranami](grafiki/ekrany.png).

## Zmiana kanałów lub nazw

Popraw pole **Numery kanałów, scen i grup** w telefonie, zapisz i zsynchronizuj zegarek. Potem zamknij Suplika i otwórz go ponownie.

Jeśli zmienisz nazwę kanału w SUPLA Cloud, zegarek sam tego nie zauważy. Zmień wtedy cokolwiek w polu z numerami, np. dopisz przecinek na końcu.

## Coś nie działa?

| Komunikat na zegarku | Co zrobić |
|---|---|
| Wpisz token w telefonie | Uzupełnij ustawienia i zsynchronizuj zegarek. |
| Token bez kropki | Token się uciął. Skopiuj go jeszcze raz przyciskiem kopiowania. |
| Zły koniec tokenu | Brakuje części po kropce. Wklej cały token. Przy [własnym serwerze](#własny-serwer-supla) sprawdź, czy ma adres https. |
| Zły token | Token jest unieważniony lub przepisany z błędem. Utwórz nowy. |
| Brak uprawnień | Sprawdź, czy token ma prawa `channels_r` i `channels_ea` i czy kanał jest na Twoim koncie. |
| Token bez praw | Token nie ma praw do scen lub grup. [Utwórz nowy](#2-pobierz-token-z-supla-cloud) i wklej go w ustawieniach. |
| Popraw numery | Wpisz numery po przecinku, np. `1234, S5, G7`. |
| Brak kanału | Sprawdź ID kanału w SUPLA Cloud. |
| Pominięte: … | Tych kanałów zegarek nie obsługuje albo nie ma ich na Twoim koncie. Pozostałe działają. Usuń te numery z ustawień. |
| …: zegarek tego nie obsługuje | Żaden z wpisanych kanałów nie jest obsługiwany. Listę znajdziesz w części [Co potrafi](#co-potrafi). |
| Brak telefonu | Sprawdź Bluetooth i czy Garmin Connect działa w telefonie. |
| Offline | Urządzenie SUPLA nie ma połączenia z internetem. |
| Nie potwierdzono | Nie wiadomo, czy rozkaz dotarł. Sprawdź stan, zanim go powtórzysz. |

**Zmiany z telefonu nie docierają?** Zsynchronizuj zegarek w Garmin Connect jeszcze raz, a potem zamknij i otwórz Suplika.

## Bezpieczeństwo i prywatność

- **Nikomu nie dawaj tokenu** i nie pokazuj go na zrzutach ekranu. Kto go ma, może sterować wszystkimi kanałami na Twoim koncie, nie tylko tymi z zegarka. Jeśli dasz mu prawa do scen i grup, to także nimi.
- **Po zgubieniu zegarka lub telefonu** unieważnij token w SUPLA Cloud.
- Ustawienia i połączenia przechodzą przez aplikację Garmin w telefonie. Zegarek łączy się tylko z Twoim serwerem SUPLA.
- Autor nie zbiera żadnych danych i nie ma własnego serwera.
- Suplik nigdy sam nie powtarza rozkazu.

## Dla ciekawych kodu

Budowanie aplikacji i opis kodu znajdziesz w pliku [BUDOWANIE.md](BUDOWANIE.md).

---

Suplik jest projektem hobbystycznym. Nie jest produktem firm SUPLA ani Garmin i nie jest z nimi powiązany.
