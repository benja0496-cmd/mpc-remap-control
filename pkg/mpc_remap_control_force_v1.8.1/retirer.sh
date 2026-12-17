#!/bin/sh
# Retire les boutons et le plugin, remet l'ancien script remapVues et relance MPC. Les autres modules restent.
SO=/data/mpc-addins/boutons-pistes/boutons_pistes.so
DD=/run/systemd/system/acvs.service.d
# Disque interne de la Force : celui qui contient "Force Documents"
R=""
for d in /sdcard /nvme /storage /data /media/az01-internal /media/az01-internal-sd; do
  if [ -z "$R" ] && [ -d "$d/Force Documents" ]; then R=$d; fi
done
[ -n "$R" ] || { echo "dossier Force Documents introuvable / not found"; exit 1; }
D="$R/Force Documents/Devices/BoutonsPistes"
SAVE=/data/boutons-sauvegarde
for C in "$DD/90-mpc-addins.conf" "$DD/zz-mpc-remap-control.conf"; do if [ -f "$C" ]; then
  sed -i "/^Environment=LD_PRELOAD=/{s#:$SO##;s#=$SO:#=#;s#=$SO\$#=#;}" "$C"
  if grep -q '^Environment=LD_PRELOAD=$' "$C"; then rm -f "$C"; fi
fi; done
rm -f "$DD/95-boutons-pistes.conf" "$D/boutonsPistes.ini" "$D/boutonsPistes.lua"; rmdir "$D" 2>/dev/null
if [ -f "$SAVE/remettre_remap.sh" ]; then sh "$SAVE/remettre_remap.sh" && echo "Ancien script remapVues remis."; fi
mkdir -p "$SAVE"
cp /data/mpc-addins/boutons-pistes/boutons.conf "$SAVE/" 2>/dev/null   # reglages gardes pour une reinstallation
rm -rf /data/mpc-addins/boutons-pistes /data/boutons_pistes
AR="$R/Force Documents/Devices/Addin Restore"      # retire s'il vient de nous et si aucun autre module n'en a besoin
if [ -f "$AR/mpc-remap-control.txt" ] && [ -z "$(ls -A /data/mpc-addins 2>/dev/null)" ]; then rm -rf "${AR:?}"; fi
for d in "$R" /sdcard /nvme /storage /data /media/*; do for n in "VST2 Plugins" Synths; do
  for p in "ABRACADABJA - VST - MPC Remap Control" "AA Utility - VST - Boutons" "Perso - VST - Boutons"; do
    if [ -d "$d/$n/$p" ]; then rm -rf "${d:?}/$n/$p"; fi
  done
done; done
systemctl daemon-reload
systemctl restart acvs && echo "Retire. MPC redemarre."
