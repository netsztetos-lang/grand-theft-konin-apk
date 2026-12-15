# Etap 2: kolizja przy wyjeździe + historyczne ogrodzenie

Raport użytkownika: 1167 m² nawierzchni wgrane, Godot z obrazem działa, jazda 62 m, nieznana przeszkoda. Nie mam dostępu do /workspace ani pełnego raportu. Zachowaj istniejący start i kopie sektorów.

## Najpierw zidentyfikuj przeszkodę
Skopiuj golina_collision_probe.gd do res://scripts/. W aktualnym skrypcie, w którym faktycznie wywoływane jest car.move_and_slide(), dodaj instancję:
```gdscript
var golina_probe = preload("res://scripts/golina_collision_probe.gd").new()
```
Natychmiast po istniejącym car.move_and_slide() (nie wywołuj go ponownie):
```gdscript
golina_probe.sample(car, gas)
```
Odzyskany V85 main.gd ma CharacterBody3D i wywołanie move_and_slide() w okolicy linii 1371; w kopii Codexa znajdź odpowiednik, nie zakładaj numeru linii. Dopasuj nazwę zmiennej gazu. Log user://golina_collision_probe.jsonl zawiera pozycję pojazdu, prędkość, ścieżkę obiektu kolizji, indeks i właściciela kształtu, punkt i normalną kontaktu. Zatrzymanie bez kontaktów też jest logowane przy gazie i prędkości poniżej 5 km/h. Nie wyłączaj kolizji globalnie. Ponów jazdę minimum 3 razy, porównaj pozycje i obiekty; jeśli przeszkoda powtarza się, napraw wyłącznie jej geometrię. Nie usuwaj prawidłowych krawężników, budynków czy ograniczeń świata.

## Model wizualny ogrodzenia
Skopiuj cemetery_fence_preview.gd do res://scripts/. Dodaj jeden węzeł pod rootem świata o transformacji identity, np. po zbudowaniu świata:
```gdscript
var fence_preview = preload("res://scripts/cemetery_fence_preview.gd").new()
fence_preview.name = "GolinaCemeteryFencePreview"
add_child(fence_preview)
```
Warstwa tylko wizualna, bez kolizji, 6 grup MultiMesh. 26 słupów, 24 przęsła, 61.79 m w dwóch odcinkach. Pozycje są wyliczone z południowej granicy OSM, odsunięte o 0.6 m w stronę cmentarza, z wykluczeniem buforów drogi, parkingu i chodników. Wysokości interpolowane z trójkątów ground_soil mapy 29. Pozostawiono ok. 5.3 m przerwy przy zmapowanym dojściu; NIE jest to pomierzona brama. Przed włączeniem kolizji konieczna aktualna referencja i ponowne testy. Nie kopiuj drugi raz do modeli sektorowych. Wymiary i kolory są przybliżone na podstawie zdjęcia, nie pomiar. Nie testowałem kompilacji GDScript w Godot w swoim środowisku.

## Zweryfikowane referencje
- Gminna ewidencja zabytków, karta Włodzimierza Dopierały 23.06.2017, strona 6 (cmentarz), 7 (ogrodzenie): https://bip.golina.pl/media/file/18_pl_karty-adresowe-zabytkow.pdf#page=6 . Na zdjęciach: ceglane słupy z jasnymi nakrywami, czarne metalowe przęsła na niskiej podmurówce, czerwonawy chodnik z kostki. Na cmentarzu: nagrobki kamienne, krzyże, ławki, alejki brukowane, drzewa liściaste i iglaste. Fotografie nie określają dokładnej lokalizacji każdego elementu w promieniu 50 m ani stanu z 2026.
- Plan cmentarza: https://cmentarnik.com.pl/Golina — użyj jako materiału do układu alejek/sektorów, nie kopiuj nazwisk na modele.
- Aktualniejsza informacja o planowanej przebudowie ulicy i nowym parkingu: https://jarocinon.pl/golina-umowa-podpisana-przebudowa-ul-wolnosci-przy-cmentarzu-i-za-wiaduktem/ . Nie dowodzi ukończenia prac; zachowaj bazę mapy 29 do czasu potwierdzenia aktualnego stanu.
- Korekta poprzedniego audytu: oba węzły przejść OSM 1996687224 i 1996687231 mają tactile_paving=yes i crossing:signals=no. Poprzedni zapis o braku nawierzchni dotykowej był błędny.

Wykonaj 4 kadry ze startu (przód, tył, lewo, prawo), porównaj z kartą GEZ. Nie oznaczaj modelu jako 1:1. Zachowaj 47 odzyskanych skryptów, oryginał APK oraz działające funkcje. Nie publikuj APK przed testem jazdy i regresji.
