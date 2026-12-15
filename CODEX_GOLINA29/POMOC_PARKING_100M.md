# Pomoc do GOLINA_START_TEST – parking, zakres 100 m

Nie mam dostępu do plików /workspace/GOLINA_START_TEST ani /workspace/RAPORT_GOLINA29.md. Według raportu przekazanego przez użytkownika start i próbny przejazd 67 m działają; zachowaj tę kopię oraz 47 odzyskanych skryptów.

## Gotowa poprawka nawierzchni
`parking_infill.py` przetestowano na kopii oryginalnych sektorów z pełnej mapy 29.
- Zmapowany parking OSM 485790780, w promieniu 50 m: 1512.483 m².
- Istniejąca nawierzchnia drive_asphalt: 345.155 m² (22.8%).
- Brakujące 1167.328 m² wypełnia 40 trójkątów: -44_15 +28, -44_14 +12.
- Nie dodano nakładania powierzchni ani trójkątów poza zakresem; kontrola braków i przecięć przeszła.
- Wysokość każdego wierzchołka interpolowana z odpowiedniego trójkąta terenu +0.06 m, zgodnie z wysokością asfaltu przy spawnie. OSM określa parking jako paved, nie potwierdza materiału asfaltowego; wybrano istniejący materiał drive_asphalt dla spójności i kolizji.
- Nie zmienia main.gd, pojazdu ani pozycji startowej.

W środowisku Codexa (na kopii, nie oryginale):
```sh
python3 -m pip install 'shapely>=2.1,<3' numpy
python3 parking_infill.py /workspace/GOLINA_START_TEST
python3 parking_infill.py /workspace/GOLINA_START_TEST --apply
```
Jeśli hash sektora się różni, nie wymuszaj zapisu: sprawdź różnice lub przenieś logikę do aktualnych plików. Backupy .map29.bak pozostają do porównania. Loader roads_r10029.gd wykorzystuje istniejącą grupę drive_asphalt zarówno do renderowania, jak i fizyki. Aktualizuj statystyki indeksu r10029/manifest.json przy tworzeniu nowego pakietu (nie zmieniaj kluczy sektorów). Nie traktuj skryptu jako ZIP-a aktualizacji telefonu.

## Audyt budynków
Porównano obrysy OSM z assets/city_sectors/-44_14.json. Wszystkie cztery obrysy przecinające koło 50 m są już obecne; IoU >99.99%. Nie twórz ich po raz drugi. Indeksy zerowe:
| OSM way | Adres | Indeks | Obecna wysokość |
|---|---|---:|---:|
| 338482885 | brak numeru | 4 | 4.5 m |
| 338482930 | Wolności 7 | 12 | 4.5 m |
| 338483036 | Wolności 3A | 19 | 4.5 m |
| 338483288 | Wolności 3 | 27 | 4.5 m |
Wysokość 4.5 m jest wartością modelu, nie pomiarem. Dopracuj dachy, elewacje i otoczenie po obejrzeniu referencji.

## Obiekty w promieniu 50 m z archiwalnego OSM
- Cmentarz way 300994848: 2604 m² w obszarze, granica nie dowodzi istnienia muru. Zweryfikuj mur/bramę i nie blokuj wyjazdu.
- Wolności DK92 way 189021320, 199559329, 199559330; rondo 33357681 na skraju zakresu; Poprzeczna 189021328.
- Chodniki ways 199559124, 289210307 (kostka), 289210311, 960978736.
- Dwa oznakowane przejścia ways 289210306, 960978732, nodes 1996687224 i 1996687231; OSM wskazuje brak sygnalizacji i tactile paving. Zweryfikuj wygląd.
- Ustąp pierwszeństwa node 8889634905. Dojazd parkingowy way 960978735 (oneway).
- Zieleń way 221047876. Nie wymyślaj drzew i latarni jako pomierzonych obiektów.

## Kryteria kolejnego testu
Uruchom Godot z obrazem i zrób kadry ze startu, w obu kierunkach DK92 oraz w kierunku cmentarza. Porównaj z referencjami. Sprawdź kolizję na nowych fragmentach parkingu, obydwa sektory i styk Z=-3840, wyjazd i powrót (także po ponownym uruchomieniu). Ponów test przejazdu 67 m i sprawdź mapę, wcześniejszy Konin, stadion. Nie publikuj APK, dopóki nie zweryfikujesz obrazu i funkcji; podpis tylko oryginalny. W tym audycie nie wykonano renderu ani testu Godot.

Źródła: KONIN29_MAPA_PELNA.zip i archiwalny GOLINA_CMENTARZ_100M.geojson z KONIN29_CODEX_DANE.zip. OSM © OpenStreetMap contributors (ODbL).
