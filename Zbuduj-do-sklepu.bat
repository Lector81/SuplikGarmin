@echo off
chcp 65001 >nul
cd /d "%~dp0"
where java >nul 2>nul
if errorlevel 1 (
  echo Brakuje programu Java. Zainstaluj "Temurin JDK 21" ze strony https://adoptium.net i uruchom ten plik ponownie.
  pause
  exit /b 1
)
java -Dfile.encoding=UTF-8 -Dstdout.encoding=UTF-8 -Dstderr.encoding=UTF-8 narzedzia\Buduj.java --sklep
pause
