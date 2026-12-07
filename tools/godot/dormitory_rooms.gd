extends RefCounted
## Wyposażenie i światła pokoi dormitorium (układ: build_dormitory.gd).
## Przyścienne elementy kitu: tył w z=0 lokalnie, wystają w +z (rot 0 = na licu patrzącym w +z).

const PLAYER_BED: String = "res://scenes/dormitory/player_bed.tscn"
const KIT_SCENES: String = "res://scenes/castle/kit/"
const TORCH: String = KIT_SCENES + "torch_lit.tscn"
const CANDLE: String = KIT_SCENES + "candle_lit.tscn"
const LANTERN: String = KIT_SCENES + "lantern_short_lit.tscn"
const CHANDELIER: String = KIT_SCENES + "chandelier_short_lit.tscn"
const FH: float = 3.7
const UP_CEIL: float = 7.05
## Swobodne ustawienie ruchomych mebli: [przesunięcie w m, obrót w stopniach] – żeby nie stały „od linijki”.
const LOOSE: Dictionary = {
	"chair": [0.16, 24.0], "pouf": [0.14, 40.0], "armchair": [0.12, 16.0], "sofa": [0.08, 7.0],
	"round_table": [0.06, 40.0], "game_table": [0.06, 10.0], "side_table": [0.06, 25.0], "chest": [0.05, 8.0],
	"floor_cushions": [0.08, 25.0], "log_basket": [0.05, 30.0], "book_stack": [0.02, 25.0], "book_open": [0.02, 15.0],
	"rug_square": [0.05, 3.0], "desk": [0.03, 2.5], "globe": [0.03, 40.0], "scroll_basket": [0.04, 30.0], "dresser": [0.02, 1.5],
}

var _b: RefCounted
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(builder: RefCounted) -> void:
	_b = builder
	_rng.seed = 7


func build() -> void:
	_common_room(_b.group("CommonRoom"))
	_reading_room(_b.group("ReadingRoom"))
	_game_room(_b.group("GameRoom"))
	_corridor(_b.group("Corridor"))
	_bedroom(_b.group("Bedroom"))


func _p(g: Node, res: String, x: float, y: float, z: float, rot: float = 0.0, sc: Vector3 = Vector3.ONE) -> Node3D:
	if LOOSE.has(res):
		var j: Array = LOOSE[res]
		x += _rng.randf_range(-j[0], j[0])
		z += _rng.randf_range(-j[0], j[0])
		rot += _rng.randf_range(-j[1], j[1])
	return _b.place(g, res, Vector3(x, y, z), rot, sc)


# --- parter: pokój wspólny (z 0..-12.45) --------------------------------------------------------

func _common_room(g: Node3D) -> void:
	_p(g, KIT_SCENES + "fireplace_low_lit.tscn", -8.0, 0, -6.0, 90)
	_p(g, "rug_square", -4.6, 0.005, -6.0, 90)
	# kącik przy kominku: trzy sofy w podkowę, fotele w narożnikach
	_p(g, "sofa", -2.5, 0, -6.0, -90)
	_p(g, "sofa", -4.7, 0, -3.4, 180)
	_p(g, "sofa", -4.7, 0, -8.6)
	_p(g, "armchair", -6.9, 0, -3.0, 160)
	_p(g, "armchair", -6.9, 0, -9.0, 20)
	_p(g, "side_table", -2.6, 0, -3.5)
	_p(g, CANDLE, -2.6, 0.745, -3.5)
	_p(g, "side_table", -2.6, 0, -8.5)
	_p(g, CANDLE, -2.6, 0.745, -8.5)
	_p(g, "log_basket", -7.3, 0, -4.4)
	_p(g, "floor_cushions", -1.0, 0.01, -11.2, 30)
	# stoły do nauki
	for c in [Vector2(2.6, -6.2), Vector2(2.6, -9.9), Vector2(4.6, -2.6)]:
		_table_with_chairs(g, c, 4, 0.85)
	_p(g, "book_stack", 2.4, 0.77, -6.0, 20)
	_p(g, "book_open", 2.9, 0.77, -6.5, -60)
	_p(g, "book_open", 2.3, 0.77, -9.7, 40)
	_p(g, "bookshelf", 8.0, 0, -2.2, -90)
	_p(g, "res://scenes/dormitory/timetable_board.tscn", 5.2, 1.2, 0.0, 180).name = "TimetableBoard"
	_p(g, "coat_rack", -4.5, 1.9, -0.05, 180)
	_p(g, "grandfather_clock", -6.0, 0, -12.41)
	_p(g, "chest", 5.4, 0, -11.9)
	_p(g, "plant_pot", -7.3, 0, -11.8)
	_p(g, "banner_house", 5.4, 3.15, -12.4)
	_p(g, "banner_house", -6.0, 3.15, -0.05, 180)
	for z in [-2.6, -9.6]:
		_p(g, TORCH, -7.95, 2.1, z, 90)
	_p(g, TORCH, 3.0, 2.1, -0.05, 180)
	_p(g, CHANDELIER, 0.0, 2.55, -6.2, 22.5)


func _table_with_chairs(g: Node3D, c: Vector2, n: int, r: float) -> void:
	_p(g, "round_table", c.x, 0, c.y)
	_p(g, CANDLE, c.x + 0.15, 0.77, c.y + 0.1)
	for i in n:
		var a: float = 360.0 * i / n
		var d: Vector3 = Vector3(0, 0, r).rotated(Vector3.UP, deg_to_rad(a))
		_p(g, "chair", c.x + d.x, 0, c.y + d.z, a + 180.0)


# --- parter: czytelnia (x -8..0, z -12.7..-24.7) ------------------------------------------------

