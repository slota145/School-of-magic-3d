extends SceneTree
## Składa salę zaklęć z kitu zamku i zapisuje scenę.
## Użycie: godot --headless -s tools/godot/build_spell_classroom.gd
## Wariant VARIANT=potions: lustrzane odbicie sali (z -> -z, drzwi na północ) bez manekinów → potion_classroom.tscn;
## stawiana na północ od sali zaklęć (za gabinetem). Bez dziedzińca/krajobrazu/WorldEnvironment (są w sali zaklęć),
## słońce tylko do wypalania (BakeOnlyLight) – w grze świeci słońce sali zaklęć.
## Układ (Godot): wnętrze x -8..8, z -12..12; podest (scena) z -12..-4, wejście w z=+12.

const KIT: String = "res://assets/models/castle_kit/"
const OUT_SPELLS: String = "res://scenes/castle/rooms/spell_classroom.tscn"
const OUT_POTIONS: String = "res://scenes/castle/rooms/potion_classroom.tscn"
const STAGE_H: float = 0.8
const W: float = 8.0  # połowa szerokości
const L: float = 12.0  # połowa długości
const STATION_PROP: String = "res://scenes/brewing/brewing_station_prop.tscn"

var _root: Node3D
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _potions: bool = OS.get_environment("VARIANT") == "potions"
var _out: String = OUT_POTIONS if _potions else OUT_SPELLS


func _init() -> void:
	_rng.seed = 2024
	_root = Node3D.new()
	_root.name = "PotionClassroom" if _potions else "SpellClassroom"
	_build_shell(_group("Architecture"))
	_build_furniture(_group("Furniture"))
	_build_props(_group("Props"))
	_build_decor(_group("Decor"))
	_build_lighting(_group("Lighting"))
	if _potions:
		_build_brewing(_group("Brewing"))
	else:
		_build_training(_group("Training"))
	_build_markers(_group("Connections"))
	var toon: Node = load("res://scripts/visual/toon_material_applier.gd").new()
	toon.name = "ToonMaterials"
	toon.set("outline_width", 0.006)
	toon.set("macro_noise", load("res://assets/textures/castle/macro_noise.png"))
	toon.set("macro_strength", 0.6)
	toon.set("grime_height", 1.6)
	toon.set("fill_light", 0.07)  # jaśniejsze cienie
	toon.set("normal_strength", 0.5)  # wypukłość cegieł/kamieni z map *_normal.png
	_add(_root, toon)
	if _potions:
		_mirror_all()
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, _out)
	print("BUILD ", _out, " err=", err)
	_root.free()
	quit(err)


func _group(n: String) -> Node3D:
	var g: Node3D = Node3D.new()
	g.name = n
	_add(_root, g)
	return g


func _add(parent: Node, n: Node) -> Node:
	parent.add_child(n, true)
	n.owner = _root
	return n


func _place(parent: Node, res: String, pos: Vector3, rot_y_deg: float = 0.0, scale: float = 1.0) -> Node3D:
	var path: String = res if res.begins_with("res://") else KIT + res + ".gltf"
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	if scale != 1.0:
		inst.scale = Vector3.ONE * scale
	_add(parent, inst)
	return inst


