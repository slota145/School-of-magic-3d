# School of Magic 3D

Gra 3D w Godot 4 (GDScript), styl cel shaded. Gracz to uczeń szkoły magii:
zwiedza zamek, chodzi na zajęcia, uczy się zaklęć, pojedynkuje się, warzy mikstury.
Zaklęcia rzuca się sekwencją prostych kresek myszką (8 kierunków, rozpoznawanie po kącie),
sekwencje dowolnej długości. Zaklęcia rosną w siłę z użyciem. Świat własny,
bez nazw z Harry'ego Pottera.

Dokument projektowy: `docs/design.md` — czytaj TYLKO gdy zadanie dotyczy
mechaniki/designu i nie da się go wykonać bez niego.

## Struktura
- `scenes/` – sceny `.tscn` (podfoldery wg modułu: `player/`, `castle/`, `ui/`, `duel/`…)
- `scripts/` – skrypty `.gd`, układ jak w `scenes/`; `scripts/autoload/` dla singletonów
- `shaders/` – shadery (cel shading, outline)
- `assets/models/`, `assets/textures/` – zasoby graficzne
- `data/` – dane gry; `data/spells/` definicje zaklęć (`.tres` lub JSON)
- `docs/` – dokumentacja
- `assets/animations/` – biblioteki animacji (Mixamo → `tools/blender/pack_mixamo.py`, retarget przez BoneMap)
  `wand.glb` (`wand_ready`, `wand_run`) z Tripo: text-to-motion → retarget na rig Mixamo ucznia z Tripo → `pack_tripo_motion.py`
  (`--in-place`, `--left-down`); gracz z różdżką (`PlayerAnimator.set_wand_drawn`), rękę z różdżką ustawia `WandArmPose`;
  NPC: `Npc.wand_drawn`/`set_wand_drawn`, `aim_wand` (`NpcSpot.wand_drawn`), nauczyciel w `LessonDemo` wyciąga różdżkę (`draw_wand`)
- `tools/blender/` – skrypty Blendera (`blender -b -P skrypt.py -- args`); `tools/godot/` – skrypty `godot --headless -s`
- `tools/images/` – obróbka obrazków AI (python3 + opencv): `remove_fake_bg.py` (tło → alfa), `make_tileable.py` (tekstura seamless), `make_normal_map.py` (wypukłość → `<tekstura>_normal.png`)
- Testy: `godot --headless -s tools/godot/test_*.gd` (np. `test_stroke_recognizer.gd`) – uruchamiaj po zmianach w logice
- Znane zaklęcia: autoload `KnownSpells` (start = `SpellData.known_at_start`, zapis `user://known_spells.cfg`);
  `SpellCaster` odrzuca nieznane (lekcja pozwala chwilowo: `allow_temporarily`)
- Stan gry: autoload `GameState` (dzień i pora – `DayCycle`, dom, punkty domów, popularność, oceny; zapis
  `user://save_game.cfg` po każdej zmianie). Reguły i domy: `data/game/game_rules.tres`, `data/houses/`. Test: `test_game_state.gd`
- Domy: `HouseData` (kolor, cecha, `robe_texture` = `assets/models/student/variants/student_{purple,silver,navy,coral}.png`,
  `emblem` = `assets/textures/ui/houses/`, obrazki AI z tłem usuniętym przez `remove_fake_bg.py --mode gray`). Wybór na start nowej gry: `scenes/ui/house_select.tscn`
  (`HouseSelect` + `HouseSelectLayout`, `HouseCard`, przyciski Chłopak/Dziewczyna; pauza; testy wyłączają `open_on_start`).
  Ciało gracza: uczeń z AI domu i płci (`HouseData.body_boy`/`body_girl`, `GameState.body_type`) – `HouseOutfit` woła
  `StudentModel.set_body` (podmiana siatek w tym samym szkielecie, sygnał `body_changed` → toon, fizyka szaty). Test: `test_house_select.gd`
