#!/bin/sh
# Postać z Tripo AI (GLB z rigiem Mixamo lub bez – wtedy stawy z obrazka; ręce z palcami): bez podmiany dłoni i czyszczenia tekstury.
# dłonie bokiem (tripo_hand_twist) -> rig Tripo zdjęty -> fit_rig_joints (skala, stałe szaty) -> stawy z rigu Tripo -> rig_student -> assets.
# Użycie: [CHIN_FRAC=0.235] sh tools/build_tripo_character.sh <nazwa> <tripo.glb> <chin_height> <referencja_przód.png> [katalog_roboczy]
set -e
NAME=$1
SRC=$2
CHIN=$3
FRONT=$4
W=${5:-$WORK}
B=${BLENDER:-"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
R=$W/rig/$NAME
D=$ROOT/assets/models/characters/$NAME
mkdir -p "$R" "$D"
cd "$ROOT/tools/blender"
"$B" -b -P tripo_hand_twist.py -- "$SRC" "$R/src.glb" | grep HAND_TWIST_OK
SRC=$R/src.glb
"$B" -b -P tripo_strip.py -- "$SRC" "$R/clean.glb" "$NAME" | grep STRIP_OK
"$B" -b -P fit_rig_joints.py -- "$R/clean.glb" "$FRONT" "$R/prep.glb" "$R/joints.json" "$CHIN" 0 ${CHIN_FRAC:-0} > "$R/fit.log"
"$B" -b -P tripo_joints.py -- "$SRC" "$R/clean.glb" "$R/prep.glb" "$R/joints.json" | grep TRIPO_JOINTS
"$B" -b -P rig_student.py -- "$R/prep.glb" "$R/rig.glb" --joints "$R/joints.json" > "$R/rig.log"
cp "$R/rig.glb" "$D/$NAME.glb"
rm -f "$D/${NAME}"_*.png* "$D/${NAME}"_*.jpg* "$ROOT/.godot/imported/$NAME.glb-"* "$ROOT/.godot/imported/${NAME}_"*
echo "BUILD_OK $NAME"
