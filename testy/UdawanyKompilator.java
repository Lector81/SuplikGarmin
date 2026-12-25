import java.nio.file.*;
import java.util.*;
import java.util.stream.*;

/** Zamiast kompilować, skleja wszystkie pliki tekstowe jako wynik. Wypisuje je, żeby sprawdzić ukrycie tokenu. */
public class UdawanyKompilator {
    public static void main(String[] a) throws Exception {
        List<String> l = Arrays.asList(a);
        Path j = Path.of(l.get(l.indexOf("-f") + 1)), o = Path.of(l.get(l.indexOf("-o") + 1));
        if (!Files.exists(Path.of(l.get(l.indexOf("-y") + 1)))) System.exit(2);
        StringBuilder x = new StringBuilder(l.contains("-e") ? "opcja -e\n" : "");
        try (Stream<Path> s = Files.walk(j.getParent())) {
            for (Path p : s.filter(p -> p.toString().matches(".*[.](mc|xml|jungle)")).toList()) x.append(Files.readString(p)).append("\n");
        }
        System.out.println(x);
        Files.writeString(o, x);
    }
}
