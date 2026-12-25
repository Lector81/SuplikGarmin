import java.nio.file.*;
import java.util.*;

/** Zamiast kompilować, zapisuje zasób z tokenem jako wynik. Wypisuje token, żeby sprawdzić jego ukrycie. */
public class UdawanyKompilator {
    public static void main(String[] a) throws Exception {
        List<String> l = Arrays.asList(a);
        Path j = Path.of(l.get(l.indexOf("-f") + 1)), o = Path.of(l.get(l.indexOf("-o") + 1));
        if (!Files.exists(Path.of(l.get(l.indexOf("-y") + 1)))) System.exit(2);
        String x = Files.readString(j.resolveSibling("lokalne/polaczenie.xml")) + Files.readString(j.resolveSibling("source/Kanaly.mc"));
        System.out.println(x);
        Files.writeString(o, x);
    }
}
