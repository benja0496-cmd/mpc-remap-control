#!/bin/sh
# Open MPC catalog packages (Gen2 only): the addin (module + controller script) and the plugin (its screen).
#   MPC_SDK=... OPEN_MPC=<checkout of open-mpc/mpc-vst-plugins> sh catalog/build.sh 1.0.0
set -e
cd "$(dirname "$0")/.."
: "${OPEN_MPC:?set OPEN_MPC to a checkout of open-mpc/mpc-vst-plugins}"
V=${1:?version, such as 1.0.0}
R=benja0496-cmd/mpc-remap-control
sh build.sh
B=catalog/out; mkdir -p $B/addin dist
cp catalog/addin/addin.manifest pkg/mpc_remap_control_v1.0.1/boutonsPistes.lua pkg/mpc_remap_control_v1.0.1/boutonsPistes.ini $B/addin/
aarch64-linux-gnu-gcc -std=gnu11 -O2 -Wall -Wextra -Werror -Wno-unused-const-variable -DCATALOGUE -fPIC -shared \
  -fvisibility=hidden -Wl,-z,defs -o $B/addin/boutons_pistes.so boutons4.c
aarch64-linux-gnu-strip $B/addin/boutons_pistes.so
NEED="MPC Live III with MPC OS 3.11; Unverified Controller Scripts on (Preferences > Enhancements)"
python3 "$OPEN_MPC/tools/release_addin.py" --dir $B/addin --version "$V" --repo $R --license MIT --requires "$NEED" \
  --about "Remap the front-panel buttons of the MPC Live III, set up from its own screen." -o dist
python3 "$OPEN_MPC/tools/sdk_release.py" "pkg/mpc_remap_control_v1.0.1/ABRACADABJA - VST - MPC Remap Control" --version "$V" \
  --id mpc-remap-control-screen --repo $R --license MIT -o dist -- --depends "mpc-remap-control>=1.0.0" --requires "$NEED"
rm -f dist/*-mpc-armv7.zip                        # Gen2 only
for z in dist/*-mpc-aarch64.zip; do python3 "$OPEN_MPC/tools/catalog_check.py" "$z" --catalog; done
