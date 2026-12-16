set -u
Q=$(mktemp -d "${SIM_DIR:-$HOME}/boutons-sim.XXXXXX"); mkdir -p $Q/bin "$Q/nvme/MPC Documents/Devices/Remap" "$Q/nvme/MPC Documents/Devices/BoutonsPistes" $Q/proc/42 $Q/tmp $Q/data/boutons_pistes $Q/run/systemd/system/acvs.service.d
D="$Q/nvme/MPC Documents/Devices"; DD=$Q/run/systemd/system/acvs.service.d
echo r > "$D/Remap/remapVues.ini"; echo r > "$D/Remap/remapVues.lua"; echo v1 > "$D/BoutonsPistes/boutonsPistes.lua"; echo v1 > $Q/data/boutons_pistes/boutons_pistes.so
printf '[Service]\n# lib: 2\n# base:\nEnvironment=LD_PRELOAD=/data/mpc-addins/midimouse/midimouse.so:/data/mpc-addins/pm-app/modeslot.so\n' > $DD/90-mpc-addins.conf
printf '[Service]\nEnvironment=LD_PRELOAD=/data/mpc-addins/midimouse/midimouse.so:/data/mpc-addins/pm-app/modeslot.so:/data/boutons_pistes/boutons_pistes.so\n' > $DD/95-boutons-pistes.conf
echo "MPC LIVE III" > $Q/cards
cat > $Q/bin/systemctl <<X
#!/bin/sh
case "\$1" in show) echo "Environment=\$(cat $DD/*.conf | sed -n 's/^Environment=//p' | tail -n 1)";; restart) if [ -f $Q/broken ]; then : > $Q/proc/42/maps; else cat $DD/*.conf | tail -n 1 | tr ':=' '\n\n' > $Q/proc/42/maps; fi; echo "script Lua detecte" > $Q/tmp/boutons_pistes.log;; esac
X
printf '#!/bin/sh\necho aarch64\n'>$Q/bin/uname; printf '#!/bin/sh\necho 42\n'>$Q/bin/pidof; printf '#!/bin/sh\n'>$Q/bin/journalctl; chmod +x $Q/bin/*
mkdir -p "$Q/nvme/VST2 Plugins/Autre" $Q/data/mpc-addins/boutons-pistes $Q/data/boutons-sauvegarde/remapVues; echo x > "$Q/nvme/VST2 Plugins/Autre/a"
rm -rf "$D/Remap" $DD/95* $Q/data/boutons_pistes; echo r > $Q/data/boutons-sauvegarde/remapVues/remapVues.ini
printf "#!/bin/sh\n" > $Q/data/boutons-sauvegarde/remettre_remap.sh
echo v2 > $Q/data/mpc-addins/boutons-pistes/boutons_pistes.so
sed -i "s#modeslot.so#modeslot.so:$Q/data/mpc-addins/boutons-pistes/boutons_pistes.so#" $DD/90*
mkdir -p "$Q/nvme/VST2 Plugins/AA Utility - VST - Boutons/VST"; echo ancien > "$Q/nvme/VST2 Plugins/AA Utility - VST - Boutons/VST/boutons-arm64.so"
cp -r $ROOT/pkg/mpc_remap_control_v1.0.2 $Q/tmp/
for f in installer retirer; do sed -i "s#/nvme /storage /sdcard /media/\*#$Q/nvme $Q/storage $Q/sdcard $Q/media/*#g; s#/data/#$Q/data/#g; s#/run/systemd#$Q/run/systemd#g; s#/nvme/#$Q/nvme/#g; s#/tmp/#$Q/tmp/#g; s#/proc/asound/cards#$Q/cards#; s#\"/proc/#\"$Q/proc/#; s#^sleep .*#:#; s#\$(uname#\$($Q/bin/uname#; s#\$(pidof#\$($Q/bin/pidof#; s#LD_PRELOAD=\$PWD/boutons_pistes.so /bin/true#/bin/true#; s#systemctl #$Q/bin/systemctl #g" $Q/tmp/mpc_remap_control_v1.0.2/$f.sh; done
etat() { (cd $Q; find nvme data run -type f ! -path '*sauvegarde/avant*' ! -path '*Skins/*' -exec md5sum {} + | sort -k2; cat $DD/*.conf | grep ^Env | sed "s#$Q##g"); }
PATH=$Q/bin:$PATH
