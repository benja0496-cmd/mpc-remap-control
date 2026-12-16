#!/bin/sh
# Device run of the two catalog packages: install + update (no argument), then "remove". Run on the MPC as root.
cd "$(dirname "$0")" || exit 1
J=/data/essai_catalogue.txt
CORE=$(ls -d MPC-Remap-Control-Core-*/); SCREEN=$(ls -d MPC-Remap-Control-[0-9]*/)
SO=/data/mpc-addins/mpc-remap-control/boutons_pistes.so
etat() {
  sleep 30; p=$(pidof MPC | cut -d' ' -f1)
  if [ -z "$p" ]; then echo "MPC : NE TOURNE PAS"; return 1; fi
  if grep -q "$SO" "/proc/$p/maps"; then echo "module : charge / loaded"; else echo "module : absent / not loaded"; fi
  if grep -q "script Lua detecte" /tmp/boutons_pistes.log 2>/dev/null; then echo "script : detecte / detected"; else echo "script : pas detecte / not detected"; fi
  ls -d "/nvme/VST2 Plugins/ABRACADABJA - VST - MPC Remap Control" 2>/dev/null || echo "plugin : absent"
}
poser() { rm -f /tmp/boutons_pistes.log; sh "$CORE/install.sh" -y && sh "$SCREEN/install.sh" -y; }
essai() {
  echo "=== $(date) | $(uname -m) | $(grep -ao '3\.1[0-9]\.[0-9][0-9.]*' /usr/bin/MPC | sort -uV | tail -n 1)"; sha256sum "$CORE/boutons_pistes.so"
  if [ "$1" = remove ]; then
    echo "=== uninstall"; sh "$SCREEN/uninstall.sh" -y; sh /data/mpc-addins/mpc-remap-control/uninstall.sh -y; rm -f /tmp/boutons_pistes.log; etat
    echo "=== FIN / END (uninstall)"; return
  fi
  OLD=/data/mpc-addins/boutons-pistes/retirer.sh
  if [ -f "$OLD" ]; then echo "=== ancienne installation retiree, reglages gardes"; sh "$OLD"; sleep 20; fi
  echo "=== install"; poser || { echo "ECHEC / FAILED (install)"; return; }; etat || return
  echo "=== update"; poser || { echo "ECHEC / FAILED (update)"; return; }; etat || return
  echo "=== FIN / END (install, update)"
}
essai "$1" 2>&1 | tee -a "$J"