func _build_shell(g: Node3D) -> void:
	var window_bays: Array = [8.0, 4.0, 0.0, -8.0]  # lewa ściana (okna), z początku elementu
	for i in 4:
		var x: float = -W + i * 4.0
		_place(g, "wall_door_raised" if i == 3 else _wall(), Vector3(x, 0, -L))  # przód (scena)
	# tył: drzwi wejściowe na środku (w osi przejścia), po bokach połówki ścian
	for e in [["wall_half", 8.0], ["", 6.0], ["wall_doorway", 2.0], ["", -2.0], ["wall_half", -6.0]]:
		var piece: String = e[0] if e[0] != "" else _wall()
		_place(g, piece, Vector3(e[1], 0, L), 180)
		if piece == "wall_doorway":  # działające drzwi na korytarz południowy
			_place(g, "res://scenes/castle/kit/castle_door.tscn", Vector3(e[1], 0, L), 180).name = "EntranceDoorLeaf"
		else:
			_place(g, "wainscot_half" if piece == "wall_half" else "wainscot", Vector3(e[1], 0, L), 180)
	for i in 6:
		var z: float = L - i * 4.0
		var win: String = "wall_window_stained" if z < -4.0 else "wall_window"  # witraż przy scenie
		_place(g, win if z in window_bays else _wall(), Vector3(-W, 0, z), 90)
		_place(g, "wall_window_stained" if -z < -8.0 else _wall(), Vector3(W, 0, -z), -90)
		_place(g, "wall_crown", Vector3(-W, 0, z), 90)  # zasłania szczelinę pod sklepieniem
		_place(g, "wall_crown", Vector3(W, 0, -z), -90)
		if z >= 0.0:  # boazeria w części dla uczniów
			_place(g, "wainscot", Vector3(-W, 0, z), 90)
		if -z >= -4.0:
			_place(g, "wainscot", Vector3(W, 0, -z), -90)
	if not _potions:
		_place(g, "res://scenes/castle/kit/courtyard_view.tscn", Vector3.ZERO)  # dziedziniec za oknami
		_place(g, "res://scenes/castle/kit/window_backdrop.tscn", Vector3(-130.0, 40.0, -10.0), 90, 3.0)  # krajobraz nad dachami
	for c in [Vector3(-W - 0.7, 0, -L), Vector3(W, 0, -L), Vector3(-W - 0.7, 0, L + 0.7), Vector3(W, 0, L + 0.7)]:
		_place(g, "wall_corner", c)
	for z in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		_place(g, "pillar", Vector3(-W, 0, z), 90)
		_place(g, "pillar", Vector3(W, 0, z), -90)
		_place(g, "vault_rib_16", Vector3(0, 0, z))
	for i in 6:
		_place(g, "vault_16", Vector3(0, 0, -L + 4.0 + i * 4.0))
	_place(g, "vault_end_16", Vector3(0, 0, -L))
	_place(g, "vault_end_16", Vector3(0, 0, L), 180)
	for ix in 4:
		var x: float = -W + ix * 4.0
		for iz in 4:
			_place(g, "floor_stone", Vector3(x, 0, iz * 4.0))
		_place(g, "stage_floor", Vector3(x, 0, -8))
		_place(g, "stage_floor", Vector3(x, 0, -4))
		_place(g, "stage_edge", Vector3(x, 0, -4))
	_place(g, "stage_stairs", Vector3(0, 0, -4))
	_place(g, "tower_stairs", Vector3(6, STAGE_H, -10))
	_build_stains(g)


func _wall() -> String:
	return ["wall", "wall_b", "wall_c"][_rng.randi() % 3]


func _build_stains(g: Node3D) -> void:
	## Zacieki wilgoci na ścianach bocznych (płaskie quady z alfą tuż przed licem).
	var mat: Material = load("res://assets/materials/damp_stain.tres")
	for i in 10:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var z: float = _rng.randf_range(-L + 1.0, L - 1.0)
		if side < 0.0 and fposmod(z, 4.0) > 0.6 and fposmod(z, 4.0) < 3.4 and z > -8.0 and z < 8.0:
			continue  # okna po lewej
		var q: MeshInstance3D = MeshInstance3D.new()
		var quad: QuadMesh = QuadMesh.new()
		var sz: float = _rng.randf_range(0.8, 1.6)
		quad.size = Vector2(sz, sz * 2.0)
		q.mesh = quad
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.name = "DampStain"
		_add(g, q)
		q.position = Vector3(side * (W - 0.02), _rng.randf_range(4.8, 6.0), z)
		q.rotation_degrees.y = -90.0 * side


func _build_furniture(g: Node3D) -> void:
	if _potions:
		_build_potion_stations(g)
	else:
		_build_desks(g)
	_build_teacher_area(g)


func _build_desks(g: Node3D) -> void:
	var items: Array = ["book_closed", "book_open", "inkwell", "book_stack", "scroll", "candle"]
	var weights: Array = [3.0, 2.0, 2.0, 1.0, 2.0, 1.0]
	for x in [-5.2, -3.0, 3.0, 5.2]:  # przejście środkiem sali
		for z in [0.2, 1.9, 3.6, 5.3, 7.0, 8.7]:
			_place(g, "desk", Vector3(x, 0, z))
			_place(g, "bench", Vector3(x, 0, z + 0.85))
			var top: Rect2 = Rect2(x - 0.95, z - 0.25, 1.9, 0.5)
			_place_all(g, PropScatter.scatter(_rng, top, 0.8, items, _rng.randi_range(2, 4), 0.42, [], weights, 35.0))


