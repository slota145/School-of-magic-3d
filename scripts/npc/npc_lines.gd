class_name NpcLines
extends Resource
## Kwestie NPC wypowiadane po [E] (losowo, bez powtórzenia tej samej dwa razy z rzędu).

@export var lines: Array[String] = []

var _last: int = -1


func pick() -> String:
	if lines.is_empty():
		return ""
	var i: int = randi() % lines.size()
	if i == _last and lines.size() > 1:
		i = (i + 1) % lines.size()
	_last = i
	return lines[i]
