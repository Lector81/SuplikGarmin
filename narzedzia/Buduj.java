import java.io.*;
import java.net.*;
import java.net.http.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.time.Duration;
import java.util.*;
import java.util.regex.*;
import java.util.stream.*;

/**
 * Buduje Suplik.prg na komputerze użytkownika.
 *   java narzedzia/Buduj.java            pyta o token i pokazuje listę kanałów
 *   java narzedzia/Buduj.java --proba    sama kompilacja ze zmyślonymi danymi
 *   java narzedzia/Buduj.java --sklep    plik Suplik.iq do sklepu Garmin (bez tokenu)
 *   --sdk KATALOG                        gdy SDK nie zostanie znalezione samo
 * Token i kanały trafiają tylko do katalogu tymczasowego (usuwanego) i do gotowego .prg.
 */
public class Buduj {
    static final String ZEGAREK = "instinct2x";
    static final int NAJWIECEJ = 10;
    // Identyfikatory w sklepie Garmin. Nie zmieniać: po nich sklep rozpoznaje aktualizacje.
    static final String ID_WLASNA = "0c6a4c5b-b718-4cc8-b457-1d6009f799a0";
    static final String ID_BETA = "be326bfa-0c76-49c5-babd-6a4b47fa10a3";
    static final String ID_PUBLICZNA = "18e3bc2c-7aa5-4082-afe4-1ddafbcf6ab6";
    // Rodzaje mają te same numery co RODZAJ_... w source/Model.mc.
    static final String[] RODZAJE = {"światło / włącznik", "brama", "furtka / zamek", "roleta", "ściemniacz", "temperatura / wilgotność", "czujnik otwarcia"};
    // Numery funkcji SUPLA. Bramy rolowanej (950) celowo nie ma: byłaby sterowana bez pytania.
    static final Map<Integer, Integer> FUNKCJE = Map.ofEntries(
        Map.entry(130, 0), Map.entry(140, 0), Map.entry(300, 0),
        Map.entry(20, 1), Map.entry(30, 1),
        Map.entry(10, 2), Map.entry(90, 2),
        Map.entry(110, 3), Map.entry(115, 3), Map.entry(900, 3), Map.entry(930, 3), Map.entry(940, 3),
        Map.entry(180, 4), Map.entry(185, 4), Map.entry(200, 4), Map.entry(205, 4),
        Map.entry(40, 5), Map.entry(42, 5), Map.entry(45, 5),
        Map.entry(50, 6), Map.entry(60, 6), Map.entry(70, 6), Map.entry(100, 6), Map.entry(120, 6), Map.entry(125, 6), Map.entry(230, 6));

    static class Blad extends RuntimeException { Blad(String m) { super(m); } }
    record Kanal(int numer, int rodzaj, String nazwa) {}
    record Dane(String serwer, String token, List<Kanal> kanaly) {}

    public static void main(String[] a) {
        try {
            List<String> arg = Arrays.asList(a);
            int i = arg.indexOf("--sdk");
            Path sdk = znajdzSdk(i >= 0 && i + 1 < a.length ? a[i + 1] : null);
            if (arg.contains("--sklep")) {
                List<String> modele = modele(katalogGarmin().resolve("Devices"));
                Path iq = zbudujSklep(Path.of("").toAbsolutePath(), sdk, pytajOBete(), modele);
                System.out.println("\nGotowe: " + iq);
                System.out.println("Ten plik wgraj na https://apps.garmin.com/en-US/developer/upload (nie ma w nim tokenu).");
                System.out.println("Zrób kopię folderu z kluczem: " + klucz().getParent());
                System.out.println("Bez tego klucza nie wgrasz później aktualizacji. Nikomu go nie dawaj.");
                return;
            }
            Dane dane = arg.contains("--proba")
                ? new Dane("https://example.invalid", "PROBA.PROBA", List.of(
                    new Kanal(1, 0, "Światło"), new Kanal(2, 1, "Brama"), new Kanal(3, 2, "Furtka"), new Kanal(4, 3, "Roleta")))
                : zapytaj();
            Path prg = zbuduj(Path.of("").toAbsolutePath(), sdk, dane);
            System.out.println("\nGotowe: " + prg);
            System.out.println("Skopiuj ten plik na zegarek do folderu GARMIN\\APPS.");
            if (!arg.contains("--proba")) System.out.println("Nikomu go nie wysyłaj: w środku jest Twój token.");
        } catch (Blad e) {
            System.err.println("\nNie udało się: " + e.getMessage());
            System.exit(1);
        } catch (Exception e) {
            System.err.println("\nNie udało się: " + e.getClass().getSimpleName());
            System.exit(1);
        }
    }

