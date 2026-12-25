#!/bin/bash
# The catalog packages of the Force, as the standard installer leaves them: on a Force the script is put in place, elsewhere nothing happens.
if [ -z "${PRIVE:-}" ]; then mkdir -p /sdcard /data /usr/arm-linux-gnueabihf/sys; PRIVE=1 exec unshare -m --propagation private bash "$0" "$@"; fi
L=/usr/arm-linux-gnueabihf; for d in /sdcard /data /dev/shm $L/sys; do mount -t tmpfs none $d || exit 1; done
ROOT=$(cd "$(dirname "$0")/.." && pwd); W=$(mktemp -d); bad=0; ck() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi; }
printf '#include <dlfcn.h>\n#include <stdio.h>\nint main(void){int(*f)(int,int,int,int)=(int(*)(int,int,int,int))dlsym(RTLD_DEFAULT,"bp_ctl");printf("%%d",f?f(0,0,0,0):-1);return 0;}\n' > $W/v.c
mkdir $W/v; arm-linux-gnueabihf-gcc -o $W/v/MPC $W/v.c -ldl; A=/data/mpc-addins/mpc-remap-control-force; mkdir -p $A "/sdcard/Force Documents/Devices" "/sdcard/VST2 Plugins" /data/mpc-addins/boutons-pistes
python3 -m zipfile -e $ROOT/dist/MPC-Remap-Control-Force-Core-2.0.0-mpc-armv7.zip $W/a; cp $W/a/*/* $A/ 2>/dev/null; echo "langue 1" > /data/mpc-addins/boutons-pistes/boutons.conf
python3 -m zipfile -e $ROOT/dist/MPC-Remap-Control-Force-2.0.0-mpc-armv7.zip $W/p; so=$(find $W/p -name '*.so' | head -1)
arm-linux-gnueabihf-g++ -I"$MPC_SDK/include" $(find "$MPC_SDK" -name mpc_plugin.h -printf '-I%h ' | head -c 400) $(find "$MPC_SDK" -name mpc_vst2_abi.h -printf '-I%h ' | head -c 400) -o "$W/MPC" "$ROOT/test/copy.cpp" -ldl || exit 1
DT=$L/sys/firmware/devicetree/base; mkdir -p $DT; code() { printf "$1\0" > "$DT/inmusic,product-code"; }
va() { qemu-arm -L $L -E LD_PRELOAD=$A/boutons_pistes.so $W/v/MPC 2>/dev/null; }; S="/sdcard/Force Documents/Devices/BoutonsPistes/boutonsPistes.lua"
for c in ACV8 ACVB ACVA ACV5; do code $c; ck "$c: does nothing" '[ "$(va)" = 0 ] && [ ! -e "$S" ]'; done
ck "the plugin says wrong device" 'qemu-arm -L $L "$W/MPC" "$so" 2>/dev/null | grep -q "Autre machine"'
code ADA2; touch /dev/shm/.mmPath; ck "MockbaMod: does nothing" '[ "$(va)" = 0 ] && [ ! -e "$S" ]'; rm /dev/shm/.mmPath
ck "Force: active, script in place" '[ "$(va)" = 7 ] && cmp -s "$S" $A/boutonsPistes.lua'; ck "settings of the ready-to-copy version kept" 'grep -q "langue 1" $A/boutons.conf'
[ $bad = 0 ] && echo "CATALOG OK (force)"; exit $bad
