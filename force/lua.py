# The controller script of the 32-bit machines is the MPC Live III's one. The Force has its own button names. Stops if a line is not found.
import sys
s=open(sys.argv[1]).read(); m=sys.argv[3]
L=[("MPC Remap Control 1.6 : OK","MPC Remap Control 1.8.1 %s : OK"%m.capitalize())]
if m=="force":
    L+=[("mpc.controlSurface.matrix.Press()","mpc.force.matrix.Press()"),("mpc.controlSurface.mix.Press()","mpc.force.mixer.Press()"),
        ("mpc.controlSurface.tapTempo.Press()","mpc.force.tap.Press()"),("local TOUCHER = false\n","local TOUCHER = true    -- la Force n'a pas de touches F1 a F6\n")]
for a,b in L:
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
open(sys.argv[2],"w").write(s)
