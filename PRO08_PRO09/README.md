# Grand Theft Konin — PRO08 i PRO09

PRO08 zawiera materiały robocze i START_DLA_CODEXA.md; PRO09 jest poprawką do PRO08. Są to osobne archiwa, podzielone na części 3 MB. Żadne z nich nie zawiera pełnego projektu gry v85 GLBFIX; project.godot w PRO08 jest demonstratorem. Do integracji potrzebny jest osobno kompletny projekt v85.

W katalogu PRO08_PRO09 wykonaj:
```bash
cat czesci/PRO08.zip.part* > KONIN_v85_PRO08_DLA_CODEXA.zip
cat czesci/PRO09.zip.part* > KONIN_v85_PRO09_DELTA.zip
sha256sum KONIN_v85_PRO08_DLA_CODEXA.zip KONIN_v85_PRO09_DELTA.zip
```

Oczekiwane SHA-256:
- PRO08: c076d117f10038c17e29048c0882e979f3ed32165e0e0c62b73ec39fe6365fcb
- PRO09: 90cbf70a42540450e83193495cdaa60f2fc3024423641161fec43f524433a10e

Po sprawdzeniu sum rozpakuj PRO08, zapoznaj się ze START_DLA_CODEXA.md, a PRO09 rozpakuj do katalogu PRO08. Nie instaluj archiwów jako aktualizacji gry ani nie traktuj demonstratora jako pełnego projektu.
