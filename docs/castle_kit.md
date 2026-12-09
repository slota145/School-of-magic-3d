# Kit zamku (modułowe elementy)

Elementy generowane skryptem Blendera; sala zaklęć jest z nich składana skryptem Godota.

## Regeneracja
```
python3 tools/texture/make_castle_textures.py                       # tekstury → assets/textures/castle
python3 tools/texture/make_decor_textures.py                        # portrety, mapy, chodnik, zegar
python3 tools/texture/make_window_textures.py                       # szyby, witraż, widok za oknem, księga
python3 tools/texture/make_courtyard_textures.py                    # fasada, dachówka, bruk, liście dziedzińca
blender -b -P tools/blender/make_castle_kit.py -- assets/textures/castle assets/models/castle_kit [funkcja ...]
python3 tools/gltf/fix_degenerate_uv.py assets/models/castle_kit/*.gltf   # ściany z zerowym polem UV -> rzut pudełkowy
godot --headless --import --path .
godot --headless -s tools/godot/build_courtyard.gd                  # → scenes/castle/courtyard/courtyard.tscn
godot --headless -s tools/godot/build_spell_classroom.gd            # → scenes/castle/rooms/spell_classroom.tscn
godot --headless -s tools/godot/test_spell_classroom.gd             # test sali
```
Zdegenerowane UV (ściany boczne przy rzutach planarnych) dają tangent ∥ normalnej; wbudowane `NORMAL_MAP`
robi wtedy NaN (Forward+), a glow rozlewa go w białe, przepalone paski. `toon.gdshader` liczy mapę normalnych
z bezpieczną bazą TBN, a `fix_degenerate_uv.py` poprawia UV tam, gdzie nie dzieli wierzchołków. Godot nie
reimportuje glTF po zmianie samego `.bin` – usuń `.godot/imported/<model>.gltf-*.scn`. Jeśli zmieni się UV2
(np. `wall_window*`, dlatego ich nie poprawiono), trzeba ponownie wypalić lightmapę.

Uwaga: `build_spell_classroom.gd` nadpisuje scenę sali – ręczne zmiany w edytorze rób w scenie testowej
albo przenieś układ do skryptu.

## Konwencje (współrzędne Godota)
- Siatka **4 m**, ściany wys. **7 m**, grubość **0.7 m**; sklepienie krzyżowo-żebrowe (`vault_16` = jedno
  przęsło 16×4 m z żebrami przekątnymi, lunetami i zwornikiem; `vault_rib_16` = żebro poprzeczne nad filarami).
- Ściany pełne mają 3 warianty (`wall`, `wall_b`, `wall_c`) – losuj, żeby się nie powtarzały; `wall_half` = 2 m. `wainscot`/`wainscot_half` = boazeria.
- `wall_window`: parapet 1.15 m, szczyt łuku ~6.2 m, szyby w romby (`glass_lattice`, półprzezroczyste).
  `wall_window_stained`: to samo okno z witrażem (`stained_glass.png` rozciągnięty na cały otwór).
- Za oknami sal i korytarzy (zachód/środek) jest prawdziwy dziedziniec (sekcja niżej) i niebo
  (`ProceduralSkyMaterial` w `classroom_environment.tres`). Z okien dormitorium (północ) widać krajobraz
  `window_backdrop.tscn` (`backdrop_view.png`, niebo w obrazie przechodzi w przezroczystość).
  Układ zamku wg szkicu: sala zaklęć we wschodnim skrzydle, okna na dziedziniec, prawa ściana od korytarza.
- `lectern`: pulpit z otwartą księgą (`book_pages.png` = rozkładówka 1024×640).
- Ściana (`wall`, `wall_window`, `wall_door`, `wall_door_raised`): początek w lewym-dolnym rogu lica,
  biegnie w +X, wnętrze po stronie +Z (mur w z −0.7..0). Obrót Y: 90° = ściana lewa, −90° = prawa, 180° = tylna.
- `wall_doorway`: przelotowy portal (szer. 1.8, łuk do ~3.4 m, obramienie z obu stron); skrzydło `door_leaf`
  (zawias w x=0) w scenie `scenes/castle/kit/castle_door.tscn` (`CastleDoor`: E otwiera/zamyka, `locked` = zamknięte na klucz).
  Ustaw scenę drzwi z tym samym transformem co portal.
- `corridor_vault` (przęsło 4×4 m, kolebka z żebrem poprzecznym) i `corridor_vault_end` (tympanon na końcu korytarza).
- `wall_corner` wypełnia zewnętrzny narożnik 0.7×0.7.
- `wall_crown`: pas muru na koronie ściany bocznej (7.0–7.4 m) – zasłania szczelinę pod murem lunety `vault_16`.
  Osobny element (import `light_baking=3`, światło z sond), żeby nie zmieniać siatki sklepienia i nie wypalać lightmapy od nowa.
