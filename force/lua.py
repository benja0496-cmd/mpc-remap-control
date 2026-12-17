# The controller script of the other machines is the MPC Live III's one. The Force has its own button names. Stops if a line is not found.
import sys
s=open(sys.argv[1]).read(); m=sys.argv[3]
L=[("MPC Remap Control 1.6 : OK","MPC Remap Control 1.8.2 %s : OK"%{"force":"Force","gen1":"Gen1","xl":"XL"}[m])]
if m=="xl":    # pas de touches F1 a F6
    L+=[("local TOUCHER = false\n","local TOUCHER = true    -- la MPC XL n'a pas de touches F1 a F6\n")]
if m=="force":
    L+=[("mpc.controlSurface.matrix.Press()","mpc.force.matrix.Press()"),("mpc.controlSurface.mix.Press()","mpc.force.mixer.Press()"),
        ("mpc.controlSurface.tapTempo.Press()","mpc.force.tap.Press()"),("local TOUCHER = false\n","local TOUCHER = true    -- la Force n'a pas de touches F1 a F6\n")]
for a,b in L:
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
open(sys.argv[2],"w").write(s)
