#!/bin/bash
# The ready-to-copy package of a machine (copie.sh force|gen1|xl), played as on the device: first opening, power off/on,
# three crashes, MockbaMod, wrong machine, removal. /data, /sdcard, /run and /dev/shm are empty memory folders seen by this test only
# (private mount namespace, needs root): nothing real is written, and nothing has to be cleaned up.
case ${1:?} in xl) TR=aarch64-linux-gnu; QE=qemu-aarch64-static; BI=64 ;; *) TR=arm-linux-gnueabihf; QE=qemu-arm-static; BI=32 ;; esac
if [ -z "${PRIVE:-}" ]; then mkdir -p /sdcard /data /nvme /mnt /usr/$TR/sys; PRIVE=1 exec unshare -m --propagation private bash "$0" "$@"; fi
for d in /sdcard /nvme /mnt /data /run /etc/systemd /dev/shm /usr/$TR/sys; do mount -t tmpfs none $d || exit 1; done
set -u; M=${1:?}; ROOT=$(cd "$(dirname "$0")/.." && pwd); L=/usr/$TR; W=$(mktemp -d); bad=0
case $M in force) DOC="Force Documents"; CODE=ADA2; Z=Force ;; gen1) DOC="MPC Documents"; CODE=ACVA; Z=Gen1 ;; xl) DOC="MPC Documents"; CODE=ACVC; Z=XL ;; esac
ck() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi; }
A=/data/mpc-addins/boutons-pistes; D="/sdcard/$DOC/Devices"; P="/sdcard/VST2 Plugins/ABRACADABJA - VST - MPC Remap Control"
$TR-g++ -I"$MPC_SDK/include" $(find "$MPC_SDK" -name mpc_plugin.h -printf '-I%h ' | head -c 400) $(find "$MPC_SDK" -name mpc_vst2_abi.h -printf '-I%h ' | head -c 400) -o "$W/MPC" "$ROOT/test/copy.cpp" -ldl || exit 1
printf '#include <dlfcn.h>\n#include <stdio.h>\nint main(int c,char**v){(void)c;void*h=dlopen(v[1],RTLD_NOW);if(!h){puts(dlerror());return 1;}return ((int(*)(void*))dlsym(h,"addin_restore_check"))(0);}\n' > "$W/r.c"; mkdir $W/r; $TR-gcc -o "$W/r/MPC" "$W/r.c" -ldl
printf '#include <unistd.h>\nint main(int c,char**v){(void)v;if(c>1)_exit(1);sleep(43);return 0;}\n' > "$W/v.c"; mkdir $W/v; $TR-gcc -o "$W/v/MPC" "$W/v.c"
mkdir -p $W/bin; printf '#!/bin/sh\necho "$@" >> %s/systemctl.txt\n' $W > $W/bin/systemctl; chmod +x $W/bin/systemctl
DT=$L/sys/firmware/devicetree/base; mkdir -p $DT; code() { printf "$1\0" > "$DT/inmusic,product-code"; }
q() { $QE -L $L "$@"; }
mkdir -p "/sdcard/$DOC" "/sdcard/VST2 Plugins"; python3 -m zipfile -e "$ROOT/MPC-Remap-Control-$Z-1.8.2.zip" $W/z; cp -r $W/z/*/portable/* "/sdcard/VST2 Plugins/"
ouvre() { q "$W/MPC" "$P/VST/boutons-arm$BI.so"; }
code ACVG; ck "wrong machine" '[ "$(ouvre)" = "statut : Autre machine" ] && [ ! -e $A ]'
code $CODE; touch /dev/shm/.mmPath; ck "MockbaMod" '[ "$(ouvre)" = "statut : Addin Restore absent" ] && [ ! -e $A ]'; rm /dev/shm/.mmPath
ck "first opening: restart asked" '[ "$(ouvre)" = "statut : Redémarre" ]'
ck "files in place" '[ -x $A/boutons_pistes.so ] && [ -f $A/retirer.sh ] && [ -x "$D/Addin Restore/addin_restore.so" ] && [ -f "$D/Addin Restore/addin_restore.ini" ]'
ck "second opening: same" '[ "$(ouvre)" = "statut : Redémarre" ]'
C=/run/systemd/system/acvs.service.d/zz-mpc-remap-control.conf; E=/etc/systemd/system/acvs.service.d; mkdir -p $E; printf "[Service]\nEnvironment=LD_PRELOAD=/usr/lib/libforce_cursor.so\n" > $E/90-mpc-addins.conf   # as the OpenMPC Plugin Manager leaves it
# what systemd gives MPC: a file name in /etc hides the same one in /run, then name order, the last LD_PRELOAD wins
preload() { for n in $(ls $E ${C%/*} | grep conf$ | sort -u); do f=$E/$n; [ -f $f ] || f=${C%/*}/$n; sed -n "s/^Environment=LD_PRELOAD=//p" $f; done | tail -1; }
 rm -f /run/addin-restore-done
(export PATH=$W/bin:$PATH; LD_PRELOAD=/usr/lib/libforce_cursor.so $QE -L $L "$W/r/MPC" "$D/Addin Restore/addin_restore.so" 2>/dev/null; sleep 11)
ck "power on: module added after the factory one" '[ "$(preload)" = "/usr/lib/libforce_cursor.so:$A/boutons_pistes.so" ]'
ck "one restart" 'grep -q "restart acvs" $W/systemctl.txt'; : > $W/systemctl.txt
(export PATH=$W/bin:$PATH; q "$W/r/MPC" "$D/Addin Restore/addin_restore.so"; sleep 11); ck "no second restart" '[ ! -s $W/systemctl.txt ]'
lance() { q -E LD_PRELOAD=$A/boutons_pistes.so "$W/v/MPC" ${1:-}; }; rm -f /tmp/boutons_pistes.log
lance; ck "script put in place, start counter cleared" 'cmp -s $A/boutonsPistes.lua "$D/BoutonsPistes/boutonsPistes.lua" && cmp -s $A/boutonsPistes.ini "$D/BoutonsPistes/boutonsPistes.ini" && [ ! -e $A/demarrage.txt ]'
lance x; lance x; lance x; ck "3 crashes: still on" '! grep -q SECURITE /tmp/boutons_pistes.log'; lance; ck "4th start: paused, then armed again" 'grep -q SECURITE /tmp/boutons_pistes.log && [ ! -e $A/demarrage.txt ]'
LUA='package.loadlib=function(p,f) local h=io.open(p); if h then h:close(); P=p; return function() return f end end end; debug=nil; print=function() end; dofile(arg[1]); io.write(P or "none")'; echo "$LUA" > $W/l.lua
ck "restart script finds its library" '[ "$(lua5.4 $W/l.lua "$D/Addin Restore/addin_restore.lua")" = "$D/Addin Restore/addin_restore.so" ]'
printf 'version 6\nactif 1\nlangue 1\n' > $A/boutons.conf; (export PATH=$W/bin:$PATH; sh $A/retirer.sh >/dev/null); ck "removal, settings kept" '[ ! -e $A ] && [ ! -e "$P" ] && [ ! -e "$D/Addin Restore" ] && [ ! -e "$D/BoutonsPistes" ] && grep -q "langue 1" /data/boutons-sauvegarde/boutons.conf'
mkdir -p "$D/Addin Restore"; echo autre > "$D/Addin Restore/addin_restore.lua"; cp -r $W/z/*/portable/* "/sdcard/VST2 Plugins/"; ouvre >/dev/null; ck "someone else's Addin Restore untouched" '[ "$(cat "$D/Addin Restore/addin_restore.lua")" = autre ] && [ ! -e "$D/Addin Restore/addin_restore.so" ] && [ -e $A ]'
raz() { rm -rf /data/mpc-addins "/sdcard/$DOC" "/nvme/$DOC" "/mnt/$DOC"; }   # les dossiers en memoire de ce test
raz; mkdir -p "/sdcard/$DOC" "/nvme/$DOC/Devices"; ck "two $DOC folders: asked to restart" '[ "$(ouvre)" = "statut : Redémarre" ]'; lance
ck "both served" '[ -f "/sdcard/$DOC/Devices/BoutonsPistes/boutonsPistes.lua" ] && [ -f "/nvme/$DOC/Devices/BoutonsPistes/boutonsPistes.lua" ] && [ -f "/nvme/$DOC/Devices/Addin Restore/addin_restore.so" ]'
raz; mkdir -p "/mnt/$DOC"; ck "folder on an unknown drive: found" '[ "$(ouvre)" = "statut : Redémarre" ]'; lance; ck "script put there" '[ -f "/mnt/$DOC/Devices/BoutonsPistes/boutonsPistes.lua" ]'
(export PATH=$W/bin:$PATH; sh $A/retirer.sh >/dev/null); ck "removal there too" '[ ! -e $A ] && [ -z "$(ls -A "/mnt/$DOC/Devices")" ]'
cp -r $W/z/*/portable/* "/sdcard/VST2 Plugins/"; raz; ck "no folder at all: said so, nothing written" '[ "$(ouvre)" = "statut : Dossier absent" ] && [ ! -e $A ]'
[ $bad = 0 ] && echo "COPY OK ($M)"; exit $bad
