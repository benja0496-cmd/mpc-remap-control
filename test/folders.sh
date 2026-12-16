# Where the installer puts the plugin: no folder at all, an external drive, a copy already in Synths.
ROOT=$(cd "$(dirname "$0")/.." && pwd); PK=mpc_remap_control_v1.0.2
for cas in none external synths; do
  . "$ROOT/test/simu.sh"; rm -rf "$Q/nvme/VST2 Plugins"
  case $cas in external) mkdir -p "$Q/media/My SSD/VST2 Plugins";; synths) mkdir -p "$Q/nvme/Synths/ABRACADABJA - VST - MPC Remap Control" "$Q/media/SD/VST2 Plugins";; esac
  echo "## $cas"; busybox sh $Q/tmp/$PK/installer.sh | grep -E "folder|RESULT|STOPPED|failed" | sed "s#$Q##g"
  find $Q -path "*/tmp" -prune -o -path "*sauvegarde*" -prune -o -name "boutons-arm64.so" -print | sed "s#$Q##"
  busybox sh $Q/tmp/$PK/retirer.sh >/dev/null; echo "left: $(find $Q -path "*/tmp" -prune -o -path "*sauvegarde*" -prune -o -name "boutons-arm64.so" -print | wc -l)"
done
