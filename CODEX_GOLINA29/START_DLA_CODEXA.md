# CODEX – Grand Theft Konin, Golina, Update 29

## START TUTAJ
Baza: dokładne podpisane APK Update 29 (versionCode 84), publiczne wydanie [UPDATE-29-GOLINA](https://github.com/netsztetos-lang/grand-theft-konin-apk/releases/tag/UPDATE-29-GOLINA). Nie zaczynaj od R10023 i nie zastępuj wersji 29 starszą grafiką.

W tym repozytorium jest odzyskany edytowalny kod V85 (`V85_ODZYSK/`), nie oryginalny kompletny projekt autora wersji 29. Skrypt `prepare_recovery.py` odtwarza z dokładnego APK jego eksport Godot, w tym aktualne main.gd, hud.gd, map_updates.gd, skompilowane skrypty bazowe, sceny i cache importu. Zachowuje odzyskane starsze źródła oddzielnie. Nie nadpisuj nimi nowszej bazy. Użyj kompatybilnego GDRE do odzyskania brakujących edytowalnych skryptów/scen/zasobów. Sprawdź wersję silnika i wykonaj porównanie z aktualnym APK. Nie twierdzimy, że rekonstrukcja jest już pełnym projektem edytora.

## Mapy
Dokładna paczka mapy 29 jest osobnym plikiem `KONIN29_MAPA_PELNA.zip`, SHA256 `5e6b7b7e405a70b6a8b381d6d8a3bca269ebeb8c63838c16c4ced5b8aa77b86d`, 422 pliki danych, ID STAROWKA_29_GOLINA_MIASTO, requires BASE. Nie znajduje się wewnątrz APK. Jest dostarczana osobno z czatu, bo aktualne połączenie z GitHubem nie przesyła jej lokalnych bajtów. W paczce GitHub nie zastępujemy jej danymi pozorowanymi. Przed pracą nad mapą wymagaj pliku i porównaj SHA.

W katalogu paczki uruchom:
```sh
python3 prepare_recovery.py --map KONIN29_MAPA_PELNA.zip --out GODOT29_RECOVERY
```
Jeśli mapa nie jest dostępna, skrypt odtworzy tylko runtime APK, wypisując ostrzeżenie. Sprawdź RECOVERY_STATUS.json. Wariant runtime_with_map29 to kopia robocza z nałożonymi plikami, nie gotowa aktualizacja telefonu. Nie nakładaj ponownie tych samych paczek przez loader w tej kopii. Zachowaj katalog .godot. W trybie edytora pracuj na osobnej kopii po odzyskaniu zasobów.

## Cel etapu
Wykorzystaj `punkt_startowy.json` — parking po południowej stronie cmentarza parafialnego w Golinie, przy DK92 i rondzie Jana Pawła II. WGS84 52.24309470, 18.09185099, OSM 485790780, Godot X=-11074.108, Z=-3845.733, sektor -44_15. To wybór na podstawie OSM, nie pinezka potwierdzona przez użytkownika. Drugi parking w pliku jako alternatywa. Wysokość asfaltu około 11.0905 m w danych mapy. Ustaw pozycję pojazdu na rzeczywistej kolizji (raycast + wysokość podwozia), skieruj ku wyjazdowi i sprawdź, czy można wyjechać. Obszar prac: średnica 100 m, promień 50 m.

- Uzupełnij zgodne z rzeczywistością: parking, dojazdy, chodniki, pobocza, krawężniki, znaki, mur i bramę cmentarza, pobliskie budynki, drzewa i latarnie. Zachowaj osie ulic i obrysy. Zweryfikuj w ortofoto / referencjach. Nie wymyślaj brakujących szczegółów jako faktów.
- Użyj istniejącego strumieniowania sektorów, loadera GLB i mapy. Nie dodawaj duplikatów. Najpierw wykonaj porównanie na ekranie Godot, potem test jazdy i kolizji.
- Zmień wyłącznie start nowej sesji testowej; zachowaj stare punkty policji/respawnu, stadion, Konin, Golinę, stan paczek, tożsamość aplikacji i dane użytkownika.
- Nie publikuj APK z przypadkowym kluczem. Nie ma klucza podpisu w tej paczce. Cel płynności: 30 FPS na telefonie, wymaga rzeczywistego testu.
- Dostarcz edytowalne zmiany, krótkie testy, raport i dopiero po weryfikacji paczkę aktualizacji lub APK. Nie oznaczaj niewykonanego testu jako zaliczonego.

Dane mapowe OSM © OpenStreetMap contributors, ODbL: https://www.openstreetmap.org/copyright. Źródło lokalizacji: archiwalny pełny OSM z paczki R10024.
