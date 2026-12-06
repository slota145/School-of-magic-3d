# Modele z generatora AI bez tekstur (np. Meshy) – tekstura z obrazka koncepcyjnego

Przykład: `assets/models/professor/` (nauczyciel, T-pose, z rigiem – sekcja „Rig”; surowy model w `source/`, poza importem Godota).

1. `python3 -I tools/images/warp_concept.py <concept.png> <front.png> <points.json>` – dopasowuje obrazek do
   frontu modelu (thin-plate spline wg par punktów `points` w JSON: [punkt na obrazku, punkt na renderze frontu]).
   Punkty wybiera się na nakładce renderu frontu (kamera ortho z −Y) na obrazek, z siatką co 50 px.
2. `blender -b -P tools/blender/prep_concept_model.py -- prep <model.glb> <katalog>` – scala wierzchołki,
   wygładza głowę i twarz, decymuje (~41k tris), UV, normalne głowy z elipsoidy (równe cieniowanie twarzy),
   zapisuje `mesh.blend` i mapy pozycji/normalnych w UV (`pos.npy`, `nrm.npy`, `mask.npy`).
3. `python3 -I tools/images/concept_texture.py <kat>/pos.npy <kat>/nrm.npy <front.png> <points.json> <basecolor.png>`
   – przód z obrazka, tył: kolor włosów/szaty (`projection` w JSON), boki – rzut z przodu.
4. `blender -b -P tools/blender/prep_concept_model.py -- export <kat> <basecolor.png> <out.glb> [wzrost=1.8]`.

Stałe głowy (HEAD_Z, FACE_*, HEAD_C/HEAD_R) w `prep_concept_model.py` są ustawione pod model nauczyciela.

## Rig
`blender -b -P tools/blender/rig_student.py -- <static.glb> <out.glb> [poza_testowa.glb] --joints <stawy.json>` –
ten sam rig co uczeń (humanoid Godota + łańcuchy szaty + palce), stawy postaci w JSON
(`assets/models/professor/professor_joints.json`, T-pose 1.8 m). W `.import` modelu: bone map ucznia
(`student_bone_map.tres`) i rest fixer (fix silhouette) – animacje z `assets/animations/` działają od razu.
Scena NPC: `scenes/npc/professor_model.tscn` (skrypt `StudentModel`, cel shading, fizyka szaty).
Etap prep rozdziela też zlane buty (`_split_feet`).
