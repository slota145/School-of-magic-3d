# Łączy animacje Mixamo (FBX) w jeden GLB: sam szkielet + akcje, bez siatek.
# Użycie: blender -b -P pack_mixamo.py -- <out.glb> <nazwa=plik.fbx>... [--in-place nazwa1,nazwa2]
# --in-place: usuwa dryf poziomy bioder (postać animuje się w miejscu, ruch robi kod).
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

bpy.ops.wm.read_factory_settings(use_empty=True)
main_arm = None
for name, path in items:
	before = set(bpy.data.objects)
	bpy.ops.import_scene.fbx(filepath=path)
	new = [o for o in bpy.data.objects if o not in before]
	arm = [o for o in new if o.type == "ARMATURE"][0]
	act = arm.animation_data.action
	act.name = name
	if name in in_place:
		for fc in act.fcurves:
			if fc.data_path.endswith('"].location') and "Hips" in fc.data_path:
				k = fc.keyframe_points; v0, v1 = k[0].co.y, k[-1].co.y
				f0, f1 = k[0].co.x, k[-1].co.x
				if abs(v1 - v0) > 5.0:  # w cm; pion nie dryfuje, więc zostaje
					for p in k:
						d = (v1 - v0) * (p.co.x - f0) / (f1 - f0)
						p.co.y -= d; p.handle_left.y -= d; p.handle_right.y -= d
	act.use_fake_user = True
	if main_arm is None:
		main_arm = arm
		new.remove(arm)
	for o in new:
		bpy.data.objects.remove(o, do_unlink=True)

# Każda akcja jako ścieżka NLA, żeby eksporter zapisał wszystkie
main_arm.animation_data.action = None
for act in bpy.data.actions:
	tr = main_arm.animation_data.nla_tracks.new(); tr.name = act.name
	tr.strips.new(act.name, int(act.frame_range[0]), act)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animation_mode="NLA_TRACKS",
	export_force_sampling=True, export_skins=True, export_def_bones=False)
print("PACK_OK", out, [a.name for a in bpy.data.actions])
