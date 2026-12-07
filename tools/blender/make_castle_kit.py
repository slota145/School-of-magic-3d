# Generuje modułowy kit zamku (architektura + meble) jako pliki glTF.
# Użycie: blender -b -P tools/blender/make_castle_kit.py -- <katalog_tekstur> <katalog_wyjściowy> [nazwa_funkcji ...]
import os
import sys
import bpy

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "castle_kit"))
import kit_common  # noqa: E402
import kit_architecture  # noqa: E402
import kit_props  # noqa: E402
import kit_decor  # noqa: E402
import kit_lectern  # noqa: E402
import kit_dorm  # noqa: E402
import kit_dorm_arch  # noqa: E402
import kit_dorm_props  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
kit_common.TEX_DIR = os.path.abspath(args[0])
out = os.path.abspath(args[1])
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
only = args[2:]
if only:
	for name in only:
		fn = getattr(kit_architecture, name, None) or getattr(kit_props, name, None) or getattr(kit_decor, name, None) or getattr(kit_dorm, name, None) or getattr(kit_dorm_arch, name, None) or getattr(kit_dorm_props, name, None) or getattr(kit_lectern, name)
		fn(out)
else:
	kit_architecture.build_all(out)
	kit_props.build_all(out)
	kit_decor.build_all(out)
	kit_lectern.lectern(out)
	kit_dorm.build_all(out)
	kit_dorm_arch.build_all(out)
	kit_dorm_props.build_all(out)
print("CASTLE_KIT_OK")