func _build_teacher_area(g: Node3D) -> void:
	var s: float = STAGE_H
	_place(g, "teacher_desk", Vector3(-4.6, s, -7.2))
	_place(g, "teacher_chair", Vector3(-4.6, s, -8.2))
	_place(g, "chalkboard", Vector3(-4.6, s + 1.4, -L))
	_place(g, "res://scenes/castle/kit/fireplace_lit.tscn", Vector3(1.0, s, -L))
	_place(g, "bookshelf", Vector3(-1.6, s, -L))
	_place(g, "lectern", Vector3(-2.9, s, -10.6), 25)  # pulpit z księgą zaklęć
	_place(g, "bookshelf", Vector3(3.6, s, -L))
	_place(g, "side_table", Vector3(-6.7, s, -10.6))
	_place(g, "stool", Vector3(-5.8, s, -10.2))


func _build_props(g: Node3D) -> void:
	var top: float = STAGE_H + 0.86
	_place(g, "cauldron" if _potions else "globe", Vector3(-3.9, top, -7.35), 30, 0.35 if _potions else 1.0)
	_place(g, "book_stack", Vector3(-5.4, top, -7.1), 10)
	_place(g, "book_open", Vector3(-4.5, top, -6.95))
	_place(g, "potion_pink", Vector3(-5.0, top, -6.9))
	_place(g, "potion_green", Vector3(-4.85, top, -7.15))
	_place(g, "inkwell", Vector3(-4.05, top, -6.9))
	if _potions:
		_place(g, "mortar", Vector3(-6.7, STAGE_H + 0.745, -10.6), -20, 1.6)
		_place(g, "potion_green", Vector3(-6.45, STAGE_H + 0.745, -10.75))
	else:
		_place(g, "globe", Vector3(-6.7, STAGE_H + 0.745, -10.6), -20, 1.4)
	_place(g, "book_stack", Vector3(-6.3, STAGE_H, -6.8), 40)
	_place(g, "book_stack", Vector3(-6.3, STAGE_H + 0.18, -6.8), 75)
	_place(g, "book_stack", Vector3(-2.7, STAGE_H, -11.6), -15)
	var banners: Array = [["banner_green", Vector3(W, 6.3, -6), -90], ["banner_red", Vector3(W, 6.3, -2), -90],
		["banner_purple", Vector3(W, 6.3, 6), -90], ["banner_red", Vector3(-W, 6.3, 10), 90],
		["banner_green", Vector3(-W, 6.3, -6), 90], ["banner_purple", Vector3(-7.0, 6.3, -L), 0],
		["banner_green", Vector3(-W + 4.0, 6.3, L), 180], ["banner_purple", Vector3(W - 1.0, 6.3, L), 180]]
	for b in banners:
		_place(g, b[0], b[1], b[2])


func _build_lighting(g: Node3D) -> void:
	var torch: String = "res://scenes/castle/kit/torch_lit.tscn"
	for z in [-8.0, 0.0, 8.0]:
		_place(g, torch, Vector3(-W + 0.65, 3.4, z), 90)
		_place(g, torch, Vector3(W - 0.65, 3.4, z), -90)
	_place(g, torch, Vector3(-1.7, 2.6, L), 180)
	_place(g, torch, Vector3(1.7, 2.6, L), 180)
	_place(g, torch, Vector3(4.3, STAGE_H + 2.6, -L))
	var candle: String = "res://scenes/castle/kit/candle_lit.tscn"
	var top: float = STAGE_H + 0.86
	_place(g, candle, Vector3(-5.65, top, -7.45))
	_place(g, candle, Vector3(-3.55, top, -7.0))
	_place(g, candle, Vector3(-6.9, STAGE_H + 0.745, -10.35))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	sun.light_volumetric_fog_energy = 2.5
	if _potions:
		sun.set_script(load("res://scripts/visual/bake_only_light.gd"))
	_add(g, sun)
	sun.basis = Basis.looking_at(Vector3(1.0, -0.75, 0.12).normalized(), Vector3.UP)
	sun.position = Vector3(0, 10, 0)
	sun.light_energy = 1.9
	var lm: LightmapGI = LightmapGI.new()
	lm.name = "LightmapGI"  # wypal w edytorze: zaznacz węzeł -> Bake Lightmaps
	lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM
	lm.bounces = 3
	lm.directional = true
	var baked: String = _out.get_basename() + ".lmbake"
	if ResourceLoader.exists(baked):
		lm.light_data = load(baked)  # zachowaj ostatnie wypalenie
	_add(_root, lm)  # LightmapGI wypala tylko siatki pod swoim rodzicem -> musi być w korzeniu
	# Mgła tylko we wnętrzu: globalna mgła na zewnątrz łapie słońce i przecieka przez mury jasnymi smugami.
	var fog: FogVolume = FogVolume.new()
	fog.name = "InteriorFog"
	fog.size = Vector3(W * 2.0, 12.0, L * 2.0)
	fog.material = load("res://assets/materials/classroom_fog.tres")
	_add(g, fog)
	fog.position = Vector3(0, 6.0, 0)
	for z in [6.0, 2.0, -2.0, -10.0]:  # kurz w smugach słońca z okien
		_place(g, "res://scenes/castle/kit/dust_motes.tscn", Vector3(-5.0, 2.6 if z > -8.0 else 3.2, z - 0.8))
	var env: WorldEnvironment = WorldEnvironment.new()
	env.name = "WorldEnvironment"
	env.environment = load("res://assets/materials/classroom_environment.tres")
	if _potions:
		env.free()
	else:
		_add(g, env)


