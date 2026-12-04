class_name PracticeBall
extends RigidBody3D
## Magiczna piłka ćwiczebna: leci, odbija się, po czasie znika. Grupa "projectile" (pod tarczę).

signal hit_body(body: Node)

@export var lifetime: float = 6.0
@export var fade_time: float = 0.4
@export var damage: float = 12.0
## Poniżej tej prędkości piłka już nie rani (toczy się/odbita).
@export var min_damage_speed: float = 3.0

## Zużyta: już trafiła albo została odbita zasłoną.
var spent: bool = false

var _last_velocity: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"projectile")
	contact_monitor = true
	max_contacts_reported = 2
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(_vanish)


func _physics_process(_delta: float) -> void:
	_last_velocity = linear_velocity  # prędkość sprzed zderzenia (body_entered przychodzi po odbiciu)


func _on_body_entered(body: Node) -> void:
	if not spent and body.has_method(&"take_hit") and _last_velocity.length() >= min_damage_speed:
		spent = true
		body.take_hit(damage, _last_velocity.normalized())
	hit_body.emit(body)


func _vanish() -> void:
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, fade_time)
	tw.tween_callback(queue_free)
