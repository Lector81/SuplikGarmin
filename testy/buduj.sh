#!/bin/sh
# Testy narzędzia Buduj.java w katalogu tymczasowym (własny katalog domowy, więc bez ruszania klucza).
set -e
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/k" "$T/sdk/bin" "$T/dom"
javac -d "$T/k" narzedzia/Buduj.java testy/*.java
jar cfe "$T/sdk/bin/monkeybrains.jar" UdawanyKompilator -C "$T/k" UdawanyKompilator.class
java -Duser.home="$T/dom" -cp "$T/k" BudujTest "$T/sdk" > "$T/log" 2>&1 || { cat "$T/log"; exit 1; }
if grep -q TAJNY "$T/log"; then echo "Token wypisany na ekran!"; exit 1; fi
tail -1 "$T/log"
