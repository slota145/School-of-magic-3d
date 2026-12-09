class_name NpcSpot
extends Marker3D
## Miejsce NPC: w grze tworzy postać (poza wypalanymi scenami – NPC nie trafia do lightmap).
## Strój: `outfit` albo losowy z `outfit_pool`; z `walk_path` – spaceruje (NpcWalker).

@export var npc_scene: PackedScene
@export var base_animation: StringName = &"basic/idle"
@export var lines: NpcLines
@export var outfit: Texture2D
@export var outfit_pool: Array[Texture2D] = []
@export var gestures: Array[StringName] = []
@export var turn_to_player: bool = true
## Postać z wyciągniętą różdżką (postawa do rzucania).
@export var wand_drawn: bool = false
@export_range(0.0, 0.2) var scale_jitter: float = 0.04
@export_group("Walk")
@export var walk_path: Path3D
@export_range(0.0, 1.0) var walk_start: float = 0.0
@export var walk_forward: bool = true
@export var walk_lane: float = 0.6

## Utworzona postać (po _ready).
var npc: Npc


func _ready() -> void:
	npc = npc_scene.instantiate() as Npc
	npc.base_animation = &"basic/walk" if walk_path else base_animation
	npc.lines = lines
	npc.outfit = outfit if outfit else (outfit_pool.pick_random() if not outfit_pool.is_empty() else null)
	npc.gestures = gestures
	npc.turn_to_player = turn_to_player
	npc.wand_drawn = wand_drawn
	npc.scale = Vector3.ONE * (1.0 + randf_range(-scale_jitter, scale_jitter))
	if walk_path:
		var walker: NpcWalker = NpcWalker.new()
		walker.npc = npc
		walker.path = walk_path
		walker.start = walk_start
		walker.forward = walk_forward
		walker.lane = walk_lane
		npc.add_child(walker)
	add_child(npc)
