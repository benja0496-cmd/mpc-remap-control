# The Force's controller script is the MPC Live III's one with the Force's own button names. Stops if a line is not found.
import sys
s=open(sys.argv[1]).read()
for a,b in (("mpc.controlSurface.matrix.Press()","mpc.force.matrix.Press()"),("mpc.controlSurface.mix.Press()","mpc.force.mixer.Press()"),
            ("mpc.controlSurface.tapTempo.Press()","mpc.force.tap.Press()"),("local TOUCHER = false\n","local TOUCHER = true    -- la Force n'a pas de touches F1 a F6\n"),
            ("MPC Remap Control 1.5 : OK","MPC Remap Control 1.5 Force : OK")):
    assert s.count(a)==1,(s.count(a),a)
    s=s.replace(a,b)
open(sys.argv[2],"w").write(s)
