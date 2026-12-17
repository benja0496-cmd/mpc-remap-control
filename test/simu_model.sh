# Installer of a machine (simu_model.sh force|gen1|xl), in a simulated system (needs busybox): failure, upgrade from v17, MockbaMod, removal.
set -u
M=${1:?force or gen1}; case $M in force) DOC="Force Documents" ;; gen1) DOC="MPC Documents" ;; xl) DOC="MPC Documents"; CODE=${CODE:-ACVC}; U=aarch64 ;; esac; N=mpc_remap_control_${M}_v1.8.2
ROOT=$(cd "$(dirname "$0")/.." && pwd)
Q=$(mktemp -d "${SIM_DIR:-$HOME}/force-sim.XXXXXX"); mkdir -p $Q/bin "$Q/sdcard/$DOC" $Q/sys/firmware/devicetree/base $Q/proc/42 $Q/proc/asound $Q/tmp $Q/data $Q/dev/shm $Q/run/systemd/system "$Q/sdcard/VST2 Plugins/Autre"
echo x > "$Q/sdcard/VST2 Plugins/Autre/a"; DD=$Q/run/systemd/system/acvs.service.d
printf ' 0 [Audio          ]: x - Akai Pro Force\n 1 [Force          ]: USB-Audio - Akai Pro Force\n' > $Q/proc/asound/cards
printf "${CODE:-ACVA}\0" > "$Q/sys/firmware/devicetree/base/inmusic,product-code"
echo ${EXE:-RequestModeChange} > $Q/mpcexe; ln -s $Q/mpcexe $Q/proc/42/exe
cat > $Q/bin/systemctl <<X
#!/bin/sh
case "\$1" in show) if [ -f $DD/zz-mpc-remap-control.conf ]; then echo "Environment=\$(sed -n 's/^Environment=//p' $DD/zz-mpc-remap-control.conf)"; else echo "Environment=LD_PRELOAD=/usr/lib/libforce_cursor.so"; fi;; restart) if [ -f $Q/broken ]; then : > $Q/proc/42/maps; else cat $DD/*.conf 2>/dev/null | tail -n 1 | tr ':=' '\n\n' > $Q/proc/42/maps; fi; echo "script Lua detecte" > $Q/tmp/boutons_pistes.log;; esac
X
printf "#!/bin/sh\necho ${U:-armv7l}\n">$Q/bin/uname; printf '#!/bin/sh\necho 42\n'>$Q/bin/pidof; printf '#!/bin/sh\n'>$Q/bin/journalctl; chmod +x $Q/bin/*
cp -r $ROOT/pkg/$N $Q/tmp/
for f in installer retirer; do sed -i "s#/data/#$Q/data/#g; s#/run/systemd#$Q/run/systemd#g; s#/sdcard /nvme /storage /data /media/\*#$Q/sdcard $Q/nvme $Q/storage $Q/data $Q/media/*#g; s#for d in /sdcard#for d in $Q/sdcard#; s#/tmp/#$Q/tmp/#g; s#/dev/shm/#$Q/dev/shm/#g; s#/sys/firmware#$Q/sys/firmware#g; s#/proc/asound#$Q/proc/asound#g; s#\"/proc/#\"$Q/proc/#g; s#^sleep .*#:#; s#\$(uname#\$($Q/bin/uname#g; s#\$(pidof#\$($Q/bin/pidof#g; s#LD_PRELOAD=\$PWD/boutons_pistes.so /bin/true#/bin/true#; s#systemctl #$Q/bin/systemctl #g" $Q/tmp/$N/$f.sh; done
etat() { (cd $Q; find sdcard data run -type f ! -path '*sauvegarde/*' ! -path '*Skins/*' -exec md5sum {} + | sort -k2 | cut -c1-8,33-; cat $DD/*.conf 2>/dev/null | grep ^Env | sed "s#$Q##g"); }
mkdir -p "$Q/sdcard/VST2 Plugins/AA Utility - VST - Boutons/VST" $Q/data/mpc-addins/boutons-pistes; echo v17 > "$Q/sdcard/VST2 Plugins/AA Utility - VST - Boutons/VST/a"; printf "version 5\nactif 1\nbouton 11 12 0 0 0\n" > $Q/data/mpc-addins/boutons-pistes/boutons.conf
PATH=$Q/bin:$PATH; I=$Q/tmp/$N
etat > $Q/e0; echo "### panne"; touch $Q/broken; busybox sh $I/installer.sh 2>&1 | sed "s#$Q##g" | grep "PROBL\|Machine\|Disque\|ARRET"; etat > $Q/e1; diff $Q/e0 $Q/e1 && echo "ETAT IDENTIQUE"
rm $Q/broken; echo "### ok"; busybox sh $I/installer.sh 2>&1 | sed "s#$Q##g" | grep "RESUL\|PERMA\|Modules\|ARRET\|ATTEN"; etat
echo "### mockba"; touch $Q/dev/shm/.mmPath; busybox sh $I/installer.sh 2>&1 | tail -1; rm $Q/dev/shm/.mmPath
echo "### retirer"; busybox sh $I/retirer.sh; etat
