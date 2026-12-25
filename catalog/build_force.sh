#!/bin/sh
# Open MPC catalog packages of the Akai Force (32-bit): the addin (module + controller script) and the plugin (its screen).
#   MPC_SDK=... OPEN_MPC=<checkout of open-mpc/mpc-vst-plugins> sh catalog/build_force.sh 2.0.0
set -e
cd "$(dirname "$0")/.."
: "${OPEN_MPC:?set OPEN_MPC to a checkout of open-mpc/mpc-vst-plugins}"
V=${1:?version, such as 2.0.0}
R=benja0496-cmd/mpc-remap-control
sh build_model.sh force
K=pkg/mpc_remap_control_force_v2.0; O="ABRACADABJA - VST - MPC Remap Control"
B=catalog/out/force; rm -rf $B; mkdir -p $B/addin $B/zip $B/dist dist
python3 -m zipfile -e MPC-Remap-Control-Force-2.0.zip $B/zip
cp catalog/addin_force/addin.manifest $K/boutonsPistes.lua $K/boutonsPistes.ini $B/addin/
cp $B/zip/*/portable/*/Module/boutons_pistes.bin $B/addin/boutons_pistes.so
NEED="Akai Force with MPC OS 3.11, without MockbaMod; Unverified Controller Scripts on (Preferences > Enhancements)"
python3 "$OPEN_MPC/tools/release_addin.py" --dir $B/addin --version "$V" --repo $R --license MIT --requires "$NEED" \
  --about "Remap the front-panel buttons of the Akai Force, set up from its own screen." -o $B/dist
python3 "$OPEN_MPC/tools/sdk_release.py" "$K/$O" --version "$V" --id mpc-remap-control-force-screen --repo $R --license MIT \
  -o $B/dist -- --depends "mpc-remap-control-force>=2.0.0" --requires "$NEED"
rm -f $B/dist/*-mpc-aarch64.zip                   # the Force is 32-bit
mv "$B/dist/MPC-Remap-Control-$V-mpc-armv7.zip" "$B/dist/MPC-Remap-Control-Force-$V-mpc-armv7.zip"
for z in $B/dist/*.zip; do python3 "$OPEN_MPC/tools/catalog_check.py" "$z" --catalog; done
cp $B/dist/*.zip dist/
