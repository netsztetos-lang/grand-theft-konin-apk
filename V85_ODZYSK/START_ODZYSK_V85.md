# Grand Theft Konin v85 GLBFIX – odzyskana kopia robocza

Ten projekt odzyskano z pliku KONIN_R10044_V27_GLBFIX_v85.apk, SHA-256 1046ca01d8515d5e4906efb068ed1a08f7d3e8b812156ecbd76526e42a7627f1. To rekonstrukcja z APK, nie oryginalny projekt twórcy ani gotowa aktualizacja APK.

Godot RE Tools 2.7.4 odzyskał 47 skompilowanych skryptów, konfigurację projektu, scenę startową i zasoby. Pełne odzyskiwanie przerwano w fazie odtwarzania tłumaczenia R10000_ITERACJE.csv; projekt złożono z odzyskanych wcześniej plików i konfiguracji z osobnego odzysku skryptów. Pliki APK pozostały nietknięte. W 45 skryptach poprawiono 1533 wystąpienia błędu składni dekompilatora `: =` na `:=`; usunięto remapy źródłowych skryptów i scen, by edytor użył odzyskanych plików tekstowych. To nie gwarantuje prawidłowej dekompilacji semantycznej. Katalog .godot zawiera część odzyskanych zasobów importu i musi pozostać w paczce.

## Przeprowadzone testy
- Godot 4.7.2 stable: import edytora zakończony kodem 0; ostrzeżenie o UID sceny, Godot użył ścieżki.
- Godot headless, 300 klatek: uruchomienie zakończone kodem 0, komunikat KONIN_STARTED city_collision=1 traffic=0. Przy zamykaniu: ostrzeżenie 6 ObjectDB i błąd 3 zasobów w użyciu. Tryb headless nie dowodzi poprawności wyglądu, jazdy ani wczytywania map.
- Skrypty: dekompilator zarejestrował 47/47, 0 jako failed; nie dowodzi to poprawności logiki.

## Przed dalszą integracją
Zrobić kopię, uruchomić w Godot 4.7.2 z obrazem i porównać z APK. Sprawdzić loader GLB, geometrię i brak duplikatów, zapis, kolizje, przejazd oraz urządzenie Android. Nie zmieniano identyfikatora aplikacji, nie budowano APK i nie weryfikowano podpisu ani zachowania danych użytkownika. Nie używać tej paczki jako instalatora aktualizacji. PRO08/PRO09 nie są zintegrowane. Zdekompilowane skrypty i zasoby mogą być niekompletne lub zmienione, a część zasobów zależy od odzyskanego cache .godot. Zachować oryginalny APK jako referencję.