- Dormitorium: `godot --headless -s tools/godot/build_dormitory.gd` (+ `dormitory_rooms.gd` wyposażenie, `dorm_builder.gd`)
  → `scenes/castle/rooms/dormitory.tscn`, instancja w (-25.3, 0, -46.8). Dwa piętra (strop y=3.7): parter – pokój wspólny,
  czytelnia, pokój gier, schody; piętro – korytarz, 3 zamknięte sypialnie, sypialnia gracza (`Bedroom/PlayerBed`).
  Kit: `kit_dorm.py`, `kit_dorm_arch.py` (ścianki, strop, schody, drzwi `scenes/dormitory/dorm_door.tscn`), `kit_dorm_props.py`;
  tkaniny barwi `HouseTint`. Łóżko gracza `scenes/dormitory/player_bed.tscn` (`PlayerBed`: podsumowanie dnia, sen, start gry).
  F9 (debug) = następna pora dnia. Test: `test_dormitory.gd`. Testy na scenie dev wyłączają `PlayerBed.start_here`
- Plan lekcji: `data/game/timetable.tres` (`Timetable` → `TimetableDay` → `ScheduledLesson` z `data/timetable/`),
  w `GameRules.timetable`; `GameState.scheduled_lesson()`, `start_lesson(id)`. Lekcja rusza tylko o swojej porze
  (`LessonDayLink.lesson_id`, `can_start()`). HUD: `DayHud/NextLesson`; tablica
  w pokoju wspólnym `TimetableBoard` (otwiera kartę ucznia na planie). Lekcja eliksirów `scenes/lessons/potion_lesson.tscn` (`PotionLesson` przy
  `BrewingEntry`, jakość = ocena). Test: `test_timetable.gd`
- Lekcje: `data/lessons/*.tres` (`LessonData`), scena `scenes/lessons/flame_lesson.tscn` (`SpellLesson`, `LessonSeat`,
  `LessonBoard`, `LessonDemo`); siadanie gracza: `PlayerSeating`. Test: `test_spell_lesson.gd`.
  Ocena: `LessonGrader` (pomyłki, płynność = `StrokeRecognizer.last_straightness`, przygotowanie = znane zaklęcie;
  wagi i nagrody w `GameRules`); `LessonDayLink` zapisuje `lesson.last_score` → `GameState.record_grade` (+punkty domu, popularność)
- Ekran postaci (karta ucznia, Tab = akcja `character_screen`, pauza): `scenes/ui/character_screen.tscn`,
  skrypty `scripts/ui/character/` (`CharacterScreen` + `CharacterScreenLayout`, `CharacterSidebar`, podgląd 3D
  `CharacterPreview`, treści zakładek `CharacterTexts`). Zakładka Ekwipunek (klawisz I = akcja `inventory`): siatka `InventoryGrid`
  → `InventorySlot` (ikonka, liczba, dymek z nazwą i jakościami mikstur); ikony `PotionRecipe.icon` (`assets/textures/ui/icons/`). Opisy popularności: `GameRules.popularity_names`. Test: `test_character_screen.gd`
- Efekty zaklęć: `SpellData.effect_scene` (sceny w `scenes/spells/`, metoda `setup(spell, caster, aim, origin, target)`), tworzy je `SpellEffectSpawner` gracza; błyski światła: `SpellFlash.spawn()`
  Świetlik `WandLight` (światło na końcu różdżki, ponowne rzucenie/schowanie różdżki gasi), Odepchnięcie `PushWave`
  (fala `shaders/push_wave.gdshader`), Piorun `LightningStrike` + `LightningBolt`, Kometa `CometStrike`. Wspólne: `SpellFx`
  (cząsteczki, ślad Decal `assets/textures/fx/scorch.png`, wstrząs kamer z grupy `camera_shake`, promienie), `SpellArea`
  (trafienie obszarowe; odpycha `RigidBody3D` i węzły z `push_back(dir, siła)` – kukła, NPC). Test: `test_spell_fx.gd`

