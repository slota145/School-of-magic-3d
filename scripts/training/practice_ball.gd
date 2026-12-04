class_name PracticeBall
extends RigidBody3D
## Magiczna piłka ćwiczebna: leci, odbija się, po czasie znika. Grupa "projectile" (pod tarczę).

signal hit_body(body: Node)

@export var lifetime: float = 6.0
@export var fade_time: float = 0.4


func _ready() -> void:
	add_to_group(&"projectile")
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(func(b: Node) -> void: hit_body.emit(b))
	get_tree().create_timer(lifetime).timeout.connect(_vanish)


func _vanish() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, fade_time)
	tw.tween_callback(queue_free)