func _build_training(g: Node3D) -> void:
	_place(g, "res://scenes/castle/kit/rune_frame.tscn", Vector3(0.3, STAGE_H, -8.2))
	_place(g, "res://scenes/training/training_dummy.tscn", Vector3(-1.2, STAGE_H, -9.4), 10)
	_place(g, "res://scenes/training/training_dummy.tscn", Vector3(1.9, STAGE_H, -9.4), -10)


## Sala eliksirów: stanowiska uczniów jak w minigrze warzenia (brewing_station_prop.tscn) w miejscu ławek;
## pierwsze z lewej przy przejściu jest prawdziwe – [E] otwiera warzenie (BrewingSpot).
func _build_potion_stations(g: Node3D) -> void:
	for x in [-5.4, -2.9, 2.9, 5.4]:
		for z in [1.4, 4.8, 8.2]:
			_place(g, STATION_PROP, Vector3(x, 0, z))
	_build_jar_shelves(g)


## Półki ze słojami składników na prawej ścianie (między filarami).
func _build_jar_shelves(g: Node3D) -> void:
	var ings: Array = []
	for n in ["sunroot", "silverstem", "moon_petal", "glowmoss", "ember_ash"]:
		ings.append(load("res://data/potions/ingredients/%s.tres" % n))
	var tints: Array = [Color(0.9, 1.0, 0.95), Color(0.85, 0.95, 0.8), Color(0.95, 0.9, 0.8)]
	var wood: StandardMaterial3D = StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.27, 0.16)
	wood.roughness = 0.9
	var board: BoxMesh = BoxMesh.new()
	board.size = Vector3(0.34, 0.05, 2.6)
	board.material = wood
	var k: int = 0
	for z in [2.0, 6.0]:
		for y in [1.2, 1.75, 2.3]:
			var b: MeshInstance3D = MeshInstance3D.new()
			b.name = "JarShelf"
			b.mesh = board
			_add(g, b)
			b.position = Vector3(W - 0.17, y - 0.025, z)
			for j in 6:
				var jar: Node3D = DecorJar.new()
				jar.name = "DecorJar"
				jar.set("ingredient", ings[k % ings.size()])
				jar.set("glass_tint", tints[k % tints.size()])
				jar.set("fill", _rng.randf_range(0.5, 1.0))
				var h: float = _rng.randf_range(0.24, 0.34)
				jar.set("height", h)
				jar.set("radius", h * 0.4)
				_add(g, jar)
				jar.position = Vector3(W - 0.17, y, z - 1.05 + j * 0.42 + _rng.randf_range(-0.05, 0.05))
				k += 1


## Kocioł nauczyciela na podeście i wejście do warzenia ([E]) przy stanowisku ucznia.
func _build_brewing(g: Node3D) -> void:
	_place(g, "res://scenes/castle/kit/cauldron_brew.tscn", Vector3(0.3, STAGE_H, -8.2), 20, 1.7)
	_place(g, "res://scenes/brewing/brewing_spot.tscn", Vector3(-2.9, 0, 2.2)).name = "BrewingSpot"


