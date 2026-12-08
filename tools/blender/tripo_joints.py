# Stawy z rigu Mixamo od Tripo -> joints.json (układ prep.glb po fit_rig_joints): pewniejsze niż dopasowanie z obrazka
# blender -b -P tripo_joints.py -- <tripo.glb> <clean.glb> <prep.glb> <joints.json>
import bpy, sys, json
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
def bbox():
    m = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    ws = [m.matrix_world @ v.co for v in m.data.vertices]
    return Vector([min(p[i] for p in ws) for i in range(3)]), Vector([max(p[i] for p in ws) for i in range(3)])
load(a[2]); p0, p1 = bbox()
load(a[1]); c0, c1 = bbox()
k = (p1.z - p0.z) / (c1.z - c0.z)
off = p0 - c0 * k
print("XFORM k=%.4f off=%s" % (k, tuple(round(x, 4) for x in off)))
load(a[0])
arms = [o for o in bpy.data.objects if o.type == "ARMATURE"]
if not arms:  # model bez rigu: zostają stawy z fit_rig_joints
    print("TRIPO_JOINTS_SKIP no armature"); sys.exit(0)
arm = arms[0]
def P(n):
    p = (arm.matrix_world @ arm.data.bones["mixamorig:" + n].head_local) * k + off
    return [round(p.x, 4), round(p.z, 4), round(-p.y, 4)]  # Blender -> glTF
j = json.load(open(a[3], encoding="utf-8"))
spine = {"Hips": ("Hips", "Spine"), "Spine": ("Spine", "Spine1"), "Chest": ("Spine1", "Spine2"),
         "UpperChest": ("Spine2", "Neck"), "Neck": ("Neck", "Head"), "Head": ("Head", "HeadTop_End")}
side = {"Shoulder": ("LeftShoulder", "LeftArm"), "UpperArm": ("LeftArm", "LeftForeArm"), "LowerArm": ("LeftForeArm", "LeftHand"),
        "UpperLeg": ("LeftUpLeg", "LeftLeg"), "LowerLeg": ("LeftLeg", "LeftFoot"), "Foot": ("LeftFoot", "LeftToeBase"),
        "Toes": ("LeftToeBase", "LeftToe_End")}
for b in j["SPINE"]:
    if b[0] in spine:
        b[2], b[3] = P(spine[b[0]][0]), P(spine[b[0]][1])
for b in j["SPINE"]:
    if b[0] == "Hips": b[2][0] = b[3][0] = 0.0
for b in j["SIDE"]:
    if b[0] in side:
        b[2], b[3] = P(side[b[0]][0]), P(side[b[0]][1])
    elif b[0] == "Hand":
        h, m = Vector(P("LeftHand")), Vector(P("LeftHandMiddle1"))
        ln = (Vector(b[3]) - Vector(b[2])).length
        t = h + (m - h).normalized() * ln
        b[2], b[3] = list(h), [round(x, 4) for x in t]
for sb in j["SPINE"]: print("SPINE", sb)
for sb in j["SIDE"]: print("SIDE", sb)
json.dump(j, open(a[3], "w", encoding="utf-8"), indent=1)
print("TRIPO_JOINTS_OK")
