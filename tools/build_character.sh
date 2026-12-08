#!/bin/sh
# Cały potok postaci z AI po wygenerowaniu (TripoSG + Hunyuan + rzut referencji):
# czyszczenie tekstury -> podmiana w GLB -> stawy -> dłonie i mankiety -> rig -> assets + import Godota.
# Użycie: [CHIN_FRAC=0.235] sh tools/build_character.sh <nazwa> <chin_height> [hand_twist=2] [katalog_roboczy]
#   CHIN_FRAC: broda w referencji (ułamek wysokości od góry), gdy wykrycie twarzy się myli
#   GLOVE=#rrggbb: rękawice (jednolity kolor dłoni)
#   katalog roboczy: chars/<nazwa>.glb, chars/<nazwa>_basecolor.png, refs/<nazwa>_{front,back}.png
set -e
NAME=$1
CHIN=$2
TWIST=${3:-2}
W=${4:-$WORK}
B=${BLENDER:-"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"}
G=${GODOT:-"/c/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
R=$W/rig/$NAME
D=$ROOT/assets/models/characters/$NAME
mkdir -p "$R" "$D"
cd "$ROOT/tools/blender"
FRONT=$W/refs/${NAME}_front.png
BACK=$W/refs/${NAME}_back.png
"$B" -b -P uv_facing.py -- "$W/chars/$NAME.glb" "$R/facing.npz" | grep FACING_OK
python3 "$ROOT/tools/images/clean_character_texture.py" "$W/chars/${NAME}_basecolor.png" "$R/tex_final.png" \
	--ref "$FRONT" "$BACK" --facing "$R/facing.npz"
cp "$W/chars/$NAME.glb" "$R/clean.glb"
"$B" -b -P replace_texture.py -- "$R/clean.glb" "${NAME}_basecolor" "$R/tex_final.png" | grep REPLACE_OK
"$B" -b -P fit_rig_joints.py -- "$R/clean.glb" "$FRONT" "$R/prep.glb" "$R/joints.json" "$CHIN" "$TWIST" ${CHIN_FRAC:-0} > "$R/fit.log"
"$B" -b -P swap_hands.py -- "$R/prep.glb" "$R/joints.json" ../../assets/models/student/student.glb "$R/hands.glb" "${GLOVE:-}" > "$R/hands.log"
grep -E "CUFF|CAP|LINING" "$R/hands.log" || true
"$B" -b -P rig_student.py -- "$R/hands.glb" "$R/rig.glb" --joints "$R/joints.json" > "$R/rig.log"
cp "$R/rig.glb" "$D/$NAME.glb"
rm -f "$D/${NAME}"_tex_final.png* "$ROOT/.godot/imported/$NAME.glb-"*
echo "BUILD_OK $NAME"
