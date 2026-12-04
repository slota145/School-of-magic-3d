# Wypalanie ambient occlusion do kolorów wierzchołków (Cycles) – ciemniejsze kąty i styki.
import bmesh
import bpy

AO_MIN: float = 0.38      # najciemniejsza wartość po przemapowaniu (żeby nie było czarnych plam)
MAX_EDGE: float = 0.35    # zagęszczenie siatki: AO jest interpolowane między wierzchołkami


def _densify(o: bpy.types.Object) -> None:
	bm = bmesh.new()
	bm.from_mesh(o.data)
	ngons = [f for f in bm.faces if len(f.verts) > 4]
	if ngons:
		bmesh.ops.triangulate(bm, faces=ngons)
	for _ in range(6):
		long_edges = [e for e in bm.edges if e.calc_length() > MAX_EDGE]
		if not long_edges:
			break
		bmesh.ops.subdivide_edges(bm, edges=long_edges, cuts=1, use_grid_fill=True)
	bm.to_mesh(o.data)
	bm.free()


def _helper(verts: list) -> bpy.types.Object:
	me = bpy.data.meshes.new("ao_helper")
	me.from_pydata(verts, [], [(0, 1, 2, 3)])
	o = bpy.data.objects.new("ao_helper", me)
	bpy.context.collection.objects.link(o)
	return o


def bake(o: bpy.types.Object, mode: str = "ground", distance: float = 0.7, samples: int = 24) -> None:
	"""mode: ground (podłoga z=0), wall (podłoga + ściana y=0 za przedmiotem), none."""
	if mode == "none":
		return
	_densify(o)
	helpers = [_helper([(-30, -30, -0.001), (30, -30, -0.001), (30, 30, -0.001), (-30, 30, -0.001)])]
	if mode == "wall":
		helpers.append(_helper([(-30, 0.001, -1), (30, 0.001, -1), (30, 0.001, 30), (-30, 0.001, 30)]))
	sc = bpy.context.scene
	sc.render.engine = "CYCLES"
	sc.cycles.samples = samples
	sc.cycles.device = "CPU"
	sc.render.bake.target = "VERTEX_COLORS"
	if sc.world is None:
		sc.world = bpy.data.worlds.new("World")
	sc.world.light_settings.distance = distance
	me = o.data
	ca = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
	me.color_attributes.active_color = ca
	bpy.ops.object.select_all(action="DESELECT")
	o.select_set(True)
	bpy.context.view_layer.objects.active = o
	bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
	for d in ca.data:
		c = d.color
		v = AO_MIN + (1.0 - AO_MIN) * c[0]
		d.color = (v, v, v, 1.0)
	for h in helpers:
		bpy.data.objects.remove(h)
