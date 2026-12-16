#!/bin/sh
# Device run of the Open MPC addin package (the module): install, update, uninstall. Then the regular version is put back, whatever
# happened. MPC.settings is never touched: the screen plugin's catalog package is not installed here. Run on the MPC as root.
cd "$(dirname "$0")" || exit 1
J=/data/essai_catalogue.txt
CORE=$(ls -d MPC-Remap-Control-Core-*/ | head -n 1)
NORMAL=$(ls -d mpc_remap_control_v*/ | head -n 1)
ID=/data/mpc-addins/mpc-remap-control
SO=$ID/boutons_pistes.so
[ -f "$CORE/install.sh" ] && [ -f "$NORMAL/installer.sh" ] || { echo "ARRET : dossier incomplet"; exit 1; }
etat() {   # $1 : oui si le module doit etre charge, non sinon
  sleep 30; p=$(pidof MPC | cut -d' ' -f1)
  [ -n "$p" ] || { echo "CHECK: MPC is not running"; return 1; }
  m=non; if grep -q "$SO" "/proc/$p/maps"; then m=oui; fi
  s=non; if grep -q "script Lua detecte" /tmp/boutons_pistes.log 2>/dev/null; then s=oui; fi
  echo "CHECK: MPC running, module loaded: $m, script detected: $s"
  [ "$m" = "$1" ] && [ "$s" = "$1" ]
}
poser() { rm -f /tmp/boutons_pistes.log; sh "$CORE/install.sh" -y; }
essai() {
  echo "=== $(date) | $(uname -m) | MPC OS $(grep -ao '3\.1[0-9]\.[0-9][0-9.]*' /usr/bin/MPC 2>/dev/null | sort -uV | tail -n 1)"; sha256sum "$CORE/boutons_pistes.so"
  if [ -f /data/mpc-addins/boutons-pistes/retirer.sh ]; then echo "=== regular version removed for the test"; sh /data/mpc-addins/boutons-pistes/retirer.sh; sleep 20; fi
  echo "=== 1. install"; poser && etat oui || return 1
  echo "=== 2. update"; poser && etat oui || return 1
  echo "=== 3. uninstall"; rm -f /tmp/boutons_pistes.log; sh $ID/uninstall.sh -y; etat non || return 1
  echo "=== TEST OK"
}
{
  essai || echo "=== TEST FAILED"
  echo "=== regular version put back"
  if [ -f $ID/uninstall.sh ]; then sh $ID/uninstall.sh -y; fi
  rm -f $ID/boutons.conf; rmdir $ID 2>/dev/null
  sh "$NORMAL/installer.sh"
  echo "=== FIN / END"
} 2>&1 | tee -a "$J"