func _build_markers(g: Node3D) -> void:
	## Punkty łączenia z resztą zamku (przyszłe korytarze / gabinet) i start gracza.
	var marks: Array = [["EntranceDoor", Vector3(0, 0, L + 0.7), 0.0], ["OfficeDoor", Vector3(6, STAGE_H + 1.6, -L - 0.7), 180.0],
		["PlayerSpawn", Vector3(0, 0, 10.0), 0.0]]
	for m in marks:
		var mk: Marker3D = Marker3D.new()
		mk.name = m[0]
		mk.position = m[1]
		mk.rotation_degrees.y = m[2]
		_add(g, mk)


func _place_all(g: Node3D, placements: Array) -> void:
	for e in placements:
		_place(g, e["name"], e["pos"], e["rot"])


func _on_wall(g: Node3D, item: String, side: String, along: float, y: float, off: float = 0.05, sc: float = 1.0) -> void:
	## Przedmiot przyścienny: side = left/right/back/front, along = z (boczne) lub x (tył/przód).
	match side:
		"left":
			_place(g, item, Vector3(-W + off, y, along), 90, sc)
		"right":
			_place(g, item, Vector3(W - off, y, along), -90, sc)
		"back":
			_place(g, item, Vector3(along, y, L - off), 180, sc)
		_:
			_place(g, item, Vector3(along, y, -L + off), 0, sc)


func _build_decor(g: Node3D) -> void:
	var s: float = STAGE_H
	# ściany
	_on_wall(g, "wall_shelf", "right", -2.0, 1.9)
	_on_wall(g, "wall_shelf", "left", -6.0, s + 1.6)
	_on_wall(g, "coat_rack", "back", 6.0, 1.75, 0.25)
	_on_wall(g, "grandfather_clock", "back", -6.2, 0.0, 0.26)
	_build_pictures(g)
	# sufit
	var chandelier: String = "res://scenes/castle/kit/chandelier_lit.tscn"
	for z in [-6.0, 2.0, 8.0]:
		_place(g, chandelier, Vector3(0, 5.2, z), 22.5)
	for x in [-4.5, 4.5]:
		_place(g, "res://scenes/castle/kit/lantern_lit.tscn", Vector3(x, 3.8, 4.0))
	# podłoga
	_place(g, "rug_runner", Vector3(0.0, 0.0, 11.4))
	_place(g, "chest", Vector3(-7.3, 0, 10.6), 90)
	_place(g, "chest", Vector3(-7.3, s, -8.6), 80)
	_place(g, "res://scenes/castle/kit/cauldron_brew.tscn", Vector3(-6.5, s, -5.2))
	_place(g, "plant_pot", Vector3(7.2, s, -4.7))
	_place(g, "plant_pot", Vector3(-1.7, 0, 11.2))
	_place(g, "plant_pot", Vector3(1.7, 0, 11.2), 40)
	_place(g, "telescope", Vector3(6.8, 0, 10.6), -120)
	_place(g, "scroll_basket", Vector3(-3.1, s, -8.2))
	# parapety okien (lewa ściana)
	_place(g, "plant_small", Vector3(-7.85, 1.15, 6.6))
	_place(g, "book_stack", Vector3(-7.85, 1.15, 1.4), 20)
	_place(g, "candle", Vector3(-7.85, 1.15, -2.6))
	_place(g, "plant_small", Vector3(-7.85, 1.15, -10.6), 60)
	# losowe drobiazgi przy ścianach
	var clutter: Array = ["book_stack", "scroll", "scroll_basket", "plant_small", "book_closed"]
	var cw: Array = [3.0, 3.0, 1.0, 1.0, 2.0]
	var pillars: Array = []
	for z in [-4.0, 0.0, 4.0, 8.0]:
		pillars.append(Rect2(6.7, z - 0.8, 1.3, 1.6))
	_place_all(g, PropScatter.scatter(_rng, Rect2(7.0, -3.3, 0.5, 12.6), 0.0, clutter, 5, 1.4, pillars, cw))
	_place_all(g, PropScatter.scatter(_rng, Rect2(-5.2, 11.1, 3.0, 0.4), 0.0, clutter, 3, 1.0, [], cw))
	_place_all(g, PropScatter.scatter(_rng, Rect2(-7.6, -11.5, 1.2, 1.5), s, ["book_stack", "scroll"], 2, 0.5))


