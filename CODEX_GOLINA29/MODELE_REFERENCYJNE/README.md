# Golina — modele referencyjne do integracji

Osiem lekkich modeli GLB przygotowanych na podstawie pięciu zdjęć przekazanych w rozmowie. Są to ręcznie zbudowane przybliżenia, bez fototekstur ze Street View. Nie potwierdzono dokładnych wymiarów, numerów domów ani współrzędnych. Nie stanowią pełnego odwzorowania terenu ani gotowej aktualizacji APK.

- `dom_szary.glb` — parterowy szary budynek z dachem dwuspadowym.
- `dom_pietrowy.glb` — kremowy budynek dwukondygnacyjny z balkonem.
- `dom_rozowy.glb` — parterowa elewacja w kolorze ceglastym.
- `znak_konin_92.glb` — kierunkowskaz z numerem drogi; kierunek tablicy i miejsce sprawdzić w terenie.
- `latarnia.glb`, `drzewo.glb`, `krzew.glb` — elementy ulicy i zieleni.
- `wyspa_przejscia.glb` — uproszczona wyspa z płytkami dotykowymi i słupkiem; traktować jako bryłę referencyjną, nie dowód geometrii skrzyżowania.
- `podglad.png` — widok całego zestawu; `generuj_modele.py` — edytowalne źródło Blender Python.

GLB używa metrów, osi pionowej Y po imporcie do Godot i punktu początkowego przy podstawie modelu. Fasady domów i przód znaku są zwrócone w przybliżeniu ku +Z w Godot; kierunek należy sprawdzić w podglądzie po obróceniu. Żaden model nie jest automatycznie umieszczany na mapie i nie zawiera gotowej kolizji. Przed umieszczeniem porównać obrysy istniejących budynków, jezdnię i zdjęcia; zastępować lub dopracowywać istniejące modele bez ich duplikowania. Nie zamykać wyjazdów ani przejść i nie zmieniać punktu startu.

Godot 4.7.2 zaimportował i załadował wszystkie 8 GLB w osobnym projekcie headless; Blender 4.3.2 wykonał podgląd. Nie sprawdzono ich na aktualnej scenie użytkownika ani na Androidzie. Przed publikacją zweryfikować wygląd, odległości, wymiary, kolizje i wydajność w grze, połączyć siatki lub dodać LOD, jeśli potrzeba. W APK zasoby muszą zostać zaimportowane i wyeksportowane przez Godot lub prawidłowo dołączone do formatu aktualizacji gry.