    static Dane zapytaj() throws Exception {
        Console k = System.console();
        if (k == null) throw new Blad("uruchom program w zwykłym oknie, żeby bezpiecznie wpisać token.");
        String token = new String(k.readPassword("Token (nie będzie widoczny, wklej i naciśnij Enter): ")).trim();
        String serwer = serwerZTokenu(token);
        String odp = k.readLine("Twój serwer to " + serwer + ". Zgadza się? [T/N] ").trim();
        if (!odp.equalsIgnoreCase("t")) throw new Blad("przerwano, token nie został nigdzie wysłany.");
        List<Kanal> wszystkie = pobierzKanaly(serwer, token);
        System.out.println("\nTwoje kanały, które obsługuje zegarek:\n");
        for (int i = 0; i < wszystkie.size(); i++)
            System.out.printf("  %2d. %s (%s)%n", i + 1, wszystkie.get(i).nazwa(), RODZAJE[wszystkie.get(i).rodzaj()]);
        System.out.println("\nWpisz numery z listy w kolejności, w jakiej mają być na zegarku, np. 3,1,5 (najwyżej " + NAJWIECEJ + ").");
        List<Kanal> wybrane = null;
        while (wybrane == null) {
            try {
                wybrane = wybierz(linia(k, "Kanały: "), wszystkie);
            } catch (Blad e) {
                System.out.println("  " + e.getMessage());
            }
        }
        System.out.println("\nNazwy na zegarku. Sam Enter zostawia nazwę z SUPLA.");
        List<Kanal> gotowe = new ArrayList<>();
        for (Kanal w : wybrane) {
            String n = linia(k, "  " + w.nazwa() + ": ");
            // Okno Windows potrafi zgubić polskie litery przy wpisywaniu.
            while (n.matches("(?s).*[\\p{Cntrl}\uFFFD].*")) n = linia(k, "  Okno nie przyjęło polskich liter. Wpisz nazwę bez nich: ");
            gotowe.add(n.isEmpty() ? w : new Kanal(w.numer(), w.rodzaj(), n));
        }
        return new Dane(serwer, token, gotowe);
    }

    static boolean pytajOBete() {
        Console k = System.console();
        if (k == null) throw new Blad("uruchom program w zwykłym oknie.");
        System.out.println("1 - wersja beta (widzisz ją tylko Ty)\n2 - wersja publiczna (dla wszystkich)");
        while (true) {
            String s = linia(k, "Którą zbudować? [1/2] ");
            if (s.equals("1") || s.equals("2")) return s.equals("1");
        }
    }

    static String linia(Console k, String pytanie) {
        String s = k.readLine("%s", pytanie);
        if (s == null) throw new Blad("przerwano.");
        return s.strip();
    }

    static List<Kanal> wybierz(String tekst, List<Kanal> z) {
        if (!tekst.matches("[0-9]{1,4}([ ,;]+[0-9]{1,4})*")) throw new Blad("Wpisz same numery z listy, oddzielone przecinkami.");
        LinkedHashSet<Integer> nr = new LinkedHashSet<>();
        for (String t : tekst.split("[ ,;]+")) {
            int n = Integer.parseInt(t);
            if (n < 1 || n > z.size()) throw new Blad("Nie ma na liście numeru " + n + ".");
            if (!nr.add(n)) throw new Blad("Numer " + n + " jest wpisany dwa razy.");
        }
        if (nr.size() > NAJWIECEJ) throw new Blad("Najwyżej " + NAJWIECEJ + " kanałów.");
        return nr.stream().map(n -> z.get(n - 1)).toList();
    }