- `pillar`, `torch`, `banner_*`, `chalkboard`, `bookshelf`, `fireplace`: tył na licu ściany, wystają w +Z.
- Podłogi `floor_*`, `stage_floor`: 4×4, x 0..4, z −4..0. Podest 0.8 m (`stage_edge`, `stage_stairs`, `tower_stairs` – kręcone, ze spiralną poręczą i kolizją pochwytu).
- Kolizje są w modelach (obiekty `-colonly`); schody mają niewidoczne rampy.
- Nazwy materiałów stałe (`Stone`, `Planks`, `Wood`, `Glass`…). Szyby (emisyjne), materiały z alfą i unshaded
  nie są zamieniane na toon; szyby nie rzucają cienia (`ToonMaterialApplier`).

## Elementy interaktywne
- `scenes/castle/kit/*_lit.tscn` – `Lightable`: zapala „Płomień”/„Piorun”, gasi „Odepchnięcie”.
- `scenes/training/training_dummy.tscn` – kukła (cel zaklęć); **E** obok niej włącza strzelanie piłkami
  (`practice_ball`, grupa `projectile`) – odbija je zaklęcie Zasłona (SW,NE); nieodbita rani gracza
  (`take_hit` → `Health`, reakcje w `PlayerHurt`; test: `tools/godot/test_player_damage.gd`).
- `scenes/castle/kit/rune_frame.tscn` – rama runiczna, rozjaśnia się, gdy gracz w niej stoi.
- Cele zaklęć: grupa `spell_target` + metoda `receive_spell(spell)`; wybiera je `SpellTargeting` gracza (oś kamery).

## Sala eliksirów
`VARIANT=potions godot --headless -s tools/godot/build_spell_classroom.gd` → `scenes/castle/rooms/potion_classroom.tscn`:
lustrzane odbicie sali zaklęć (drzwi na północ) przerobione na salę eliksirów: 12 stanowisk jak w minigrze
(`scenes/brewing/brewing_station_prop.tscn` – kopia `brewing_station.tscn` bez logiki, generuje
`tools/godot/make_brewing_station_prop.gd`; uruchom po zmianach stanowiska), półki ze słojami (`DecorJar`),
kocioł nauczyciela, warzenie [E] przy przednim stanowisku (`Brewing/BrewingSpot`). Stawiana w z = −29.4; między salami gabinet nauczycieli
(z −16.7..−12.7, na razie zamknięty). Słońce sali to `BakeOnlyLight` (tylko do wypalania).

Stanowisko warzenia (`brewing_station.tscn`): księga na pulpicie, schodkowy stojak (fiolki z przodu, słoje,
małe kwadratowe butelki z tyłu, naczynia z etykietami) – meble z `tools/godot/make_station_furniture.gd`, modele naczyń z `make_liquid_meshes.gd`.
Płyny (`LiquidVessel`): LPM przenosi, przytrzymany PPM przechyla i leje strumieniem w dół na odbiorcę
(`receive_liquid`/`end_pour`, warstwy 1<<5 kociołek, 1<<6 menzurka). Butelki (ml) odmierza się w menzurce
i wlewa całość do kociołka; fiolki kapią kroplami prosto do kociołka. Krok `BrewStep.POUR` ocenia ilość z
tolerancją. Przykładowy przepis: `data/potions/keen_eye_tonic.tres` (wybór przepisu w prawym górnym rogu).
Test: `tools/godot/test_brewing_pour.gd`.

## Korytarze wokół dziedzińca
`godot --headless -s tools/godot/build_courtyard_corridors.gd` → `scenes/castle/corridors/courtyard_corridors.tscn`
(układ wg `docs/castle_plan.md`: kwadratowy pierścień – północny za salą eliksirów, południowy, wschodni za salami;
zachodni to antresola Wielkiej sali – zamknięta). Tekstury malowanych scen (dziedziniec) muszą mieć mipmapy, inaczej migoczą.
Scena ma własny `LightmapGI` – wypal go w edytorze; po zmianie tylnej ściany sali wypal też jej lightmapę.

## Dziedziniec
`godot --headless -s tools/godot/build_courtyard.gd` → `scenes/castle/courtyard/courtyard.tscn` (instancja w scenie dev w (0, 0, 0)).
Parter y = −7, otwarta część x −62.6..−8.7, z −41.4..12.0, środek (fontanna) (−35.65, −7, −14.7).
- Krużganki pod korytarzami piętra (N, S) i pod salami (E): mur z ostrołukowymi arkadami (`courtyard_meshes.gd` `arcade`),
  sklepienie `corridor_vault` spłaszczone do 0.81, tylne ściany z kitu z zamkniętymi drzwiami, pochodnie, ławki.
