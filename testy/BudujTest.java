import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.nio.file.*;
import java.util.*;

/** Testy narzędzia budującego. Uruchom: sh testy/buduj.sh. Kompilator Garmina jest tu udawany. */
public class BudujTest {
    static void rowne(Object a, Object b) { if (!Objects.equals(a, b)) throw new AssertionError(a + " != " + b); }
    interface R { void r() throws Exception; }
    static void blad(R r, String frag) throws Exception {
        try { r.r(); } catch (Buduj.Blad e) { if (!e.getMessage().contains(frag)) throw new AssertionError(e.getMessage()); return; }
        throw new AssertionError("brak błędu: " + frag);
    }
    static String tok(String adres) { return "abc." + Base64.getEncoder().encodeToString(adres.getBytes()); }

    public static void main(String[] a) throws Exception {
        rowne(Buduj.serwerZTokenu(tok("https://svr3.supla.org")), "https://svr3.supla.org");
        blad(() -> Buduj.serwerZTokenu(tok("http://svr3.supla.org")), "https");
        blad(() -> Buduj.serwerZTokenu("cokolwiek"), "token");

        String json = "[{\"id\":5,\"caption\":\"Sypialnia \\u0142\\\"1\\\"\",\"function\":{\"id\":140,\"caption\":\"x\"},\"config\":{\"functionId\":20,\"a\":[1,-2.5e3,null,{}]},\"functionId\":140},"
            + "{\"id\":6,\"caption\":null,\"functionId\":20},{\"id\":7,\"caption\":\"Termometr\",\"functionId\":40},"
            + "{\"id\":8,\"caption\":\"Brama rolowana\",\"functionId\":950},{\"id\":9,\"caption\":\"Roleta\",\"functionId\":110}]";
        HttpServer s = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        s.createContext("/api/v3/channels", x -> {
            boolean ok = "Bearer tajny".equals(x.getRequestHeaders().getFirst("Authorization")) && x.getRequestMethod().equals("GET");
            byte[] o = json.getBytes("UTF-8");
            x.sendResponseHeaders(ok ? 200 : 401, o.length);
            x.getResponseBody().write(o);
            x.close();
        });
        s.start();
        String u = "http://127.0.0.1:" + s.getAddress().getPort();
        List<Buduj.Kanal> l = Buduj.pobierzKanaly(u, "tajny");
        rowne(l, List.of(new Buduj.Kanal(5, 0, "Sypialnia ł\"1\""), new Buduj.Kanal(6, 1, "Kanał 6"), new Buduj.Kanal(9, 3, "Roleta"), new Buduj.Kanal(7, 5, "Termometr")));
        blad(() -> Buduj.pobierzKanaly(u, "inny"), "nie przyjęła");
        s.stop(0);
        blad(() -> Buduj.kanalyZJson("[]"), "nie ma kanałów");
        blad(() -> Buduj.kanalyZJson("<html>"), "niezrozumiałą");
        blad(() -> Buduj.kanalyZJson("[{\"id\":1"), "niezrozumiałą");

        rowne(Buduj.wybierz("3, 1", l), List.of(l.get(2), l.get(0)));
        blad(() -> Buduj.wybierz("", l), "same numery");
        blad(() -> Buduj.wybierz("5", l), "Nie ma");
        blad(() -> Buduj.wybierz("1,1", l), "dwa razy");
        blad(() -> Buduj.wybierz("1,2,3,4,5,6,7,8,9,10,11", Collections.nCopies(20, l.get(0))), "Najwyżej");

        Path projekt = Files.createTempDirectory("projekt");
        for (String co : List.of("manifest.xml", "monkey.jungle", "source", "resources", "wersja-wlasna", "wersja-sklep", "resources-round", "resources-rectangle")) Buduj.kopiuj(Path.of(co), projekt.resolve(co));
        Path sdk = Path.of(a[0]);
        Path prg = Buduj.zbuduj(projekt, sdk, new Buduj.Dane("https://x.pl", "TAJNY.TOKEN", List.of(new Buduj.Kanal(5, 0, "A & <B>"), new Buduj.Kanal(6, 1, "Ż\"\\n"))));
        String xml = Files.readString(prg);
        if (!xml.contains(">TAJNY.TOKEN<") || !xml.contains("[5, 0, \"A & <B>\"]") || !xml.contains("[6, 1, \"Ż'/n\"]")) throw new AssertionError(xml);
        if (Files.exists(projekt.resolve("lokalne")) || Files.exists(projekt.resolve("source/Kanaly.mc"))) throw new AssertionError("token został w projekcie");
        Path dev = Files.createTempDirectory("dev");
        String[][] opisy = {{"fenix7", "786432", "5.0.0"}, {"instinct2x", "98304", "3.4.0"}, {"fenix5", "131072", "3.1.0"}, {"edge1040", "1048576", "5.0.0"}, {"fr55", "65536", "3.4.0"}, {"fenix3", "131072", "1.4.5"}, {"stary30", "131072", "3.0.12"}, {"fenix10x", "786432", "10.0.1"}};
        for (String[] o : opisy) {
            Files.createDirectories(dev.resolve(o[0]));
            Files.writeString(dev.resolve(o[0]).resolve("compiler.json"), "{\"deviceId\":\"" + o[0] + "\",\"appTypes\":[{\"memoryLimit\":1000,\"type\":\"datafield\"},{\"memoryLimit\":" + o[1]
                + ",\"type\":\"watchApp\"}],\"partNumbers\":[{\"connectIQVersion\":\"" + o[2] + "\",\"number\":\"006\"}]}");
        }
        Files.createDirectories(dev.resolve("zepsuty"));
        Files.writeString(dev.resolve("zepsuty/compiler.json"), "{");
        List<String> modele = Buduj.modele(dev);
        rowne(modele, List.of("fenix10x", "fenix5", "fenix7", "instinct2x"));
        blad(() -> Buduj.modele(Files.createTempDirectory("pusty")), "nie ma żadnego");

        String kod = Files.readString(Path.of("manifest.xml"));
        rowne(kod.contains(Buduj.ID_WLASNA), true);
        rowne(Set.of(Buduj.ID_WLASNA, Buduj.ID_BETA, Buduj.ID_PUBLICZNA).size(), 3);
        for (boolean beta : new boolean[] {true, false}) {
            Path iq = Buduj.zbudujSklep(projekt, sdk, beta, modele);
            rowne(iq.getFileName().toString(), beta ? "Suplik-beta.iq" : "Suplik.iq");
            String t = Files.readString(iq);
            if (!t.contains("opcja -e") || t.contains("TAJNY") || t.contains("module Kanaly")) throw new AssertionError(t);
            if (!t.contains(beta ? Buduj.ID_BETA : Buduj.ID_PUBLICZNA) || t.contains(Buduj.ID_WLASNA)) throw new AssertionError(t);
            for (String m : modele) rowne(t.contains("<iq:product id=\"" + m + "\"/>"), true);
            rowne(t.contains("Suplik beta"), beta);
            rowne(t.contains("class StartView"), true);
        }
        if (Files.readString(prg).contains("class StartView")) throw new AssertionError("wersja własna ma pliki sklepu");
        System.out.println("Narzędzie budujące: testy w porządku");
    }
}
