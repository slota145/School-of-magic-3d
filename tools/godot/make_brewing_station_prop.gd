extends SceneTree
## Buduje scenes/brewing/brewing_station_prop.tscn – nieinteraktywną kopię stanowiska z minigry warzenia
## (brewing_station.tscn: biurko, kociołek nad ogniem, przybory, słoje, fiolki i butelki) do ustawiania w sali eliksirów.
## Bez skryptów, kolizji, kamery i świateł sceny; słoje jako DecorJar. Ogień i bąbelki włączone.
## Uruchom ponownie po zmianach stanowiska: godot --headless -s tools/godot/make_brewing_station_prop.gd

const SRC: String = "res://scenes/brewing/brewing_station.tscn"
const OUT: String = "res://scenes/brewing/brewing_station_prop.tscn"
const SKIP: Array[String] = ["Floor", "Wall", "Zone", "RecipeBook"]

var _root: Node3D


func _init() -> void:
	var station: Node = (load(SRC) as PackedScene).instantiate()
	_root = Node3D.new()
	_root.name = "BrewingStationProp"
	for c in station.get_node("Props").get_children():
		_copy(c, _root)
	for jar in station.get_node("Jars").get_children():
		var d: Node3D = DecorJar.new()
		d.name = jar.name
		d.transform = jar.transform
		d.ingredient = jar.get("ingredient")
		d.radius = jar.get("jar_radius")
		d.height = jar.get("jar_height")
		_add(_root, d)
	for v in station.get_node("Liquids").get_children():  # fiolki, butelki, menzurka – bez interakcji
		var l: Area3D = (load(v.scene_file_path) as PackedScene).instantiate()
		l.name = v.name
		l.transform = v.transform
		if v.get("ingredient") != null:
			l.set("ingredient", v.get("ingredient"))
		l.collision_layer = 0
		l.process_mode = Node.PROCESS_MODE_DISABLED
		_add(_root, l)
	_tune()
	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("BUILD ", OUT, " err=", err)
	station.free()
	_root.free()
	quit(err)


func _copy(src: Node, parent: Node) -> void:
	if src.name in SKIP or src is CollisionShape3D:
		return
	var dst: Node
	if src.scene_file_path != "":
		dst = (load(src.scene_file_path) as PackedScene).instantiate()
		dst.transform = src.transform
		dst.name = src.name
		_add(parent, dst)
		return
	if src is CollisionObject3D:
		dst = Node3D.new()
		dst.transform = (src as Node3D).transform
	else:
		dst = src.duplicate(0)
		for c in dst.get_children():
			dst.remove_child(c)
			c.free()
		dst.set_script(null)
	dst.name = src.name
	_add(parent, dst)
	for c in src.get_children():
		_copy(c, dst)


## Stanowisko „w trakcie warzenia”: ogień, bąbelki i para.
func _tune() -> void:
	var light: OmniLight3D = _root.get_node("Fire/Light")
	light.light_energy = 0.8
	light.omni_range = 1.4
	for p in ["Fire/Flames", "Cauldron/Bubbles", "Cauldron/Steam"]:
		(_root.get_node(p) as CPUParticles3D).emitting = true


func _add(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = _root
