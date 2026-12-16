ROOT=$(cd "$(dirname "$0")/.." && pwd); . "$ROOT/test/simu.sh"; etat > /tmp/e0
echo "### panne"; touch $Q/broken; busybox sh $Q/tmp/mpc_remap_control_v1.0.2/installer.sh | sed "s#$Q##g"; etat > /tmp/e1; diff /tmp/e0 /tmp/e1 && echo "ETAT IDENTIQUE"
rm $Q/broken; echo "### ok"; busybox sh $Q/tmp/mpc_remap_control_v1.0.2/installer.sh | sed "s#$Q##g"; etat | cut -c35-
echo reglage > $Q/data/mpc-addins/boutons-pistes/boutons.conf; busybox sh $Q/tmp/mpc_remap_control_v1.0.2/installer.sh | grep RES; cat $Q/data/mpc-addins/boutons-pistes/boutons.conf
echo "### retirer"; busybox sh $Q/tmp/mpc_remap_control_v1.0.2/retirer.sh; etat | cut -c35-