- Ozdoby krużganków (`courtyard_ornament.gd`): maswerk w łukach (belka, dwa ostrołuki, koło z czwórliściem),
  kolumienki z głowicami w liście przy filarach (z kolizją), latarnie na łańcuchach w co drugim przęśle
  (`VAULT_CROWN`, migoczące światło), sztandary domów `banner_house_*.png` nad ławkami tylnych ścian.
- Uczniowie: `scenes/npc/placements/courtyard_npcs.tscn` z `build_npc_spots.gd` (spacer po krużgankach, siedzący na
  ławkach przy fontannie i w krużgankach, grupki); instancja w scenie dev.
  Zachód: fasada Wielkiej sali (dwa rzędy `wall_window`, ciemne wnętrze za szybami).
- Pas bruku przy arkadach, ścieżki na krzyż (`stone_floor_rounded`), plac z fontanną, krawężniki; ławki, latarnie,
  bluszcz (`assets/textures/castle/ivy/`), dachy i dwie wieże w tle.
- Trawnik pofałdowany (`courtyard_terrain.gd`: wzgórki `HILLS` wygaszane przy bruku, ścieżkach, placu i wieży; kolizja trimesh;
  materiał toon bez rim lightu, tekstura z góry `grass_lawn.png` z `tools/texture/make_lawn_texture.py`).
  `terrain.height(x, z)` stawia drzewa i rośliny; gęstsza trawa przy krawężnikach i pniach.
- Drzewa (`courtyard_trees.gd`, lista `TREES`): pień i konary jako rury z korzeniami (`plants/bark.png`), korona z kart liści
  (`plants/leaf_cluster.png` z `tools/texture/make_foliage_textures.py`, barwa w materiale) wokół ciemnych brył.
  Style `layered` (piętra „poduszek”) i `oak` (okrągłe kępy), jedno drzewo jesienne.
- Trawa i kwiaty (`courtyard_plants.gd`): niska gęsta trawa `plants/grass_blades.png` (gwiazdki z 3 kart co ~0.5 m po całym
  trawniku, zakopane 8 cm; tekstura z `make_lawn_texture.py`), wyższe kępy i kwiaty – skrzyżowane karty, skupiska; `FoliageScatter` (`scripts/castle/`) buduje MultiMesh
  przy starcie (headless nie zapisuje bufora MultiMesh). Wycinki AI: `plants/grass_tuft`, `flowers_{yellow,peach,violet}`.
  Shader `shaders/foliage_toon.gdshader` (liście drzew) i `foliage_soft.gdshader` (rośliny przy ziemi – przebieg przezroczysty
  bez zapisu głębi, `render_priority` 120 > PostCel 110, więc kontury post_cel ich nie rysują); wspólne ciało
  `foliage_common.gdshaderinc`: alpha scissor, cel shading, kołysanie (alfa koloru wierzchołka = siła).
- Fontanna (`courtyard_fountain.gd`): ośmiopłatkowa niecka z pasem świecących run (`assets/textures/fx/fountain_runes.png`,
  `tools/texture/make_fountain_runes.py`), dwie czasze, kryształ, woda `shaders/water_toon.gdshader`, plusk (cząsteczki).
- Wieża schodowa (−13.3, −7, −39.0): schody kręcone (niewidoczna rampa śrubowa jako kolizja) do przejścia
  `wall_doorway` w korytarzu północnym (przęsło x −15.3, `STAIR_X` w `build_courtyard_corridors.gd`).
- Pomocniki: `courtyard_meshes.gd` (bryły obrotowe z płatkami, arkady, mur wieży z otworami, stopnie), `courtyard_props.gd`.
  Materiały zamienia `ToonMaterialApplier` (bez `grime_height` – liczy się od y = 0). Test: `tools/godot/test_courtyard.gd`.

## Klub pojedynków i sala treningowa
`godot --headless -s tools/godot/build_duel_club.gd` → `scenes/castle/rooms/duel_club.tscn` (+ widzowie
`scenes/npc/placements/duel_club_npcs.tscn`), instancja w (−78, −7, 12) – parter, w miejscu dawnej wieży SW.
- Wejście: odblokowane drzwi w zachodniej ścianie końca krużganka południowego → przedsionek (lokalnie x 10.7..14.7,
  z 0.7..4.7, pod końcem korytarza piętra) → drzwi `Architecture/EntranceDoor` w ścianie wschodniej sali.
