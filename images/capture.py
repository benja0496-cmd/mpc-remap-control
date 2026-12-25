# Sharp pictures of the plugin's pages for the catalog and the README: same fonts, colours, places and names as skin.py, drawn at 2560 x 1256.
#   MPC_SDK=... python3 images/capture.py
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.dirname(HERE))
import spec
from PIL import Image,ImageDraw,ImageFont
K=2; S=2; Z=K*S                          # 2 x the screen, drawn twice larger again for smooth edges
BG,CARD,FIELD,LINE,TXT,MUT,RED,GRN,KEY=("#17181b","#24262b","#15161a","#3a3d45","#ffffff","#a9adb8","#e81f40","#37c97b","#2b2e35")
F=lambda w,h:ImageFont.truetype(os.environ["MPC_SDK"]+"/tools/fonts/TitilliumWeb-%s.ttf"%w,h*Z)
T=lambda t:spec.tr(t,1)
class Page:
    def __init__(s): s.im=Image.new("RGB",(1280*Z,628*Z),BG); s.d=ImageDraw.Draw(s.im)
    def box(s,b,fill,line=None,r=14,w=2): x,y,l,h=b; s.d.rounded_rectangle((x*Z,y*Z,(x+l)*Z-1,(y+h)*Z-1),r*Z,fill=fill,outline=line,width=w*Z if line else 0)
    def text(s,x,y,t,w,h,c=TXT,a="lm"): s.d.text((x*Z,y*Z),t,font=F(w,h),fill=c,anchor=a)
    def chevron(s,x,y):
        p=[(x-11,y-6),(x,y+6),(x+11,y-6)]; s.d.line([(a*Z,b*Z) for a,b in p],fill=MUT,width=4*Z,joint="curve")
        for a,b in (p[0],p[2]): s.d.ellipse(((a-2)*Z,(b-2)*Z,(a+2)*Z,(b+2)*Z),fill=MUT)
    def key(s,b,t,fill=KEY,line=LINE,c=TXT,size=26,on=False):
        s.box(b,"#4a2c37" if on else fill,"#ff3c5a" if on else line,14,5 if on else 2); f=F("SemiBold",size); l=[t]
        if f.getlength(t)>(b[2]-16)*Z and " " in t: i=t.rfind(" "); l=[t[:i],t[i+1:]]
        for k,x in enumerate(l): s.text(b[0]+b[2]/2,b[1]+b[3]/2+(k-(len(l)-1)/2)*(size+3),x,"SemiBold",size,c,"mm")
    def save(s,n): s.im.resize((1280*K,628*K),Image.LANCZOS).save(os.path.join(HERE,n),optimize=True)
def cells(n,x,y,w,h,cols,g): cw=(w-(cols-1)*g)//cols; return [(x+(i%cols)*(cw+g),y+(i//cols)*(h+g),cw,h) for i in range(n)]
# MAPPING, one button with a function on each gesture
def mapping(NAME,BTN,ACT):
    p=Page(); p.box((24,20,360,104),CARD,RED); p.text(204,57,T("APPRENDRE"),"Bold",30,TXT,"mm"); p.text(204,92,T("puis appuie sur un vrai bouton"),"Regular",23,MUT,"mm")
    p.box((400,20,560,104),CARD,LINE); p.text(424,46,T("Bouton à régler"),"Regular",23,MUT); p.text(424,90,BTN,"SemiBold",28); p.chevron(924,72)
    p.box((976,20,280,104),CARD); p.d.ellipse((998*Z,50*Z,1016*Z,68*Z),fill=GRN); p.text(1026,58,T("Actif"),"SemiBold",27); p.text(998,94,T("les réglages s'appliquent"),"Regular",22,MUT)
    for g,(h,a) in enumerate(zip(["un appui normal","deux appuis rapides","bouton maintenu une demi-seconde","Shift tenu, puis le bouton"],ACT)):
        y=144+118*g; p.box((24,y,1232,104),CARD); p.text(48,y+36,T(spec.GESTES[g]),"SemiBold",30); p.text(48,y+73,T(h),"Regular",23,MUT)
        p.box((494,y+12,750,80),FIELD,LINE,12); p.text(518,y+52,T(spec.NOM[a]),"SemiBold",28); p.chevron(1206,y+52)
    p.save(NAME)
if spec.FORCE: mapping("force_mapping.png","Navigate",[24,38,36,spec.pid(12,2)]); sys.exit()   # MACHINE=force
mapping("mapping.png","Locate",[21,20,36,spec.pid(37,1)])
# Tracks page, track 37 > its plugin
p=Page(); p.text(32,32,T("%s : que doit faire le bouton ?"%spec.GESTES[0]),"SemiBold",32); p.text(32,70,T("Actuel :"),"Regular",24,MUT); p.text(126,70,T(spec.NOM[spec.pid(37,1)]),"SemiBold",24)
p.key((696,16,190,60),T("Origine"),size=28); p.key((894,16,150,60),T("Rien"),size=28); p.key((1106,16,150,60),T("Fermer"),FIELD)
for o,t in enumerate(spec.ONGLETS): p.key((24+o*207,92,199,60),T(t),"#e6e8ec" if o==2 else CARD,None,"#17181b" if o==2 else MUT,28)
for k,(b,t) in enumerate(zip(cells(4,24,166,1232,52,4,8),("1 à 16","17 à 32","33 à 48","49 à 64"))): p.key(b,T(t),"#4f5462" if k==2 else "#1f2126","#8b909c" if k==2 else LINE,size=25)
for k,b in enumerate(cells(16,24,228,1232,64,8,8)): p.key(b,str(33+k),size=30,on=k==4)
p.text(32,396,T("Que faire avec"),"SemiBold",28); p.text(250,396,T("Piste 37"),"SemiBold",26)
for l,y in ((spec.ACT_PISTE[:7],424),(spec.ACT_PISTE[7:],520)):
    for (k,t),b in zip(l,cells(7,24,y,1232,88,7,8)): p.key(b,T(t),size=25,on=k==1)
p.save("tracks.png")
