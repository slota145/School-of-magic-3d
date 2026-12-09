# Łączy animacje z Tripo (retarget na rig Mixamo, GLB bez siatki) w jedną bibliotekę GLB jak pack_mixamo.py.
# Rig Tripo patrzy w +X -> obrót o -90° wokół Z (poza spoczynkowa i animacje razem).
# Użycie: blender -b -P pack_tripo_motion.py -- <out.glb> <nazwa=plik.glb>... [--in-place nazwa1,nazwa2]
# --in-place: usuwa liniowy dryf poziomy bioder (ruch robi kod).
import math
import sys
import bpy

args: list = sys.argv[sys.argv.index("--") + 1:]
in_place: set = set()
if "--in-place" in args:
	i = args.index("--in-place")
	in_place = set(args[i + 1].split(","))
	args = args[:i] + args[i + 2:]
out: str = args[0]
items: list = [a.split("=", 1) for a in args[1:]]


def _detrend(act) -> None:
	# Pozycja bioder w przestrzeni kości: kanał z dużą różnicą początek-koniec = dryf
	for fc in act.fcurves:
		if not (fc.data_path.endswith('"].location') and "Hips" in fc.data_path):
			continue
		k = fc.keyframe_points
		v0, v1, f0, f1 = k[0].co.y, k[-1].co.y, k[0].co.x, k[-1].co.x
		if abs(v1 - v0) > 0.1 and f1 > f0:
			for p in k:
				d = (v1 - v0) * (p.co.x - f0) / (f1 - f0)
				p.co.y -= d; p.handle_left.y -= d; p.handle_right.y -= d


bpy.ops.wm.read_factory_settings(use_empty=True)
main_arm = None
for name, path in items:
	before = set(bpy.data.objects)
	bpy.ops.import_scene.gltf(filepath=path)
	new = [o for o in bpy.data.objects if o not in before]
	arm = [o for o in new if o.type == "ARMATURE"][0]
	act = arm.animation_data.action
	act.name = name
	act.use_fake_user = True
	if name in in_place:
		_detrend(act)
	if main_arm is None:
		main_arm = arm
		new.remove(arm)
	for o in new:
		bpy.data.objects.remove(o, do_unlink=True)

# Obrót całego rigu: animacja kości jest względem spoczynku, więc idzie za nim
bpy.context.view_layer.objects.active = main_arm
main_arm.select_set(True)
main_arm.rotation_mode = "XYZ"
main_arm.rotation_euler = (0.0, 0.0, math.radians(-90.0))
bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)

main_arm.animation_data.action = None
for act in bpy.data.actions:
	tr = main_arm.animation_data.nla_tracks.new(); tr.name = act.name
	tr.strips.new(act.name, int(act.frame_range[0]), act)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animation_mode="NLA_TRACKS",
	export_force_sampling=True, export_skins=True, export_def_bones=False)
print("PACK_OK", out, [a.name for a in bpy.data.actions])
