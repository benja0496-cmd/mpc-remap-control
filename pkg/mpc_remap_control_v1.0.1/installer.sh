#!/bin/sh
# MPC Remap Control 1.0.1 : module reglable + plugin "MPC Remap Control". Ne touche ni a MPC.settings ni au systeme (lecture seule).
# En cas de probleme, tout est remis comme avant (version precedente comprise).
set -e
cd "$(dirname "$0")"
A=/data/mpc-addins/boutons-pistes
SO=$A/boutons_pistes.so
V1=/data/boutons_pistes
SAVE=/data/boutons-sauvegarde
T=$SAVE/avant
DD=/run/systemd/system/acvs.service.d
DEV="/nvme/MPC Documents/Devices"
PL="ABRACADABJA - VST - MPC Remap Control"
PL1="Perso - VST - Boutons"         # ancien nom
PL2="AA Utility - VST - Boutons"    # ancien nom
LOG=/tmp/boutons_pistes.log
# Dossier des plugins : celui qui contient deja ce plugin, sinon le premier "VST2 Plugins" trouve (disques internes, puis SSD,
# carte ou cle), sinon /nvme/VST2 Plugins, cree ici.
VST=""
for d in /nvme /storage /sdcard /media/*; do for n in "VST2 Plugins" Synths; do for p in "$PL" "$PL2" "$PL1"; do
  if [ -z "$VST" ] && [ -d "$d/$n/$p" ]; then VST="$d/$n"; fi
done; done; done
for d in /nvme /storage /sdcard /media/*; do if [ -z "$VST" ] && [ -d "$d/VST2 Plugins" ]; then VST="$d/VST2 Plugins"; fi; done
[ -n "$VST" ] || VST="/nvme/VST2 Plugins"
stop() { echo "ARRET / STOPPED : $1"; exit 1; }
mpcpid() { p=$(pidof MPC 2>/dev/null | cut -d' ' -f1); [ -n "$p" ] || p=$(systemctl show acvs -p MainPID | sed 's/.*=//'); [ "$p" = 0 ] || echo "$p"; }
remettre() {   # l'etat sauvegarde dans $T
  for f in 90-mpc-addins.conf 95-boutons-pistes.conf; do
    if [ -f "$T/$f" ]; then cp "$T/$f" "$DD/$f"; else rm -f "$DD/$f"; fi
  done
  rm -rf "$A" "$DEV/BoutonsPistes"
  if [ -d "$T/addin" ]; then cp -r "$T/addin" "$A"; fi
  if [ -d "$T/script" ]; then cp -r "$T/script" "$DEV/BoutonsPistes"; fi
  rm -rf "${VST:?}/$PL" "${VST:?}/$PL1" "${VST:?}/$PL2"
  if [ -d "$T/plugin" ]; then cp -r "$T/plugin" "$VST/$PL"; fi
  if [ -d "$T/plugin1" ]; then cp -r "$T/plugin1" "$VST/$PL1"; fi
  if [ -d "$T/plugin2" ]; then cp -r "$T/plugin2" "$VST/$PL2"; fi
  if [ -n "$NOUVEAU_REMAP" ]; then sh "$SAVE/remettre_remap.sh"; fi
}
annuler() {
  echo "PROBLEME : $1. Je remets tout comme avant. / Something failed: putting everything back."
  cp "$LOG" "$LOG.echec" 2>/dev/null || true
  remettre
  systemctl daemon-reload; systemctl reset-failed acvs 2>/dev/null || true; systemctl restart acvs || true
  echo "--- journal"; cat "$LOG.echec" 2>/dev/null || true
  journalctl -u acvs -n 30 --no-pager 2>/dev/null || true
  exit 1
}
[ "$(uname -m)" = aarch64 ] || stop "cette version est pour MPC Gen2 (64 bits)"
[ -d "$DEV" ] || stop "dossier introuvable : $DEV"
grep -q "MPC LIVE III" /proc/asound/cards || stop "ce n'est pas une MPC Live III"
mkdir -p "$VST" || stop "impossible de creer / cannot create : $VST"
echo "Dossier des plugins / plugin folder : $VST"
chmod 755 boutons_pistes.so
LD_PRELOAD=$PWD/boutons_pistes.so /bin/true 2>/tmp/bp.err || stop "le module ne se charge pas"
[ ! -s /tmp/bp.err ] || { cat /tmp/bp.err; stop "le module ne se charge pas"; }

# 1. Sauvegarde
rm -rf "$T"; mkdir -p "$T" "$DD"
for f in 90-mpc-addins.conf 95-boutons-pistes.conf; do if [ -f "$DD/$f" ]; then cp "$DD/$f" "$T/"; fi; done
if [ -d "$A" ]; then cp -r "$A" "$T/addin"; fi
if [ -d "$DEV/BoutonsPistes" ]; then cp -r "$DEV/BoutonsPistes" "$T/script"; fi
if [ -d "$VST/$PL" ]; then cp -r "$VST/$PL" "$T/plugin"; fi
if [ -d "$VST/$PL1" ]; then cp -r "$VST/$PL1" "$T/plugin1"; fi
if [ -d "$VST/$PL2" ]; then cp -r "$VST/$PL2" "$T/plugin2"; fi

# 2. L'ancien script remapVues est range (pas supprime) : la nouvelle methode le remplace
NOUVEAU_REMAP=""
R=$(find "$DEV" -type f -name 'remapVues.ini' | head -n 1)
if [ -n "$R" ]; then
  RD=$(dirname "$R"); mkdir -p "$SAVE/remapVues"
  mv "$RD"/remapVues.* "$SAVE/remapVues/"
  printf '#!/bin/sh\nmkdir -p "%s"\ncp "%s"/remapVues.* "%s/"\n' "$RD" "$SAVE/remapVues" "$RD" > "$SAVE/remettre_remap.sh"
  NOUVEAU_REMAP=1
  echo "Ancien script remapVues range dans $SAVE/remapVues"
else echo "Ancien script remapVues : pas trouve"; fi

# 3. Installation, en gardant les autres modules
rm -f "$DD/95-boutons-pistes.conf"; systemctl daemon-reload
OLD=$(systemctl show acvs -p Environment | tr ' ' '\n' | sed 's/^Environment=//' | sed -n 's/^LD_PRELOAD=//p' | tail -n 1)
echo "Modules deja presents : ${OLD:-aucun}"
case ":$OLD:" in *":$SO:"*) NEW=$OLD ;; *) NEW=${OLD:+$OLD:}$SO ;; esac
mkdir -p "$A" "$DEV/BoutonsPistes"
cp boutons_pistes.so "$SO.new"; mv "$SO.new" "$SO"; chmod 755 "$SO"
cp retirer.sh "$A/"
if [ ! -f "$A/boutons.conf" ] && [ -f "$SAVE/boutons.conf" ]; then cp "$SAVE/boutons.conf" "$A/"; fi
rm -rf "${VST:?}/$PL" "${VST:?}/$PL1" "${VST:?}/$PL2"; cp -r "$PL" "$VST/"
TACTILE=""
if grep -q '^local TOUCHER *= *true' "$DEV/BoutonsPistes/boutonsPistes.lua" 2>/dev/null; then TACTILE=1; fi
cp boutonsPistes.ini boutonsPistes.lua "$DEV/BoutonsPistes/"
if [ -n "$TACTILE" ]; then   # methode tactile choisie auparavant : on la garde
  sed -i 's/^local TOUCHER = false/local TOUCHER = true/' "$DEV/BoutonsPistes/boutonsPistes.lua"; echo "Methode tactile du mixeur : gardee"
fi
C=$DD/90-mpc-addins.conf
{ if [ -f "$C" ]; then grep -v '^Environment=LD_PRELOAD=' "$C"; else echo "[Service]"; fi; echo "Environment=LD_PRELOAD=$NEW"; } > "$C.new"
mv "$C.new" "$C"
rm -f "$LOG"; sync
echo "Redemarrage de MPC, controle pendant 40 secondes... / Restarting MPC, checking for 40 seconds..."
systemctl daemon-reload
systemctl restart acvs || annuler "MPC ne demarre pas"
sleep 20
P1=$(mpcpid); [ -n "$P1" ] || annuler "MPC ne tourne pas"
grep -q "$SO" "/proc/$P1/maps" || annuler "module absent de MPC"
sleep 20
[ "$(mpcpid)" = "$P1" ] || annuler "MPC a redemarre tout seul"
rm -rf "$V1"
echo "--- journal"; cat "$LOG" 2>/dev/null || echo "(vide)"
if grep -q "script Lua detecte" "$LOG" 2>/dev/null; then echo "RESULTAT : la version 1.0.1 est active. / RESULT: version 1.0.1 is active."
else echo "RESULTAT : MPC tourne, mais script Lua pas encore detecte. Verifie Preferences > Enhancements. / Script not detected yet: check Preferences > Enhancements."; fi
if [ -f "$DEV/Addin Restore/addin_restore.lua" ]; then echo "PERMANENT : oui / yes (Addin Restore)"
else echo "PERMANENT : pas encore, il manque le patch MPC Add-Ins (Addin Restore). / Not yet: install Addin Restore to keep it after a reboot."; fi
