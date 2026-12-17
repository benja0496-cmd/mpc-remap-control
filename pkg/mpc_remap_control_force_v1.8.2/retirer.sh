#!/bin/sh
# Retire les boutons et le plugin, remet l'ancien script remapVues et relance MPC. Les autres modules restent.
SO=/data/mpc-addins/boutons-pistes/boutons_pistes.so
DD=/run/systemd/system/acvs.service.d
# Tous les dossiers "Force Documents/Devices" : ceux notes par le plugin, puis les endroits connus
L=$(cat /data/mpc-addins/boutons-pistes/dossiers.txt 2>/dev/null
for d in /sdcard /nvme /storage /data/UserData /data /media/az01-internal /media/az01-internal-sd; do
  if [ -d "$d/Force Documents/Devices" ]; then echo "$d/Force Documents/Devices"; fi
done)
SAVE=/data/boutons-sauvegarde
for C in "$DD/90-mpc-addins.conf" "$DD/zz-mpc-remap-control.conf"; do if [ -f "$C" ]; then
  sed -i "/^Environment=LD_PRELOAD=/{s#:$SO##;s#=$SO:#=#;s#=$SO\$#=#;}" "$C"
  if grep -q '^Environment=LD_PRELOAD=$' "$C"; then rm -f "$C"; fi
fi; done
rm -f "$DD/95-boutons-pistes.conf"
echo "$L" | while read -r D; do if [ -n "$D" ] && [ -d "$D/BoutonsPistes" ]; then
  rm -f "$D/BoutonsPistes/boutonsPistes.ini" "$D/BoutonsPistes/boutonsPistes.lua"; rmdir "$D/BoutonsPistes" 2>/dev/null
fi; done
if [ -f "$SAVE/remettre_remap.sh" ]; then sh "$SAVE/remettre_remap.sh" && echo "Ancien script remapVues remis."; fi
mkdir -p "$SAVE"
cp /data/mpc-addins/boutons-pistes/boutons.conf "$SAVE/" 2>/dev/null   # reglages gardes pour une reinstallation
rm -rf /data/mpc-addins/boutons-pistes /data/boutons_pistes
# Addin Restore : retire s'il vient de nous et si aucun autre module n'en a besoin
if [ -z "$(ls -A /data/mpc-addins 2>/dev/null)" ]; then echo "$L" | while read -r D; do
  if [ -n "$D" ] && [ -f "$D/Addin Restore/mpc-remap-control.txt" ]; then rm -rf "${D:?}/Addin Restore"; fi
done; fi
for d in /sdcard /nvme /storage /data/UserData /data /media/*; do for n in "VST2 Plugins" Synths; do
  for p in "ABRACADABJA - VST - MPC Remap Control" "AA Utility - VST - Boutons" "Perso - VST - Boutons"; do
    if [ -d "$d/$n/$p" ]; then rm -rf "${d:?}/$n/$p"; fi
  done
done; done
systemctl daemon-reload
systemctl restart acvs && echo "Retire. MPC redemarre."
