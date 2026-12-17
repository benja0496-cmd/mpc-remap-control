#!/bin/sh
# Builds everything into pkg/mpc_remap_control_v1.6 and makes mpc_remap_control_v1.6.tar.gz.
# Needs: python3 + Pillow, aarch64-linux-gnu-gcc, and inMusic's MPC Plugin SDK:
#   git clone https://github.com/inmusic-software/mpc-plugin-builder-sdk sdk
#   MPC_SDK=$PWD/sdk sh build.sh
set -e
# MPC silently skips a controller script whose scriptVersion is not exactly 1.0 (it is the interface version, not ours).
grep -qx "scriptVersion=1.0" "$(dirname "$0")/pkg/mpc_remap_control_v1.6/boutonsPistes.ini" || { echo "boutonsPistes.ini: scriptVersion must be 1.0"; exit 1; }
cd "$(dirname "$0")"
: "${MPC_SDK:?set MPC_SDK to the folder of the MPC Plugin SDK}"
export MPC_SDK
OUT="ABRACADABJA - VST - MPC Remap Control"
mkdir -p "$MPC_SDK/plugins/Boutons/src"
python3 spec.py                                   # table.h: buttons, functions and questions
cp plugin/plugin.json plugin/README.md "$MPC_SDK/plugins/Boutons/"
cp plugin/src/Boutons.cpp plugin/src/poser.h table.h "$MPC_SDK/plugins/Boutons/src/"
python3 skin.py                                   # draws the screens
(cd "$MPC_SDK" && python3 tools/build.py plugins/Boutons)
aarch64-linux-gnu-gcc -std=gnu11 -O2 -Wall -Wextra -Werror -Wno-unused-const-variable -fPIC -shared \
  -fvisibility=hidden -Wl,-z,defs -o pkg/mpc_remap_control_v1.6/boutons_pistes.so boutons4.c
aarch64-linux-gnu-strip pkg/mpc_remap_control_v1.6/boutons_pistes.so
rm -rf "./pkg/mpc_remap_control_v1.6/$OUT"
cp -r "$MPC_SDK/plugins/Boutons/build/$OUT" pkg/mpc_remap_control_v1.6/
cp LICENSE pkg/mpc_remap_control_v1.6/
tar czf mpc_remap_control_v1.6.tar.gz -C pkg mpc_remap_control_v1.6
# The ready-to-copy version: the same plugin with the module inside (plugin/src/poser.h).
Z=MPC-Remap-Control-Live-III-1.6; B=$(mktemp -d); D="$B/$Z/portable/$OUT"
mkdir -p "$D"; cp -r "pkg/mpc_remap_control_v1.6/$OUT/." "$D/"; mkdir "$D/Module"
cp pkg/mpc_remap_control_v1.6/boutonsPistes.lua pkg/mpc_remap_control_v1.6/boutonsPistes.ini pkg/mpc_remap_control_v1.6/retirer.sh "$D/Module/"
aarch64-linux-gnu-gcc -std=gnu11 -O2 -Wall -Wextra -Werror -Wno-unused-const-variable -DCATALOGUE -fPIC -shared \
  -fvisibility=hidden -Wl,-z,defs -o "$D/Module/boutons_pistes.bin" boutons4.c
aarch64-linux-gnu-strip "$D/Module/boutons_pistes.bin"
cp plugin/INSTALL.txt LICENSE "$B/$Z/"
rm -f "$Z.zip"; (cd "$B" && python3 -m zipfile -c "$OLDPWD/$Z.zip" "$Z")
echo "Done: mpc_remap_control_v1.6.tar.gz and $Z.zip"
