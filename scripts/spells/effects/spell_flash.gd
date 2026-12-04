class_name SpellFlash
extends OmniLight3D
## Krótki błysk światła (zgasza się sam): rzucenie zaklęcia, trafienie, blokada.


static func spawn(parent: Node, pos: Vector3, color: Color, energy: float, radius: float,
		time: float, shadows: bool = false) -> SpellFlash:
	var flash: SpellFlash = SpellFlash.new()
	flash.light_color = color
	flash.light_energy = energy
	flash.omni_range = radius
	flash.shadow_enabled = shadows
	parent.add_child(flash)
	flash.global_position = pos
	var tw: Tween = flash.create_tween()
	tw.tween_property(flash, "light_energy", 0.0, time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_callback(flash.queue_free)
	return flash