- Sala x −10..10, z 0.7..32.7, ściany w dwóch kondygnacjach (14 m, górna z oknami i sztandarami domów), `vault_16`
  skalowane 1.25 w x od y = 7. Wnętrze (`duel_hall.gd`): scena 6×18 m, wys. 0.8, ze schodkami na końcach,
  balustradą, koszami ognia i kręgami runicznymi; kamienne trybuny (5 stopni) z deskami, `DuelHall.seat()` = miejsce widza.
- Sala treningowa za drzwiami `Architecture/TrainingDoor` (z 33.4..49.4, 7 m; `duel_training.gd`): 3 kukły z działkiem
  (`training_dummy.tscn`), tarcze, bele siana, rama z wahadłami, kółka, stojak na różdżki, krąg runiczny.
- Siatki z prostopadłościanów/walców z UV w metrach: `box_batch.gd` (jedna siatka na materiał + kolizje BoxShape).
  Tekstury: `python3 tools/texture/make_duel_textures.py` → `assets/textures/duel/` (krąg, tarcza, siano).
  LightmapGI do wypalenia w edytorze. Test: `tools/godot/test_duel_club.gd`.

## Połączenia z resztą zamku
Sala ma węzły `Connections/EntranceDoor` (tył, na środku w osi przejścia między ławkami), `Connections/OfficeDoor` (gabinet nad schodami)
i `PlayerSpawn` – do dopinania korytarzy i kolejnych pomieszczeń.

## Wygląd
- AO wypalane w Blenderze do kolorów wierzchołków (`kit_ao.py`, Cycles) – shader toon je mnoży.
- Tekstury malowane (AI) zastępują generowane: `OVERRIDES` w `make_castle_textures.py` (ściany = `sandstone_bricks_muted`,
  posadzka = `flagstone_runes`, deski = `wood_planks_painted`), chodnik = `rug_runner_ornament` w `make_decor_textures.py`.
- Gotowe (jeszcze nieużyte) tekstury AI w `assets/textures/castle/`: `banner_house_{zmierzch,pelnia,now,jutrzenka}.png`
  (sztandary domów z drążkiem i sznurem, alfa), `tapestry_school.png` (gobelin z herbem szkoły – nad kominek Wielkiej sali),
  `trim_gothic_arcade.png` (fryz arkadowy, powtarzalny tylko w poziomie), `wood_planks_dark.png` (stoły, ławy),
  `stone_floor_cracked.png` (nieregularne płyty – hol, krużganki), `stone_floor_rounded.png` (okrągłe kamienie – ścieżki),
  `water_cartoon.png` (fontanna), `grass_cartoon.png` (trawa z boku – nieużywana, na trawniku wyglądała jak naklejki), `ivy/ivy_01..08.png` (pojedyncze pnącza
  do zawieszania na murach, alfa, 1024 px wys.). Książki: `assets/textures/library/books_sheet_{a,b}.png`
  (arkusze okładek i grzbietów, alfa, do pocięcia na atlas regałów), `books_house.png` (podręczniki w barwach domów). Seamless: `make_tileable.py`; tło: `remove_fake_bg.py --mode gray`.
- Wypukłość: mapy `<tekstura>_normal.png` (np. `stone_wall_normal.png`) robi `tools/images/make_normal_map.py`;
  `ToonMaterialApplier` znajduje je sam po nazwie, siła `normal_strength` (sala: 0.5). Import: `compress/normal_map=1`.
- `ToonMaterialApplier`: `macro_noise` + `macro_strength` (plamy w skali świata), `grime_height` (ciemniejszy dół ścian).
- Obrazy na ścianach: `_build_pictures()` w `build_spell_classroom.gd` – płaskie obrazy z `assets/textures/decor/`
  (rama namalowana, deska z tyłu), światło z sond lightmapy. Lista: plik, ściana, pozycja, dół, wysokość.
- Rekwizyty dekoracyjne: `kit_decor.py`; drobiazgi rozrzuca `tools/godot/prop_scatter.gd` (`PropScatter`).
- Post-process gracza: kontury z głębi (`scenes/visual/post_cel.tscn`) i winieta (`vignette.tscn`).
- **Wypalone światło**: sala ma węzeł `LightmapGI` w korzeniu sceny (wypala tylko siatki pod swoim rodzicem). W edytorze (Forward+) zaznacz go i kliknij
  **Bake Lightmaps** – architektura i duże meble mają UV2 (import `light_baking=2`), drobiazgi biorą światło z sond.
  Po ponownym `build_spell_classroom.gd` trzeba wypalić jeszcze raz.
