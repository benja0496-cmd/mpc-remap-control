#!/bin/sh
# Retire les boutons et le plugin, remet l'ancien script remapVues et relance MPC. Les autres modules restent.
SO=/data/mpc-addins/boutons-pistes/boutons_pistes.so
DD=/run/systemd/system/acvs.service.d
C=$DD/90-mpc-addins.conf
D="/nvme/MPC Documents/Devices/BoutonsPistes"
SAVE=/data/boutons-sauvegarde
if [ -f "$C" ]; then
  sed -i "/^Environment=LD_PRELOAD=/{s#:$SO##;s#=$SO:#=#;s#=$SO\$#=#;}" "$C"
  if grep -q '^Environment=LD_PRELOAD=$' "$C"; then rm -f "$C"; fi
fi
rm -f "$DD/95-boutons-pistes.conf" "$D/boutonsPistes.ini" "$D/boutonsPistes.lua"; rmdir "$D" 2>/dev/null
if [ -f "$SAVE/remettre_remap.sh" ]; then sh "$SAVE/remettre_remap.sh" && echo "Ancien script remapVues remis."; fi
mkdir -p "$SAVE"
cp /data/mpc-addins/boutons-pistes/boutons.conf "$SAVE/" 2>/dev/null   # reglages gardes pour une reinstallation
rm -rf /data/mpc-addins/boutons-pistes /data/boutons_pistes
for d in /nvme /storage /sdcard /media/*; do for n in "VST2 Plugins" Synths; do
  for p in "ABRACADABJA - VST - MPC Remap Control" "AA Utility - VST - Boutons" "Perso - VST - Boutons"; do
    if [ -d "$d/$n/$p" ]; then rm -rf "${d:?}/$n/$p"; fi
  done
done; done
systemctl daemon-reload
systemctl restart acvs && echo "Retire. MPC redemarre."
