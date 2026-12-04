# Kit zamku (modułowe elementy)

Elementy generowane skryptem Blendera; sala zaklęć jest z nich składana skryptem Godota.

## Regeneracja
```
python3 tools/texture/make_castle_textures.py                       # tekstury → assets/textures/castle
blender -b -P tools/blender/make_castle_kit.py -- assets/textures/castle assets/models/castle_kit [funkcja ...]
godot --headless --import --path .
godot --headless -s tools/godot/build_spell_classroom.gd            # → scenes/castle/rooms/spell_classroom.tscn
godot --headless -s tools/godot/test_spell_classroom.gd             # test sali
```
Uwaga: `build_spell_classroom.gd` nadpisuje scenę sali – ręczne zmiany w edytorze rób w scenie testowej
albo przenieś układ do skryptu.

## Konwencje (współrzędne Godota)
- Siatka **4 m**, ściany wys. **7 m**, grubość **0.7 m**; sklepienie ostrołukowe (`vault_16`, rozpiętość 16 m).
- Ściana (`wall`, `wall_window`, `wall_door`, `wall_door_raised`): początek w lewym-dolnym rogu lica,
  biegnie w +X, wnętrze po stronie +Z (mur w z −0.7..0). Obrót Y: 90° = ściana lewa, −90° = prawa, 180° = tylna.
- `wall_corner` wypełnia zewnętrzny narożnik 0.7×0.7.
- `pillar`, `torch`, `banner_*`, `chalkboard`, `bookshelf`, `fireplace`: tył na licu ściany, wystają w +Z.
- Podłogi `floor_*`, `stage_floor`: 4×4, x 0..4, z −4..0. Podest 0.8 m (`stage_edge`, `stage_stairs`, `tower_stairs`).
- Kolizje są w modelach (obiekty `-colonly`); schody mają niewidoczne rampy.
- Nazwy materiałów stałe (`Stone`, `Planks`, `Wood`, `Glass`…). Szyby (emisyjne) nie są zamieniane na toon
  i nie rzucają cienia (`ToonMaterialApplier`).

## Elementy interaktywne
- `scenes/castle/kit/*_lit.tscn` – `Lightable`: zapala „Płomień”/„Piorun”, gasi „Odepchnięcie”.
- `scenes/training/training_dummy.tscn` – kukła (cel zaklęć); **E** obok niej włącza strzelanie piłkami
  (`practice_ball`, grupa `projectile` – pod przyszłą tarczę).
- `scenes/castle/kit/rune_frame.tscn` – rama runiczna, rozjaśnia się, gdy gracz w niej stoi.
- Cele zaklęć: grupa `spell_target` + metoda `receive_spell(spell)`; wybiera je `SpellTargeting` gracza (oś kamery).

## Połączenia z resztą zamku
Sala ma węzły `Connections/EntranceDoor` (tył, za ławkami), `Connections/OfficeDoor` (gabinet nad schodami)
i `PlayerSpawn` – do dopinania korytarzy i kolejnych pomieszczeń.
