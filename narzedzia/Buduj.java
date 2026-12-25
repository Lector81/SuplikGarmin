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
 *   java narzedzia/Buduj.java            pyta o token i numer kanału
 *   java narzedzia/Buduj.java --proba    sama kompilacja ze zmyślonymi danymi
 *   --sdk KATALOG                        gdy SDK nie zostanie znalezione samo
 * Token trafia tylko do katalogu tymczasowego (usuwanego) i do gotowego .prg.
 */
public class Buduj {
    static final String ZEGAREK = "instinct2x";
    static final Set<Integer> DOZWOLONE = Set.of(130, 140, 300); // włącznik, światło, automat schodowy

    static class Blad extends RuntimeException { Blad(String m) { super(m); } }
    record Dane(String serwer, String token, String kanal, String nazwa) {}

    public static void main(String[] a) {
        try {
            List<String> arg = Arrays.asList(a);
            int i = arg.indexOf("--sdk");
            Path sdk = znajdzSdk(i >= 0 && i + 1 < a.length ? a[i + 1] : null);
            Dane dane = arg.contains("--proba")
                ? new Dane("https://example.invalid", "PROBA.PROBA", "1", "Próba")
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
        String kanal = k.readLine("Numer kanału lampy w SUPLA: ").trim();
        if (!kanal.matches("[0-9]{1,10}")) throw new Blad("numer kanału to same cyfry.");
        String token = new String(k.readPassword("Token (nie będzie widoczny, wklej i naciśnij Enter): ")).trim();
        String serwer = serwerZTokenu(token);
        String odp = k.readLine("Twój serwer to " + serwer + ". Zgadza się? [T/N] ").trim();
        if (!odp.equalsIgnoreCase("t")) throw new Blad("przerwano, token nie został nigdzie wysłany.");
        String nazwa = sprawdzKanal(serwer, token, kanal);
        System.out.println("Znaleziono: " + nazwa);
        return new Dane(serwer, token, kanal, nazwa);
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

    /** Tylko odczyt: sprawdza token i to, że kanał jest lampą, a nie np. bramą. Zwraca nazwę. */
    static String sprawdzKanal(String serwer, String token, String kanal) throws Exception {
        HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(15)).build();
        HttpRequest z = HttpRequest.newBuilder(URI.create(serwer + "/api/v3/channels/" + kanal))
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
            case 403: throw new Blad("token nie ma prawa odczytu kanałów albo kanał nie jest Twój.");
            case 404: throw new Blad("nie ma kanału o numerze " + kanal + ".");
            default: throw new Blad("SUPLA odpowiedziała kodem " + o.statusCode() + ".");
        }
        return nazwaLampy(o.body(), kanal);
    }

    static String nazwaLampy(String json, String kanal) {
        Matcher f = Pattern.compile("\"functionId\"\\s*:\\s*(\\d+)").matcher(json);
        if (!f.find() || !DOZWOLONE.contains(Integer.parseInt(f.group(1))))
            throw new Blad("kanał " + kanal + " nie jest lampą ani włącznikiem. Pierwsza próba obsługuje tylko je.");
        Matcher n = Pattern.compile("\"caption\"\\s*:\\s*\"((?:[^\"\\\\]|\\\\.)*)\"").matcher(json);
        String nazwa = n.find() ? odkoduj(n.group(1)).trim() : "";
        return nazwa.isEmpty() ? "Kanał " + kanal : nazwa;
    }

    static String odkoduj(String s) {
        Matcher m = Pattern.compile("\\\\(u([0-9a-fA-F]{4})|.)").matcher(s);
        return m.replaceAll(r -> Matcher.quoteReplacement(r.group(2) != null
            ? String.valueOf((char) Integer.parseInt(r.group(2), 16))
            : "nrtbf".contains(r.group(1)) ? " " : r.group(1)));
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

    static Path zbuduj(Path projekt, Path sdk, Dane d) throws Exception {
        Path klucz = klucz();
        Path tmp = Files.createTempDirectory("suplik");
        try {
            for (String co : List.of("manifest.xml", "monkey.jungle", "source", "resources")) kopiuj(projekt.resolve(co), tmp.resolve(co));
            Path lok = Files.createDirectories(tmp.resolve("lokalne"));
            Files.writeString(lok.resolve("polaczenie.xml"), "<strings>\n"
                + "  <string id=\"Serwer\">" + xml(d.serwer()) + "</string>\n"
                + "  <string id=\"Token\">" + xml(d.token()) + "</string>\n"
                + "  <string id=\"Kanal\">" + xml(d.kanal()) + "</string>\n"
                + "  <string id=\"Nazwa\">" + xml(d.nazwa()) + "</string>\n</strings>\n");
            Path wyj = tmp.resolve("bin/Suplik.prg");
            Files.createDirectories(wyj.getParent());
            String java = Path.of(System.getProperty("java.home"), "bin", "java").toString();
            Process p = new ProcessBuilder(java, "-Xms256m", "-Dfile.encoding=UTF-8", "-Dapple.awt.UIElement=true",
                "-jar", sdk.resolve("bin/monkeybrains.jar").toString(),
                "-f", tmp.resolve("monkey.jungle").toString(), "-d", ZEGAREK, "-o", wyj.toString(),
                "-y", klucz.toString(), "-r", "-w").directory(tmp.toFile()).redirectErrorStream(true).start();
            String log = new String(p.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
            System.out.print(log.replace(d.token(), "[token]"));
            if (p.waitFor() != 0 || !Files.exists(wyj)) throw new Blad("kompilacja zakończyła się błędem (szczegóły powyżej).");
            Path cel = projekt.resolve("wynik/Suplik.prg");
            Files.createDirectories(cel.getParent());
            return Files.copy(wyj, cel, StandardCopyOption.REPLACE_EXISTING);
        } finally {
            usun(tmp);
        }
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
