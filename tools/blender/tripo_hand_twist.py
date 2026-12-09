# Postać z Tripo (GLB z rigiem Mixamo): obraca dłonie wokół ich własnej osi (nadgarstek -> nasada środkowego palca),
# żeby wnętrze dłoni patrzyło na tułów (kciuk do przodu). Kąt liczony z normalnej dłoni w rigu; poza rigu
# z obrotem staje się spoczynkową, siatka zdeformowana jej wagami. Głowy kości Hand/HandMiddle1 bez zmian (tripo_joints.py).
# blender -b -P tripo_hand_twist.py -- <in.glb> <out.glb> [min_stopni=15]
import bpy, sys, math
from mathutils import Matrix, Vector
a = sys.argv[sys.argv.index("--") + 1:]
MIN_DEG = float(a[2]) if len(a) > 2 else 15.0
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a[0])
arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
if arm is None:  # model bez rigu: bez zmian
	bpy.ops.export_scene.gltf(filepath=a[1], export_format="GLB", export_image_format="AUTO")
	print("HAND_TWIST_OK 0 (no armature)"); sys.exit(0)
mesh = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
mw = arm.matrix_world


def head(n: str) -> Vector:
	return mw @ arm.data.bones["mixamorig:" + n].head_local


def need_angle(s: str) -> float:
	# kąt (wokół osi dłoni) przenoszący normalną wnętrza dłoni na kierunek do tułowia
	w = head(s + "Hand")
	axis = (head(s + "HandMiddle1") - w).normalized()
	side = 1.0 if w.x > 0 else -1.0
	across = head(s + "HandIndex1") - head(s + "HandPinky1")
	palm = axis.cross(across) if side > 0 else across.cross(axis)  # wnętrze dłoni
	palm = (palm - axis * palm.dot(axis)).normalized()
	med = Vector((-side, 0.0, 0.0))
	med = (med - axis * med.dot(axis)).normalized()
	return math.degrees(math.atan2(axis.dot(palm.cross(med)), palm.dot(med)))


bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="POSE")
turned = []
for s in ("Left", "Right"):
	deg = need_angle(s)
	if abs(deg) < MIN_DEG:
		print("HAND %s %.0f skip" % (s, deg))
		continue
	pb = arm.pose.bones["mixamorig:" + s + "Hand"]
	w = head(s + "Hand")
	axis_w = (head(s + "HandMiddle1") - w).normalized()
	rot_w = Matrix.Rotation(math.radians(deg), 4, axis_w)
	m = mw.inverted() @ Matrix.Translation(w) @ rot_w @ Matrix.Translation(-w) @ mw @ pb.matrix
	pb.matrix = m
	bpy.context.view_layer.update()
	turned.append(s)
	print("HAND %s %.0f" % (s, deg))
bpy.ops.object.mode_set(mode="OBJECT")
if turned:
	# siatka w nowej pozie, poza -> spoczynkowa
	bpy.context.view_layer.objects.active = mesh
	mod = next(md for md in mesh.modifiers if md.type == "ARMATURE")
	bpy.ops.object.modifier_apply(modifier=mod.name)
	bpy.context.view_layer.objects.active = arm
	bpy.ops.object.mode_set(mode="POSE")
	bpy.ops.pose.armature_apply(selected=False)
	bpy.ops.object.mode_set(mode="OBJECT")
	md = mesh.modifiers.new("Armature", "ARMATURE"); md.object = arm
	for s in turned:
		print("HAND_AFTER %s %.0f" % (s, need_angle(s)))
bpy.ops.export_scene.gltf(filepath=a[1], export_format="GLB", export_image_format="AUTO")
print("HAND_TWIST_OK", len(turned))
