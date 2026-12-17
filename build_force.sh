#!/bin/sh
# Same thing as build.sh, for the Akai Force (32-bit): mpc_remap_control_force_v1.5.tar.gz. Uses the zig compiler the SDK sets up.
set -e
cd "$(dirname "$0")"
: "${MPC_SDK:?set MPC_SDK to the folder of the MPC Plugin SDK}"
export MPC_SDK MACHINE=force
N=mpc_remap_control_force_v1.5; K=$PWD/pkg/$N
grep -qx "scriptVersion=1.0" "$K/boutonsPistes.ini" || { echo "boutonsPistes.ini: scriptVersion must be 1.0"; exit 1; }
OUT="ABRACADABJA - VST - MPC Remap Control"
P=$MPC_SDK/plugins/BoutonsForce
W=$(mktemp -d); cp spec.py skin.py boutons4.c "$W/"          # table.h differs: built apart
mkdir -p "$P/src"
(cd "$W" && python3 spec.py)
sed 's/MPC Live III/Akai Force/' plugin/plugin.json > "$P/plugin.json"
cp plugin/README.md "$P/"; cp plugin/src/Boutons.cpp plugin/src/poser.h "$W/table.h" "$P/src/"
(cd "$W" && python3 skin.py)
(cd "$MPC_SDK" && python3 tools/build.py plugins/BoutonsForce)
python3 force/lua.py pkg/mpc_remap_control_v1.6/boutonsPistes.lua "$K/boutonsPistes.lua"
# zig, as the SDK does: the Force has an older glibc than a desktop cross-compiler links against.
ZIG="$MPC_SDK/.sdk-tools/zigenv/bin/python -m ziglang"
$ZIG cc -target arm-linux-gnueabihf.2.31 -mcpu=cortex_a17 -std=gnu11 -O2 -Wall -Wextra -Werror -Wno-unused-const-variable \
  -fPIC -shared -fvisibility=hidden -Wl,-z,defs -s -o "$K/boutons_pistes.so" "$W/boutons4.c" -lpthread -ldl
python3 force/glibc.py "$K/boutons_pistes.so" "$P/build/$OUT/VST/boutons-arm32.so"
rm -rf "${K:?}/$OUT"; cp -r "$P/build/$OUT" "$K/"
cp LICENSE "$K/"
tar czf $N.tar.gz -C pkg $N
echo "Done: $N.tar.gz"
