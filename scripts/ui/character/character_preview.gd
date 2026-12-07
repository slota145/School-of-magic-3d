class_name CharacterPreview
extends SubViewportContainer
## Podgląd postaci gracza w 3D (osobny świat w SubViewport): model w pozie spoczynkowej,
## obracany przeciąganiem myszą; po puszczeniu wolno wraca do obrotu automatycznego.

@export var model_scene: PackedScene = preload("res://scenes/player/student_model.tscn")
@export var camera_position: Vector3 = Vector3(0, 1.05, 3.1)
@export var look_at_point: Vector3 = Vector3(0, 0.95, 0)
@export var fov: float = 32.0
@export var drag_speed: float = 0.012
@export var idle_spin: float = 0.25  # rad/s
@export var background: Color = Color(0.16, 0.12, 0.1)
## Strój domu gracza (false = tylko `outfit.show_house()`).
@export var follow_player_house: bool = true

var model: Node3D
var outfit: HouseOutfit

var _dragging: bool = false


func _ready() -> void:
	stretch = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.68, 0.6)
	env.ambient_light_energy = 0.6
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 35, 0)
	key.light_color = Color(1.0, 0.9, 0.75)
	vp.add_child(key)
	var rim: OmniLight3D = OmniLight3D.new()
	rim.position = Vector3(-1.2, 2.0, -1.5)
	rim.light_color = Color(1.0, 0.75, 0.45)
	rim.light_energy = 2.0
	rim.omni_range = 5.0
	vp.add_child(rim)
	var cam: Camera3D = Camera3D.new()
	cam.fov = fov
	vp.add_child(cam)
	cam.look_at_from_position(camera_position, look_at_point)
	model = model_scene.instantiate()
	vp.add_child(model)
	outfit = HouseOutfit.new()
	outfit.target = model
	outfit.follow_player = follow_player_house
	model.add_child(outfit)


func _process(delta: float) -> void:
	if model and not _dragging:
		model.rotation.y += idle_spin * delta


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		accept_event()
	elif event is InputEventMouseMotion and _dragging and model:
		model.rotation.y += event.relative.x * drag_speed
		accept_event()