- Postacie z AI: referencje `docs/references/characters/` (przód+tył), `tools/comfy/batch_characters.py` (TripoSG →
  Hunyuan3D Paint → `merge_front_projection.py` rzut przodu i tyłu), czyszczenie tekstury `tools/images/clean_character_texture.py --ref <przód> <tył> --facing <npz z uv_facing.py>` (jasność wyrównana w obrębie kolorów referencji, boki bez rzutu mocniej; + `replace_texture.py`), rig: `fit_rig_joints.py` (stawy z referencji, środek rękawa) →
  `swap_hands.py` (dłonie ze starego ucznia z kikutem przedramienia; `cuff_shell.py`: powłoka mankietu zostaje do brzegu, ciemna zaślepka i podszewka + wagi rękawów jako atrybuty `_w_<kość>`) → `rig_student.py --joints`. Modele `assets/models/characters/<nazwa>/` (Godot nie nadpisuje wyodrębnionych tekstur: po podmianie GLB usuń `<nazwa>_*.png(.import)` i `.godot/imported/<nazwa>.glb-*`), sceny `scenes/npc/characters/`
  (`<nazwa>_model.tscn`, `npc_<nazwa>.tscn`; uczniowie na dziedzińcu, w korytarzach i salach, alchemik = eliksiry,
  astronom = zaklęcia, dyrektor i zielarka na dziedzińcu; stare `npc_student`/`npc_professor` nieużywane).
  Cały potok po generacji: `[CHIN_FRAC=0.235] [GLOVE=#rrggbb] sh tools/build_character.sh <nazwa> <wys. brody: uczeń 1.30,
  uczennica 1.28, nauczyciel ~1.5> 2 <katalog z chars/ i refs/>` (CHIN_FRAC gdy wykrycie twarzy się myli; GLOVE: alchemik #7a5038, zielarka #d9a07c = skóra).
  Same dłonie i rig od nowa (bez czyszczenia tekstury): `swap_hands.py` → `rig_student.py` na `prep.glb`/`joints.json` z katalogu roboczego.
  Postać z Tripo AI (GLB z rigiem Mixamo; bez podmiany dłoni i czyszczenia tekstury, stawy z rigu Tripo):
  `[CHIN_FRAC=0.235] sh tools/build_tripo_character.sh <nazwa> <tripo.glb> <wys. brody> <referencja_przód.png> <katalog>`
  (`tripo_strip.py`, `tripo_joints.py`; referencja = render przodu samego modelu na białym tle; sprawdź `scale` w `fit.log`,
  ~1.65 dla uczennicy; CHIN_FRAC ≈ 1 − (z Neck + z Head)/2 z rigu Mixamo przy wysokości 1.0). Model bez rigu: stawy
  z obrazka, szyję/głowę poprawić ręcznie (inaczej patrzy w górę) – lepiej eksportować z Tripo z rigiem.
  Z Tripo: `student_purple_girl`, `student_navy_girl`, `student_coral_girl`, `student_silver_girl`; przez konektor Tripo MCP
  wszyscy uczniowie i nauczyciele (przód z referencji, boki i tył z Tripo; nauczyciele brodę 1.50, przy brodzie/rudych włosach
  `CHIN_FRAC` ≈ 0.23–0.245 – sprawdź `scale` w `fit.log`: uczniowie ~1.75, nauczyciele ~1.95).
  Dłonie bokiem (kciuk do kamery): `tripo_hand_twist.py` w `build_tripo_character.sh` sam obraca kość Hand wokół osi
  nadgarstek→HandMiddle1 (wnętrze do tułowia) i nakłada pozę jako spoczynkową; pomija dłonie odchylone < 15°.
  Animacje Mixamo nadpisują to ułożenie: w `<nazwa>_model.tscn` modyfikator `HandSideModifier` (dziecko `GeneralSkeleton`)
  po animacji skręca opuszczone dłonie jak w pozie spoczynkowej (+`extra_angle_deg`; przedramię `forearm_share`);
  gracz (`scenes/player/student_model.tscn`) tylko lewa (`sides`), prawa trzyma różdżkę.
  Plik z Tripo MCP: rozpakuj meshopt (`npx @gltf-transform/cli copy in.glb out.glb`), model z rigiem patrzy w +X →
  `rotate_glb.py -- in.glb out.glb -90` przed potokiem.
  Siatka z dziurami / złym tyłem: nowa generacja `TRIPOSG_SEED=<n> python tools/comfy/batch_characters.py ...`.
  Ciało z AI (materiał `Character`) rysowane dwustronnie: `ToonMaterialApplier.double_sided_materials` → `shaders/toon_double.gdshader`
  (wspólna treść toon: `toon_body.gdshaderinc`). Test: `test_character_model.gd`
- Dziedziniec: `godot --headless -s tools/godot/build_courtyard.gd` → `scenes/castle/courtyard/courtyard.tscn` (parter y=−7,
  krużganki z maswerkiem, latarniami i sztandarami, fontanna, schody kręcone w wieży do korytarza N, pofałdowany trawnik, drzewa, trawa i kwiaty – `FoliageScatter`,
  `shaders/foliage_toon.gdshader`; uczniowie `scenes/npc/placements/courtyard_npcs.tscn`, w tym dwóch ćwiczących pojedynek – `DuelPractice`). Opis w `docs/castle_kit.md`. Test: `test_courtyard.gd`
- Klub pojedynków (parter, drzwi z zachodniego końca krużganka płd.): `godot --headless -s tools/godot/build_duel_club.gd`
  (+ `duel_hall.gd` scena i trybuny, `duel_training.gd` sala treningowa, `box_batch.gd`) → `scenes/castle/rooms/duel_club.tscn`
  i `scenes/npc/placements/duel_club_npcs.tscn` (widzowie, `DuelPractice` na scenie), instancje w (−78, −7, 12). Test: `test_duel_club.gd`

## Konwencje kodu
- Pliki i foldery: `snake_case` (`spell_caster.gd`, `main_menu.tscn`)
- Klasy (`class_name`) i węzły w scenie: `PascalCase`
- Zmienne/funkcje: `snake_case`; stałe i enumy wartości: `UPPER_SNAKE_CASE`
- Prywatne pola/metody: prefiks `_`; sygnały: czas przeszły (`spell_cast`, `stroke_recognized`)
- Zawsze statyczne typowanie (`var hp: int = 10`, `func f(x: float) -> void`)
- Kolejność w pliku: `class_name`, `extends`, sygnały, enumy, stałe, `@export`, zmienne, `_ready`, metody
- Wcięcia tabami (standard Godota); komentarze krótkie, po polsku lub angielsku
- Wartości do strojenia jako `@export` lub w `data/`, nie hardkodowane

## Zasada małych, modułowych skryptów
- Jeden skrypt = jedna odpowiedzialność; cel < ~150 linii
- Komunikacja przez sygnały, nie przez sztywne ścieżki do węzłów
- Logika (np. rozpoznawanie kresek) oddzielona od wejścia i UI – testowalna osobno
- Dane (zaklęcia, mikstury) w zasobach, nie w kodzie
- Autoloady tylko dla naprawdę globalnego stanu

## Oszczędzanie tokenów
- Czytaj tylko pliki potrzebne do zadania, nie przeglądaj całego repo.
- Przy edycji zmieniaj tylko potrzebne fragmenty, nie przepisuj całych plików.
- Odpowiadaj krótko: co zrobiłeś i co dalej, bez długich wyjaśnień.
- Nie uruchamiaj komend zwracających dużo tekstu (pełne logi, drzewa katalogów);
  filtruj wynik do tego, co istotne.
- Jeśli zadanie jest niejasne, zadaj krótkie pytanie zamiast zgadywać.
- Rób jedno zadanie naraz i zatrzymaj się po nim.

## Git
- Pracuj zawsze na kodzie zgodnym z najnowszym `main`. Hook `.claude/hooks/session-start.sh` scala
  `origin/main` na starcie sesji; jeśli wypisał UWAGĘ (lub hook nie działał), najpierw
  `git fetch origin main && git merge origin/main`. Przed scaleniem do `main` też dociągnij `main`.
- Główna gałąź: `main`. Masz stałą zgodę użytkownika na scalanie do `main` bez pytania:
  po skończonym zadaniu (testy przechodzą) scal gałąź roboczą do `main` i wypchnij.
- Kit zamku i sala zaklęć: patrz `docs/castle_kit.md` (regeneracja, konwencje, współrzędne).
- Plan zamku (umowny szkic układu pięter): `docs/castle_plan.md`.
