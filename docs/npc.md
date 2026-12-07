# NPC

- Sceny: `scenes/npc/npc_student.tscn` (model ucznia), `npc_professor.tscn` (nauczyciel). Skrypt `Npc`:
  animacja bazowa, strój (podmiana tekstury modelu po ToonMaterialApplier), losowe gesty, rozmowa [E]
  (`InteractionZone` + dymek `NpcSpeech`, kwestie w `data/npc/*.tres` – `NpcLines`), kolizja `AnimatableBody3D`.
- `NpcSpot` (Marker3D) tworzy NPC dopiero w grze – postacie nie trafiają do wypalanych lightmap.
  Z `walk_path` (Path3D) NPC spaceruje tam i z powrotem (`NpcWalker`, prawy pas, staje przed graczem).
- Rozstawienie: `godot --headless -s tools/godot/build_npc_spots.gd` → `scenes/npc/placements/`
  (sala zaklęć: nauczyciel + 6 siedzących w ławkach, `basic/sitting_1`; sala eliksirów: nauczyciel przy
  kociołku + 5 przy stanowiskach; korytarze: 5 spacerowiczów po ścieżce U + 2 grupki). Instancje w
  `scenes/dev/spell_classroom_test.tscn` (eliksiry w z = −29.4 jak sala).
- Stroje uczniów (domy): `assets/models/student/variants/student_{purple,silver,navy,coral}.png` –
  `python3 -I tools/images/recolor_hue.py <student_basecolor.png> <out> 240 330 <hue> <sat> <val> 1024`
  (srebrny 220 0.08 1.6, granatowy 224 1.0 0.9, koralowy 8 0.8 1.75).
- Test: `godot --headless -s tools/godot/test_npc.gd`.
