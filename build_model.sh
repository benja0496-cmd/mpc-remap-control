#!/bin/sh
# Same thing as build.sh for the other machines: sh build_model.sh force (Akai Force), gen1 (MPC Live, Live II, One, X) or xl (MPC XL, 64-bit). Uses the zig compiler the SDK sets up.
set -e
cd "$(dirname "$0")"
: "${MPC_SDK:?set MPC_SDK to the folder of the MPC Plugin SDK}"
T="arm-linux-gnueabihf.2.31 -mcpu=cortex_a17"; B=32
case "${1:-}" in force) D=BoutonsForce; M="Akai Force"; DOC="Force Documents"; Z=MPC-Remap-Control-Force-1.8.2 ;;
  gen1) D=BoutonsGen1; M="MPC Live, Live II, One and X"; DOC="MPC Documents"; Z=MPC-Remap-Control-Gen1-1.8.2 ;;
  xl) D=BoutonsXL; M="MPC XL"; DOC="MPC Documents"; Z=MPC-Remap-Control-XL-1.8.2; T=aarch64-linux-gnu.2.31; B=64 ;; *) echo "usage: build_model.sh force|gen1|xl"; exit 1 ;; esac
export MPC_SDK MACHINE=$1
N=mpc_remap_control_$1_v1.8.2; K=$PWD/pkg/$N
grep -qx "scriptVersion=1.0" "$K/boutonsPistes.ini" || { echo "boutonsPistes.ini: scriptVersion must be 1.0"; exit 1; }
OUT="ABRACADABJA - VST - MPC Remap Control"
P=$MPC_SDK/plugins/$D
W=$(mktemp -d); cp spec.py skin.py boutons4.c "$W/"          # table.h differs: built apart
mkdir -p "$P/src"
(cd "$W" && python3 spec.py)
sed "s/MPC Live III/$M/" plugin/plugin.json > "$P/plugin.json"
cp plugin/README.md "$P/"; cp plugin/src/Boutons.cpp plugin/src/poser.h "$W/table.h" "$P/src/"
(cd "$W" && python3 skin.py)
(cd "$MPC_SDK" && python3 tools/build.py plugins/$D)
python3 force/lua.py pkg/mpc_remap_control_v1.6/boutonsPistes.lua "$K/boutonsPistes.lua" $1
# zig, as the SDK does: the Force has an older glibc than a desktop cross-compiler links against.
ZIG="$MPC_SDK/.sdk-tools/zigenv/bin/python -m ziglang"
module() { $ZIG cc -target $T -std=gnu11 -O2 -Wall -Wextra -Werror -Wno-unused-const-variable \
  -fPIC -shared -fvisibility=hidden -Wl,-z,defs -s "$@" -lpthread -ldl; }
module -o "$K/boutons_pistes.so" "$W/boutons4.c"
module -DCATALOGUE -DDOCUMENTS="\"$DOC\"" -o "$W/boutons_pistes.bin" "$W/boutons4.c"
rm -rf "$K/Restore"; mkdir "$K/Restore"                       # Addin Restore (MIT, sd88me), loads the module at power on
module -o "$K/Restore/addin_restore.bin" restore/addin_restore.c
cp restore/addin_restore.lua restore/addin_restore.ini restore/LICENSE "$K/Restore/"
echo "Addin Restore 1.3.0 by sd88me (MIT), put here by MPC Remap Control. https://github.com/open-mpc/mpc-vst-plugins" > "$K/Restore/mpc-remap-control.txt"
python3 force/glibc.py "$K/boutons_pistes.so" "$W/boutons_pistes.bin" "$K/Restore/addin_restore.bin" "$P/build/$OUT/VST/boutons-arm$B.so"
rm -rf "${K:?}/$OUT"; cp -r "$P/build/$OUT" "$K/"
cp LICENSE "$K/"
tar czf $N.tar.gz -C pkg $N
# The ready-to-copy version: the same plugin with the module inside (plugin/src/poser.h).
B="$W/zip"; Q="$B/$Z/portable/$OUT"; mkdir -p "$Q"; cp -r "$K/$OUT/." "$Q/"; mkdir "$Q/Module"
cp "$K/boutonsPistes.lua" "$K/boutonsPistes.ini" "$K/retirer.sh" "$W/boutons_pistes.bin" "$Q/Module/"; cp -r "$K/Restore" "$Q/Module/"
sed "s/@MACHINE@/$M/g; s/@DOC@/$DOC/g" plugin/INSTALL_MODEL.txt > "$B/$Z/INSTALL.txt"; cp LICENSE "$B/$Z/"
rm -f "$Z.zip"; (cd "$B" && python3 -m zipfile -c "$OLDPWD/$Z.zip" "$Z")
echo "Done: $N.tar.gz and $Z.zip"