func _build_pictures(g: Node3D) -> void:
	## Obrazy z assets/textures/decor: [plik, ściana, pozycja wzdłuż, dół obrazu (y), wysokość, przezroczysty]
	var s: float = STAGE_H
	var pics: Array = [
		["poster_potion_ingredients", "right", 10.0, 1.5, 1.5, false],
	] if _potions else [
		["portrait_headmaster", "right", 2.0, 1.5, 1.9, false],
		["portrait_professor_witch", "right", 6.0, 1.5, 1.9, false],
		["map_kingdom", "right", 10.0, 1.6, 1.3, false],
	]
	pics += [
		["painting_dragon", "right", -6.0, s + 1.0, 1.7, false],
		["star_chart_constellations", "left", 10.0, 1.9, 1.8, false],
		["portrait_headmaster_staff", "back", -4.0, 1.6, 1.9, false],
		["notice_board", "back", 3.6, 1.4, 1.2, false],
		["tapestry_wizards", "back", 3.6, 3.0, 2.4, false],
		["crest_academy", "back", 0.0, 4.3, 1.3, true],
		["poster_potion_ingredients" if _potions else "poster_wand_gestures", "front", -7.1, s + 1.2, 1.5, false],
		["painting_castle_cliff", "front", -1.6, s + 3.1, 1.8, false],
	]
	for p in pics:
		var pic: Node3D = _picture(p[0], p[4], p[5])
		_add(g, pic)
		for c in pic.get_children():
			c.owner = _root
		match p[1]:
			"left":
				pic.position = Vector3(-W, p[3], p[2])
				pic.rotation_degrees.y = 90
			"right":
				pic.position = Vector3(W, p[3], p[2])
				pic.rotation_degrees.y = -90
			"back":
				pic.position = Vector3(p[2], p[3], L)
				pic.rotation_degrees.y = 180
			_:
				pic.position = Vector3(p[2], p[3], -L)


func _picture(file: String, height: float, transparent: bool) -> Node3D:
	## Płaski obraz (rama jest namalowana) na cienkiej desce; dół-środek na licu ściany, przód w +Z.
	var tex: Texture2D = load("res://assets/textures/decor/%s.png" % file)
	var size: Vector2 = Vector2(height * tex.get_width() / tex.get_height(), height)
	var root: Node3D = Node3D.new()
	root.name = file.to_pascal_case()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 1.0
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	var quad: QuadMesh = QuadMesh.new()
	quad.size = size
	quad.material = mat
	var front: MeshInstance3D = MeshInstance3D.new()
	front.name = "Picture"
	front.mesh = quad
	front.position = Vector3(0, size.y * 0.5, 0.05)
	front.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC  # bez UV2: światło z sond lightmapy
	root.add_child(front)
	if not transparent:
		var board: BoxMesh = BoxMesh.new()
		board.size = Vector3(size.x * 0.98, size.y * 0.98, 0.045)
		var wood: StandardMaterial3D = StandardMaterial3D.new()
		wood.albedo_color = Color(0.22, 0.14, 0.08)
		board.material = wood
		var back: MeshInstance3D = MeshInstance3D.new()
		back.name = "Board"
		back.mesh = board
		back.position = Vector3(0, size.y * 0.5, 0.025)
		back.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(back)
	return root


## Odbicie lustrzane z -> -z bez odbijania samych elementów: T' = Mz * T * Rx(c), gdzie Rx(c) odbija element
## względem jego osi symetrii x = c (środek AABB siatek) – wynik to zwykły obrót, więc kolizje i normalne zostają poprawne.
func _mirror_all() -> void:
	for g in _root.get_children():
		if not g is Node3D:
			continue
		if g.get_child_count() > 0 and g.get_script() == null and g.get_class() == "Node3D":
			for c in g.get_children():
				if c is Node3D:
					_mirror(c)
		else:
			_mirror(g)


func _mirror(n: Node3D) -> void:
	var c: float = _center_x(n)
	var rx: Transform3D = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)), Vector3(2.0 * c, 0, 0))
	var mz: Transform3D = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3.ZERO)
	n.transform = mz * n.transform * rx


func _center_x(n: Node3D) -> float:
	var box: AABB = AABB()
	var first: bool = true
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	for mi in meshes:
		if (mi as MeshInstance3D).mesh == null:
			continue
		var t: Transform3D = Transform3D.IDENTITY
		var p: Node = mi
		while p != n:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return 0.0 if first else box.get_center().x