func _reading_room(g: Node3D) -> void:
	for z in [-14.6, -18.4]:
		_p(g, "bookshelf", -8.0, 0, z, 90)
	_p(g, "rug_square", -4.0, 0.005, -18.6, 90)
	_p(g, "desk", -4.0, 0, -18.6, 90)
	for z in [-19.3, -17.9]:
		_p(g, "chair", -3.2, 0, z, -90)
		_p(g, "chair", -4.8, 0, z, 90)
	_p(g, "book_stack", -4.0, 0.8, -19.0, 15)
	_p(g, "book_open", -3.9, 0.8, -18.2, -80)
	_p(g, CANDLE, -4.1, 0.8, -18.6)
	_p(g, "armchair", -6.6, 0, -23.3, 145)
	_p(g, "side_table", -7.3, 0, -22.2)
	_p(g, CANDLE, -7.3, 0.745, -22.2)
	_p(g, "globe", -1.2, 0, -23.6)
	_p(g, "star_chart", -0.17, 1.0, -22.6, -90)
	_p(g, "scroll_basket", -1.0, 0, -13.4)
	_p(g, "plant_small", -7.4, 0, -13.3)
	_p(g, LANTERN, -4.0, 2.5, -15.0)
	_p(g, LANTERN, -4.0, 2.5, -21.8)


# --- parter: pokój gier (x 0..8, z -12.7..-24.7) ------------------------------------------------

func _game_room(g: Node3D) -> void:
	# szachy: trzy stoliki z parą krzeseł
	_p(g, "rug_square", 3.7, 0.005, -15.2)
	for c in [Vector2(2.4, -15.2), Vector2(5.0, -15.2), Vector2(2.4, -21.4)]:
		_p(g, "game_table", c.x, 0, c.y)
		_p(g, "chair", c.x, 0, c.y + 0.65, 180)
		_p(g, "chair", c.x, 0, c.y - 0.65)
	# kącik wypoczynkowy: dwie sofy naprzeciw siebie
	_p(g, "rug_square", 6.0, 0.005, -19.4, 90)
	_p(g, "sofa", 7.4, 0, -19.4, -90)
	_p(g, "sofa", 4.6, 0, -19.4, 90)
	_p(g, "armchair", 6.0, 0, -17.6, 180)
	_p(g, "side_table", 6.0, 0, -19.4)
	_p(g, CANDLE, 6.0, 0.745, -19.4)
	_table_with_chairs(g, Vector2(5.6, -22.9), 4, 0.85)
	_p(g, "floor_cushions", 1.2, 0.01, -23.6, -20)
	_p(g, "dresser", 0.42, 0, -14.4, 90)
	_p(g, "wall_shelf", 0.17, 1.6, -22.4, 90)
	_p(g, "banner_house", 7.95, 3.15, -20.8, -90)
	_p(g, "plant_pot", 7.3, 0, -24.0)
	_p(g, LANTERN, 3.7, 2.5, -15.2)
	_p(g, LANTERN, 4.0, 2.5, -21.4)
	_p(g, TORCH, 7.95, 2.1, -23.0, -90)


# --- piętro: korytarz (z -9.45..-12.45) ---------------------------------------------------------

func _corridor(g: Node3D) -> void:
	_p(g, "rug_runner", 6.2, FH + 0.005, -10.95, 90, Vector3(1, 1, 12.6 / 13.0))
	_p(g, "portrait_a", 0.4, FH + 1.5, -9.49, 180)
	_p(g, "portrait_b", -6.0, FH + 1.5, -12.41)
	_p(g, "portrait_c", 6.0, FH + 1.5, -12.41)
	_p(g, "bench", 5.9, FH, -12.0)
	_p(g, "plant_pot", -7.3, FH, -10.95)
	_p(g, "banner_house", -7.95, FH + 3.1, -10.95, 90)
	for x in [-4.0, 0.0, 4.0]:
		_p(g, LANTERN, x, UP_CEIL - 0.95, -10.95)


# --- piętro: sypialnia gracza (x -8..0, z -12.7..-24.7) ----------------------------------------

func _bedroom(g: Node3D) -> void:
	var y: float = FH
	for i in 2:
		var z: float = [-15.6, -20.2][i]
		for side in [-1.0, 1.0]:
			var x: float = -6.85 if side < 0.0 else -1.3
			var rot: float = 90.0 if side < 0.0 else -90.0  # wezgłowie przy ścianie
			if side < 0.0 and i == 0:
				_p(g, PLAYER_BED, x, y, z, rot).name = "PlayerBed"
			else:
				_p(g, "bed_canopy", x, y, z, rot)
			_p(g, "chest", x - side * 1.55, y, z, rot)
	for x in [-7.4, -0.75]:
		_p(g, "side_table", x, y, -17.9)
		_p(g, CANDLE, x, y + 0.745, -17.9)
	_p(g, "rug_square", -4.0, y + 0.005, -17.9, 90, Vector3(1.5, 1, 1))
	_p(g, "wardrobe", -4.0, y, -24.25)
	_p(g, "wardrobe", -6.3, y, -13.05, 180)
	_p(g, "washstand", -4.4, y, -12.98, 180)
	_p(g, "dresser", -0.45, y, -23.0, -90)
	_p(g, "pouf", -5.6, y, -23.3)
	_p(g, "plant_small", -7.4, y, -24.0)
	for x in [-6.0, -2.0]:
		_p(g, "curtains", x, y + 2.95, -24.58)
	_p(g, "banner_house", -0.17, y + 3.0, -17.9, -90)
	_p(g, "banner_house", -7.95, y + 3.0, -17.9, 90)
	_p(g, CHANDELIER, -4.0, UP_CEIL - 1.25, -17.9, 22.5)