    /** Druga część tokenu SUPLA (po kropce) to adres serwera zapisany w base64. */
    static String serwerZTokenu(String token) {
        if (!token.matches("[A-Za-z0-9_-]+\\.[A-Za-z0-9+/_=-]+")) throw new Blad("to nie wygląda na token SUPLA.");
        String adres;
        try {
            adres = new String(Base64.getDecoder().decode(token.substring(token.indexOf('.') + 1)), StandardCharsets.UTF_8);
        } catch (IllegalArgumentException e) {
            throw new Blad("token jest niekompletny, skopiuj go jeszcze raz.");
        }
        adres = adres.replaceAll("/+$", "");
        if (!adres.matches("https://[A-Za-z0-9.-]+(:[0-9]+)?")) throw new Blad("serwer z tokenu musi używać https.");
        return adres;
    }

    /** Tylko odczyt: sprawdza token i pobiera kanały, które obsługuje zegarek. */
    static List<Kanal> pobierzKanaly(String serwer, String token) throws Exception {
        HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(15)).build();
        HttpRequest z = HttpRequest.newBuilder(URI.create(serwer + "/api/v3/channels"))
            .timeout(Duration.ofSeconds(20)).header("Authorization", "Bearer " + token)
            .header("Accept", "application/json").GET().build();
        HttpResponse<String> o;
        try {
            o = http.send(z, HttpResponse.BodyHandlers.ofString());
        } catch (IOException e) {
            throw new Blad("brak połączenia z " + serwer + ".");
        }
        switch (o.statusCode()) {
            case 200: break;
            case 401: throw new Blad("SUPLA nie przyjęła tokenu.");
            case 403: throw new Blad("token nie ma prawa odczytu kanałów (channels_r).");
            default: throw new Blad("SUPLA odpowiedziała kodem " + o.statusCode() + ".");
        }
        return kanalyZJson(o.body());
    }

    static List<Kanal> kanalyZJson(String json) {
        Object w;
        try {
            w = new Json(json).calosc();
        } catch (RuntimeException e) {
            throw new Blad("SUPLA przysłała niezrozumiałą odpowiedź.");
        }
        List<Kanal> l = new ArrayList<>();
        if (w instanceof List<?> lista) for (Object x : lista) {
            if (!(x instanceof Map<?, ?> m) || !(m.get("id") instanceof Double id) || !(m.get("functionId") instanceof Double f)) continue;
            Integer rodzaj = FUNKCJE.get(f.intValue());
            if (rodzaj == null) continue;
            String nazwa = m.get("caption") instanceof String c ? c.replaceAll("\\p{Cntrl}", " ").strip() : "";
            l.add(new Kanal(id.intValue(), rodzaj, nazwa.isEmpty() ? "Kanał " + id.intValue() : nazwa));
        }
        if (l.isEmpty()) throw new Blad("nie ma kanałów, które obsługuje zegarek (światła, ściemniacze, bramy, furtki, rolety, temperatura, czujniki otwarcia).");
        l.sort(Comparator.comparingInt(Kanal::rodzaj).thenComparing(Kanal::nazwa).thenComparingInt(Kanal::numer));
        return l;
    }

    /** Mały czytnik JSON, żeby nie dokładać bibliotek. Liczby jako Double. */
    static class Json {
        final String s; int i;
        Json(String s) { this.s = s; }
        Object calosc() { Object w = wartosc(); if (znak() != 0) throw zle(); return w; }
        RuntimeException zle() { return new IllegalArgumentException("JSON, znak " + i); }
        char znak() { while (i < s.length() && Character.isWhitespace(s.charAt(i))) i++; return i < s.length() ? s.charAt(i) : 0; }
        void zjedz(char c) { if (znak() != c) throw zle(); i++; }
        Object wartosc() {
            char c = znak();
            if (c == '{') {
                Map<String, Object> m = new HashMap<>(); i++;
                if (znak() == '}') { i++; return m; }
                while (true) {
                    znak(); String k = tekst(); zjedz(':'); m.put(k, wartosc());
                    if (znak() == ',') { i++; continue; }
                    zjedz('}'); return m;
                }
            }
            if (c == '[') {
                List<Object> l = new ArrayList<>(); i++;
                if (znak() == ']') { i++; return l; }
                while (true) {
                    l.add(wartosc());
                    if (znak() == ',') { i++; continue; }
                    zjedz(']'); return l;
                }
            }
            if (c == '"') return tekst();
            int p = i;
            while (i < s.length() && "+-.0123456789abcdefghijklmnopqrstuvwxyzE".indexOf(s.charAt(i)) >= 0) i++;
            String t = s.substring(p, i);
            return switch (t) { case "true" -> true; case "false" -> false; case "null" -> null; default -> Double.valueOf(t); };
        }
        String tekst() {
            if (s.charAt(i++) != '"') throw zle();
            StringBuilder b = new StringBuilder();
            while (true) {
                char c = s.charAt(i++);
                if (c == '"') return b.toString();
                if (c != '\\') { b.append(c); continue; }
                c = s.charAt(i++);
                if (c == 'u') { b.append((char) Integer.parseInt(s.substring(i, i + 4), 16)); i += 4; }
                else b.append("nrtbf".indexOf(c) >= 0 ? ' ' : c);
            }
        }
    }

    static Path katalogGarmin() {
        String dom = System.getProperty("user.home"), os = System.getProperty("os.name").toLowerCase();
        if (os.contains("win")) return Path.of(System.getenv("APPDATA"), "Garmin", "ConnectIQ");
        if (os.contains("mac")) return Path.of(dom, "Library", "Application Support", "Garmin", "ConnectIQ");
        return Path.of(dom, ".Garmin", "ConnectIQ");
    }

    static Path znajdzSdk(String podany) throws IOException {
        Path sdk;
        if (podany != null) {
            sdk = Path.of(podany);
        } else {
            Path cfg = katalogGarmin().resolve("current-sdk.cfg");
            if (!Files.exists(cfg)) throw new Blad("nie ma Connect IQ SDK. Zainstaluj je programem Garmin SDK Manager.");
            sdk = Path.of(Files.readString(cfg).trim());
            if (!Files.isDirectory(katalogGarmin().resolve("Devices").resolve(ZEGAREK)))
                throw new Blad("w Garmin SDK Manager, w zakładce Devices, pobierz jeszcze Instinct 2X Solar.");
        }
        if (!Files.exists(sdk.resolve("bin/monkeybrains.jar"))) throw new Blad("w katalogu SDK nie ma kompilatora: " + sdk);
        return sdk;
    }

    /** Klucz podpisu powstaje raz, w katalogu domowym, poza projektem. */
    static Path klucz() throws Exception {
        Path p = Path.of(System.getProperty("user.home"), "SuplikGarmin-klucz", "developer_key.der");
        if (!Files.exists(p)) {
            Files.createDirectories(p.getParent());
            KeyPairGenerator g = KeyPairGenerator.getInstance("RSA");
            g.initialize(4096);
            Files.write(p, g.generateKeyPair().getPrivate().getEncoded());
            System.out.println("Utworzono klucz podpisu: " + p + " (zachowaj go, nie udostępniaj)");
        }
        return p;
    }

    static String xml(String s) {
        return s.replaceAll("\\p{Cntrl}", " ").replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
            .replace("\"", "&quot;").replace("\\", "/");
    }

    static String kodKanalow(List<Kanal> l) {
        return "import Toybox.Lang;\n\nmodule Kanaly {\n    function lista() as Array {\n        return [\n"
            + l.stream().map(k -> "            [" + k.numer() + ", " + k.rodzaj() + ", \"" + napisMc(k.nazwa()) + "\"]")
                .collect(Collectors.joining(",\n"))
            + "\n        ];\n    }\n}\n";
    }

    static String napisMc(String s) {
        return s.replaceAll("\\p{Cntrl}", " ").replace("\\", "/").replace("\"", "'");
    }

    static Path zbuduj(Path projekt, Path sdk, Dane d) throws Exception {
        Path tmp = przygotuj(projekt, "wersja-wlasna");
        try {
            Path lok = Files.createDirectories(tmp.resolve("lokalne"));
            Files.writeString(lok.resolve("polaczenie.xml"), "<strings>\n"
                + "  <string id=\"Serwer\">" + xml(d.serwer()) + "</string>\n"
                + "  <string id=\"Token\">" + xml(d.token()) + "</string>\n"
                + "</strings>\n");
            Files.writeString(tmp.resolve("source/Kanaly.mc"), kodKanalow(d.kanaly()));
            return kompiluj(projekt, tmp, sdk, "Suplik.prg", d.token(), "-d", ZEGAREK);
        } finally {
            usun(tmp);
        }
    }

    /** Wersja do sklepu: bez tokenu i kanałów, użytkownik wpisuje je w telefonie. */
    static Path zbudujSklep(Path projekt, Path sdk, boolean beta, List<String> modele) throws Exception {
        Path tmp = przygotuj(projekt, "wersja-sklep");
        try {
            kopiuj(projekt.resolve("wersja-sklep/zasoby"), tmp.resolve("lokalne"));
            zamien(tmp.resolve("manifest.xml"), ID_WLASNA, beta ? ID_BETA : ID_PUBLICZNA);
            zamien(tmp.resolve("manifest.xml"), "<iq:product id=\"" + ZEGAREK + "\"/>",
                modele.stream().map(m -> "<iq:product id=\"" + m + "\"/>").collect(Collectors.joining("\n      ")));
            System.out.println("Buduję dla " + modele.size() + " modeli. To może potrwać kilkanaście minut, nie zamykaj okna.");
            if (beta) zamien(tmp.resolve("resources/strings/strings.xml"), ">Suplik<", ">Suplik beta<");
            return kompiluj(projekt, tmp, sdk, beta ? "Suplik-beta.iq" : "Suplik.iq", null, "-e");
        } finally {
            usun(tmp);
        }
    }

    // Nawigacje i liczniki rowerowe: nie są zegarkami.
    static final Pattern NIE_ZEGAREK = Pattern.compile("(edge|etrex|gpsmap|montana|oregon|rino).*");

    /** Zegarki pobrane w Garmin SDK Manager, na których Suplik może działać. */
    static List<String> modele(Path devices) throws IOException {
        List<String> tak = new ArrayList<>(), nie = new ArrayList<>();
        try (Stream<Path> s = Files.list(devices)) {
            for (Path p : s.sorted().toList()) {
                Path plik = p.resolve("compiler.json");
                if (!Files.exists(plik)) continue;
                String id = p.getFileName().toString(), powod;
                try {
                    Map<?, ?> m = (Map<?, ?>) new Json(Files.readString(plik)).calosc();
                    if (m.get("deviceId") instanceof String d) id = d;
                    powod = czemuNie(id, m);
                } catch (RuntimeException e) {
                    powod = "nieczytelny opis modelu";
                }
                if (powod == null) tak.add(id); else nie.add(id + " (" + powod + ")");
            }
        }
        System.out.println("Modele w aplikacji (" + tak.size() + "): " + String.join(", ", tak));
        if (!nie.isEmpty()) System.out.println("Pominięte (" + nie.size() + "): " + String.join(", ", nie));
        if (tak.isEmpty()) throw new Blad("nie ma żadnego pasującego zegarka. Pobierz modele w Garmin SDK Manager, w zakładce Devices.");
        return tak;
    }

    /** null = model pasuje. */
    static String czemuNie(String id, Map<?, ?> m) {
        if (!id.matches("[A-Za-z0-9_-]+")) return "nieznany identyfikator";
        if (NIE_ZEGAREK.matcher(id).matches()) return "nie jest zegarkiem";
        double pamiec = 0;
        if (m.get("appTypes") instanceof List<?> l) for (Object x : l)
            if (x instanceof Map<?, ?> t && "watchApp".equals(t.get("type")) && t.get("memoryLimit") instanceof Double d) pamiec = d;
        if (pamiec == 0) return "nie obsługuje aplikacji";
        if (pamiec < 96 * 1024) return "za mało pamięci";
        if (!(m.get("partNumbers") instanceof List<?> czesci) || czesci.isEmpty()) return "brak wersji systemu";
        for (Object x : czesci) {
            if (!(x instanceof Map<?, ?> c) || !(c.get("connectIQVersion") instanceof String w) || !w.matches("[0-9]+[.][0-9]+.*")) return "brak wersji systemu";
            String[] n = w.split("[.]");
            int wersja = Integer.parseInt(n[0]) * 100 + Integer.parseInt(n[1].replaceAll("[^0-9].*", ""));
            if (wersja < 301) return "za stary system " + w;
        }
        return null;
    }

    static void zamien(Path plik, String co, String naCo) throws IOException {
        String s = Files.readString(plik);
        if (!s.contains(co)) throw new Blad("nieoczekiwana zawartość pliku " + plik.getFileName() + ".");
        Files.writeString(plik, s.replace(co, naCo));
    }

    /** Kopia projektu w katalogu tymczasowym, z plikami wybranej wersji dołożonymi do source. */
    static Path przygotuj(Path projekt, String wersja) throws IOException {
        Path tmp = Files.createTempDirectory("suplik");
        for (String co : List.of("manifest.xml", "monkey.jungle", "source", "resources", "resources-round", "resources-rectangle"))
            kopiuj(projekt.resolve(co), tmp.resolve(co));
        try (Stream<Path> s = Files.list(projekt.resolve(wersja))) {
            for (Path p : s.filter(x -> x.toString().endsWith(".mc")).toList()) Files.copy(p, tmp.resolve("source").resolve(p.getFileName().toString()));
        }
        return tmp;
    }

    static Path kompiluj(Path projekt, Path tmp, Path sdk, String plik, String tajne, String... opcje) throws Exception {
        Path klucz = klucz();
        Path wyj = tmp.resolve("bin").resolve(plik);
        Files.createDirectories(wyj.getParent());
        String java = Path.of(System.getProperty("java.home"), "bin", "java").toString();
        List<String> polecenie = new ArrayList<>(List.of(java, "-Xms256m", "-Dfile.encoding=UTF-8", "-Dapple.awt.UIElement=true",
            "-jar", sdk.resolve("bin/monkeybrains.jar").toString(),
            "-f", tmp.resolve("monkey.jungle").toString(), "-o", wyj.toString(), "-y", klucz.toString(), "-r", "-w"));
        polecenie.addAll(List.of(opcje));
        Process p = new ProcessBuilder(polecenie).directory(tmp.toFile()).redirectErrorStream(true).start();
        String log = new String(p.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
        System.out.print(tajne == null ? log : log.replace(tajne, "[token]"));
        if (p.waitFor() != 0 || !Files.exists(wyj)) throw new Blad("kompilacja zakończyła się błędem (szczegóły powyżej).");
        Path cel = projekt.resolve("wynik").resolve(plik);
        Files.createDirectories(cel.getParent());
        return Files.copy(wyj, cel, StandardCopyOption.REPLACE_EXISTING);
    }

    static void kopiuj(Path z, Path d) throws IOException {
        try (Stream<Path> s = Files.walk(z)) {
            for (Path p : s.toList()) Files.copy(p, d.resolve(z.relativize(p).toString()));
        }
    }

    static void usun(Path k) throws IOException {
        try (Stream<Path> s = Files.walk(k)) {
            for (Path p : s.sorted(Comparator.reverseOrder()).toList()) Files.delete(p);
        }
    }
}
