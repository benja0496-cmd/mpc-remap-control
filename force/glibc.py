# Refuses a library that asks for a glibc newer than the one of the Force (2.31).
import re,sys
for p in sys.argv[1:]:
    v=max(tuple(map(int,x.split(b"."))) for x in re.findall(rb"GLIBC_(\d+\.\d+)",open(p,"rb").read()))
    if v>(2,31): sys.exit("%s needs glibc %d.%d"%(p,*v))
    print("glibc %d.%d: ok"%v)
