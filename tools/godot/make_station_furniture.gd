extends SceneTree
## Meble stanowiska warzenia (z prostych brył, drewno z kitu zamku):
##   scenes/brewing/ingredient_rack.tscn – stojak schodkowy: z przodu uchwyt na fiolki (lokalnie z 0.11..0.21),
##     środkowa półka na słoje (blat y 0.125, z -0.06..0.11), tylna na butelki (blat y 0.275, z -0.22..-0.06);
##     szerokość x -0.35..0.35, początek na blacie biurka.
##   scenes/brewing/book_stand.tscn – pulpit pod księgę pochylony o STAND_DEG ku użytkownikowi (+Z);
##     księgę kładzie się w (0, STAND_TOP, 0) z obrotem x = STAND_DEG.
## Uruchom: godot --headless -s tools/godot/make_station_furniture.gd

const WOOD: String = "res://assets/textures/castle/wood.png"
const STAND_DEG: float = 28.0
const STAND_TOP: float = 0.1

var _light: StandardMaterial3D
var _dark: StandardMaterial3D


func _init() -> void:
	_light = _wood(Color(0.78, 0.55, 0.36))
	_dark = _wood(Color(0.5, 0.33, 0.2))
	_save(_rack(), "res://scenes/brewing/ingredient_rack.tscn")
	_save(_stand(), "res://scenes/brewing/book_stand.tscn")
	quit()


func _rack() -> Node3D:
	var r: Node3D = Node3D.new()
	r.name = "IngredientRack"
	# stopnie (pełne bloki) i blaty z lekkim nawisem
	_box(r, "StepJars", Vector3(-0.34, 0.0, -0.06), Vector3(0.34, 0.11, 0.1), _dark)
	_box(r, "DeckJars", Vector3(-0.35, 0.11, -0.06), Vector3(0.35, 0.125, 0.115), _light)
	_box(r, "StepBottles", Vector3(-0.34, 0.0, -0.22), Vector3(0.34, 0.26, -0.06), _dark)
	_box(r, "DeckBottles", Vector3(-0.35, 0.26, -0.225), Vector3(0.35, 0.275, -0.055), _light)
	_box(r, "Back", Vector3(-0.35, 0.275, -0.225), Vector3(0.35, 0.36, -0.21), _light)
	for sx in [-1.0, 1.0]:  # boki ze schodkowym profilem
		var x0: float = sx * 0.35
		var x1: float = sx * 0.365
		_box(r, "SideLow", Vector3(minf(x0, x1), 0.0, -0.06), Vector3(maxf(x0, x1), 0.14, 0.215), _light)
		_box(r, "SideHigh", Vector3(minf(x0, x1), 0.0, -0.225), Vector3(maxf(x0, x1), 0.38, -0.06), _light)
	# uchwyt na fiolki: dno, listwa z otworami (szczeliny między klockami) i słupki
	_box(r, "VialBase", Vector3(-0.35, 0.0, 0.11), Vector3(0.35, 0.012, 0.215), _light)
	var holes: Array = [-0.22, -0.07, 0.08, 0.23]
	var x: float = -0.35
	for h in holes:
		_box(r, "VialBar", Vector3(x, 0.06, 0.12), Vector3(h - 0.024, 0.075, 0.2), _light)
		x = h + 0.024
	_box(r, "VialBar", Vector3(x, 0.06, 0.12), Vector3(0.35, 0.075, 0.2), _light)
	for h in holes:  # przód i tył otworu
		_box(r, "VialRim", Vector3(h - 0.024, 0.06, 0.12), Vector3(h + 0.024, 0.075, 0.136), _light)
		_box(r, "VialRim", Vector3(h - 0.024, 0.06, 0.184), Vector3(h + 0.024, 0.075, 0.2), _light)
	return r


func _stand() -> Node3D:
	var r: Node3D = Node3D.new()
	r.name = "BookStand"
	var a: float = deg_to_rad(STAND_DEG)
	_box(r, "Base", Vector3(-0.17, 0.0, -0.14), Vector3(0.17, 0.012, 0.14), _dark)
	var board: MeshInstance3D = _box(r, "Board", Vector3(-0.24, -0.012, -0.155), Vector3(0.24, 0.0, 0.155), _light)
	board.position.y += STAND_TOP
	board.rotation.x = a
	var lip: MeshInstance3D = _box(r, "Lip", Vector3(-0.24, 0.0, 0.0), Vector3(0.24, 0.035, 0.015), _dark)
	lip.position = Vector3(0, STAND_TOP + sin(-a) * 0.0 - sin(a) * 0.155, cos(a) * 0.155)
	lip.rotation.x = a
	var back_z: float = -cos(a) * 0.14
	var back_y: float = STAND_TOP + sin(a) * 0.14
	_box(r, "Strut", Vector3(-0.15, 0.0, back_z - 0.008), Vector3(0.15, back_y - 0.01, back_z + 0.008), _dark)
	return r


func _box(parent: Node3D, n: String, a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = (b - a).abs()
	mesh.material = mat
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.position = (a + b) * 0.5
	parent.add_child(mi, true)
	mi.owner = parent
	return mi


func _wood(tint: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_texture = load(WOOD)
	m.albedo_color = tint
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(3.0, 3.0, 3.0)
	m.roughness = 0.85
	return m


func _save(root: Node3D, path: String) -> void:
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print("BUILD ", path, " err=", err)
	root.free()
