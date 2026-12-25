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

        String lampa = "{\"id\":5,\"caption\":\"Sypialnia \\u0142\\\"1\\\"\",\"function\":{\"id\":140},\"functionId\":140}";
        HttpServer s = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        s.createContext("/api/v3/channels/", x -> {
            String id = x.getRequestURI().getPath().replaceAll(".*/", "");
            boolean ok = "Bearer tajny".equals(x.getRequestHeaders().getFirst("Authorization")) && x.getRequestMethod().equals("GET");
            String b = id.equals("6") ? "{\"caption\":\"Brama\",\"functionId\":20}" : lampa;
            byte[] o = b.getBytes("UTF-8");
            x.sendResponseHeaders(!ok ? 401 : id.equals("9") ? 404 : 200, o.length);
            x.getResponseBody().write(o);
            x.close();
        });
        s.start();
        String u = "http://127.0.0.1:" + s.getAddress().getPort();
        rowne(Buduj.sprawdzKanal(u, "tajny", "5"), "Sypialnia ł\"1\"");
        blad(() -> Buduj.sprawdzKanal(u, "tajny", "6"), "nie jest lampą");
        blad(() -> Buduj.sprawdzKanal(u, "tajny", "9"), "nie ma kanału");
        blad(() -> Buduj.sprawdzKanal(u, "inny", "5"), "nie przyjęła");
        s.stop(0);

        Path projekt = Files.createTempDirectory("projekt");
        for (String co : List.of("manifest.xml", "monkey.jungle", "source", "resources")) Buduj.kopiuj(Path.of(co), projekt.resolve(co));
        Path sdk = Path.of(a[0]);
        Path prg = Buduj.zbuduj(projekt, sdk, new Buduj.Dane("https://x.pl", "TAJNY.TOKEN", "5", "A & <B>"));
        String xml = Files.readString(prg);
        if (!xml.contains(">TAJNY.TOKEN<") || !xml.contains("A &amp; &lt;B&gt;")) throw new AssertionError(xml);
        if (Files.exists(projekt.resolve("lokalne"))) throw new AssertionError("token został w projekcie");
        System.out.println("Narzędzie budujące: testy w porządku");
    }
}
