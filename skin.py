# Dessine l'ecran du plugin Boutons. Les listes sont dessinees ici : la liste native de la MPC est vide pour un plugin externe.
import sys,os,shutil
SDK=os.environ["MPC_SDK"]; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path[:0]=[SDK+"/tools",HERE]
import gen_ui as G, spec
from PIL import Image,ImageDraw,ImageFont
OUT=SDK+"/plugins/%s/skins"%({"live3":"Boutons","force":"BoutonsForce","gen1":"BoutonsGen1","xl":"BoutonsXL"}[spec.MACHINE]); shutil.rmtree(OUT,ignore_errors=True); os.makedirs(OUT)
BG,CARD,FIELD,LINE,TXT,MUT,RED,GRN,ORG=("#17181b","#24262b","#15161a","#3a3d45","#ffffff","#a9adb8","#e81f40","#37c97b","#f2a33a")
KEY="#2b2e35"
F=lambda w,h:ImageFont.truetype(SDK+"/tools/fonts/TitilliumWeb-%s.ttf"%w,h)
LG=0
T=lambda t:spec.tr(t,LG)          # chaque image de texte existe en deux langues : nom_0 (francais), nom_1 (anglais)
N=lambda x:"%s_%d.png"%(x,LG)
def save(im,n): im.save(os.path.join(OUT,n)); return n
S=3
def card(w,h,fill,outline=None,width=2,r=14):
    im=Image.new("RGBA",(w*S,h*S),(0,0,0,0)); ImageDraw.Draw(im).rounded_rectangle((S,S,w*S-S-1,h*S-S-1),r*S,fill=fill,outline=outline,width=width*S if outline else 0)
    return im.resize((w,h),Image.LANCZOS)
def brut(im,xy,t,w,h,c,anchor="lm"): ImageDraw.Draw(im).text(xy,t,font=F(w,h),fill=c,anchor=anchor)
def text(im,xy,t,w,h,c,anchor="lm"): brut(im,xy,T(t),w,h,c,anchor)
def button(name,w,h,fill,outline,title,sub=None,tc=TXT,sc=MUT,size=28,weight="SemiBold"):
    im=card(w,h,fill,outline); title=T(title)
    if sub: brut(im,(w//2,h//2-15),title,"Bold",30,tc,"mm"); text(im,(w//2,h//2+20),sub,"Regular",23,sc,"mm")
    else:
        lines=[title]
        if F(weight,size).getlength(title)>w-20:                       # deux lignes plutot que de petites lettres
            i=title.rfind(" ",0,title.index("(")) if "(" in title else title.rfind(" "); lines=[title[:i],title[i+1:]]
        while max(F(weight,size).getlength(x) for x in lines)>w-12 and size>22: size-=1
        assert max(F(weight,size).getlength(x) for x in lines)<=w-8,(title,w)
        for k,x in enumerate(lines): brut(im,(w//2,h//2+(k-(len(lines)-1)/2)*(size+3)),x,weight,size,tc,"mm")
    return save(im,name)
APP=(24,20,360,104); BTN=(400,20,560,104); STA=(976,20,280,104)
ROWX,ROWY,ROWW,ROWH,ROWP=24,144,1232,104,118; VALX=470; VALW=ROWW-VALX-12
save(Image.new("RGBA",(8,8),(0,0,0,0)),"vide.png")
OY=lambda i:16+i*108                # rangees de la page OPTIONS
for LG in (0,1):
    button(N("apprendre_off"),APP[2],APP[3],CARD,RED,"APPRENDRE","puis appuie sur un vrai bouton")
    button(N("apprendre_on"),APP[2],APP[3],RED,RED,"J'ÉCOUTE…","appuie sur le bouton à régler",TXT,"#ffffff")
    st=[("Module absent","à réinstaller",RED),("Actif","les réglages s'appliquent",GRN),("Script absent","voir Enhancements",ORG),("Désactivé","fonctions d'origine",MUT),
        ("Redémarre la MPC","éteins puis rallume",ORG),*((("MockbaMod","à retirer d'abord",ORG),("Autre machine","voir GitHub",RED),("Dossier absent","%s introuvable"%("Force Documents" if spec.FORCE else "MPC Documents"),RED)) if not spec.LIVE3 else (("Addin Restore","manque : voir GitHub",ORG),("Autre machine","MPC Live III seulement",RED)))]
    strip=Image.new("RGBA",(STA[2],STA[3]*len(st)),(0,0,0,0))
    for i,(a,b,c) in enumerate(st):
        im=card(STA[2],STA[3],CARD); ImageDraw.Draw(im).ellipse((22,30,40,48),fill=c)
        text(im,(50,38),a,"SemiBold",27 if len(T(a))<15 else 24,TXT); text(im,(22,74),b,"Regular",22,MUT); strip.paste(im,(0,STA[3]*i))
    save(strip,N("statut"))
    bg=Image.new("RGB",(1280,628),BG)
    def put(im,x,y): bg.paste(im,(x,y),im)
    def chevron(x,y): ImageDraw.Draw(bg).line([(x-11,y-6),(x,y+6),(x+11,y-6)],fill=MUT,width=4,joint="curve")
    put(card(BTN[2],BTN[3],CARD,LINE),BTN[0],BTN[1]); text(bg,(BTN[0]+24,BTN[1]+26),"Bouton à régler","Regular",23,MUT); chevron(BTN[0]+BTN[2]-36,BTN[1]+BTN[3]//2)
    for g,h in enumerate(["un appui normal","deux appuis rapides","bouton maintenu une demi-seconde","Shift tenu, puis le bouton"]):
        y=ROWY+g*ROWP
        put(card(ROWW,ROWH,CARD),ROWX,y); text(bg,(ROWX+24,y+36),spec.GESTES[g],"SemiBold",30,TXT); text(bg,(ROWX+24,y+73),h,"Regular",23,MUT)
        put(card(VALW,ROWH-24,FIELD,LINE,2,12),ROWX+VALX,y+12); chevron(ROWX+ROWW-50,y+ROWH//2)
    save(bg,N("page1"))
    bg=Image.new("RGB",(1280,628),BG)
    for i,(a,b) in enumerate([("Language / Langue","La langue de cet écran."),("Remappage","Coupe tous les réglages d'un coup. Les boutons retrouvent leur fonction d'origine."),
     ("Remettre ce bouton","Le bouton choisi sur la page MAPPING reprend le réglage de départ."),("Tout remettre","Tous les boutons reprennent leur réglage de départ.")]):
        y=OY(i); put(card(ROWW,100,CARD),ROWX,y); text(bg,(ROWX+24,y+33),a,"SemiBold",30,TXT); text(bg,(ROWX+24,y+71),b,"Regular",23,MUT)
    for i,t in enumerate(["« Origine » garde la fonction de la MPC. « Rien » rend le geste muet.","Play, Stop, Rec, Menu, Shift et les boutons de pistes ne sont jamais remappés." if spec.FORCE else "Play, Play Start, Stop, Rec, Overdub, Menu et Shift ne sont jamais remappés.",
     "Les réglages restent actifs dans tous les projets, même sans ce plugin."]): text(bg,(48,484+i*44),t,"Regular",24,MUT)
    save(bg,N("page2"))
    button(N("actif_on"),200,76,GRN,GRN,"Activé",tc="#08130d"); button(N("actif_off"),200,76,FIELD,LINE,"Coupé")
    button(N("remettre_off"),200,76,FIELD,LINE,"Remettre"); button(N("remettre_on"),200,76,ORG,ORG,"Fait",tc="#1a1104")
    button(N("fermer"),150,60,FIELD,LINE,"Fermer",size=26)
    for i,t in enumerate(["Quel bouton veux-tu régler ?"]+["%s : que doit faire le bouton ?"%g for g in spec.GESTES]+["Étape %d de la macro : que faut-il faire ?"%(i+1) for i in range(spec.NE)]):
        im=Image.new("RGB",(1280,628),BG); text(im,(32,46 if i==0 else 32),t,"SemiBold",34 if i==0 else 32,TXT)
        if i: text(im,(32,70),"Actuel :","Regular",24,MUT)
        save(im,N("liste%d"%(i+1)))
LG=0
# --- habillage
style=dict(G.DEFAULT_STYLE); style["accent"]="ffe81f40"
D=G.obj(("version",1),("handleName","Data"))
def bd(on,off,i,n,h="Data"): return G.obj(("version",2),("onImage",on),("offImage",off),("buttonId",i),("numButtonsInGroup",n),("handleName",h),("gestureBehaviour","Instant"))
def btn(n,on,off,i,k,b,remap=(),inv=None): return G.entry(n,"Button",bd(on,off,i,k),"%d %d %d %d"%b,"No","Show","Always",remap,inv)
def img(i,inv=None): return G.entry("fond","Image",G.obj(("version",2),("imageType","Regular"),("colour","0"),("image",i)),"0 0 1280 628","No","Show","Always",(),inv)
NL=len(spec.LISTES); NO=len(spec.ONGLETS); NA=len(spec.ACTIONS); NBT=len(spec.BOUTONS); PL,PO="Parameter 10","Parameter 11"
PBUS=19+spec.NE+2*(4+spec.NM+1)
PLG="Parameter %d"%(PBUS+1); ENB=PBUS+2; ENG=ENB+1; ENE=ENG+4; ENP=ENE+spec.NE   # langue ; memes valeurs avec les noms anglais
vl=lambda l:["IndexedEnabling/%d/2/%s"%(l,PLG)]
def img2(i): return [img("%s_%d.png"%(i,l),vl(l)) for l in (0,1)]
def btn2(n,on,off,i,k,b,remap=()): return [btn(n,"%s_%d.png"%(on,l),"%s_%d.png"%(off,l),i,k,b,remap,vl(l)) for l in (0,1)]
def lab2(n,ps,h,b): return [G.entry(n,"Label",G.label_data("Value","ffffffff",h,"left verticallyCentred",None,"SemiBold"),"%d %d %d %d"%b,"No","Show","Always",[("Data","Parameter %d"%p)],vl(l)) for l,p in enumerate(ps)]
def film2(n,i,k,b,p): return [G.entry(n,"Image",G.obj(("version",2),("imageType","FilmStrip"),("colour","0"),("image","%s_%d.png"%(i,l)),("numFrames",k),("handleName","Data")),"%d %d %d %d"%b,"No","Show","Always",[("Data",p)],vl(l)) for l in (0,1)]
TX=lambda rang,l:"Parameter %d"%(19+spec.NE+2*rang+l)   # ligne l du texte : gestes 0-3, macros 4-11, macro affichee 12
def ligne(rang,l,x,y,w,c="ffc9cdd8"): return G.entry("chaine %d.%d"%(rang,l),"Label",G.label_data("Value",c,36,"left verticallyCentred",None,"Regular"),"%d %d %d 36"%(x,y-3,w),"No","Show","Always",[("Data",TX(rang,l))])
def champ(w,h,vh,ps): # la molette regle la valeur ; un toucher ouvre la liste (poignee Ouvrir)
    return [G.focus_child(style,(w,h)),*lab2("valeur",ps,vh,(24,0,w-90,h))]
def champs(w,h,vh,k,ps): return G.component_definition([],champ(w,h,vh,ps)+[btn("ouvrir","vide.png","vide.png",k,NL,(0,0,w,h),[("Data",PL)])],"00000000")
def bouton(w,h,on,off): # le bouton invisible reste au-dessus du cadre de selection, qui prendrait le toucher
    return G.component_definition([G.action("Enter Pressed","Toggle Switch","Data","")],[*btn2("image",on,off,1,1,(0,0,w,h)),G.focus_child(style,(w,h)),btn("toucher","vide.png","vide.png",1,1,(0,0,w,h))],"00000000")
def grille(fond,items,cols,x0,y0,w,h,poignee,n,size=26,gap=10): # cases peintes dans le fond ; boutons invisibles, sans etat
    cw=(w-(cols-1)*gap)//cols; rows=-(-len(items)//cols); ch=min(84,(h-(rows-1)*gap)//rows); out=[]
    assert ch>=48
    for k,(i,t,*autre) in enumerate(items): out.append(case(fond,i,t,(x0+(k%cols)*(cw+gap),y0+(k//cols)*(ch+gap),cw,ch),*(autre or (poignee,n)),size))
    return out
def case(fond,i,t,b,poignee,n,size=26):
    button("_case.png",b[2],b[3],KEY,LINE,t,size=size); c=Image.open(OUT+"/_case.png"); fond.paste(c,b[:2],c)
    return btn(t,"vide.png","vide.png",i,n,b,[("Data",poignee)])
fermer=lambda:btn2("fermer","fermer","fermer",0,NL,(1106,16,150,60),[("Data",PL)])
IX=[(i,a,t) for i,(a,t) in enumerate(spec.ACTIONS)]
defs=[("choix bouton",champs(BTN[2],66,44,1,(2,ENB)))]+[("choix %d"%g,champs(VALW,ROWH-24,40,2+g,(3+g,ENG+g))) for g in range(4)]
defs+=[("apprendre",bouton(APP[2],APP[3],"apprendre_on","apprendre_off")),("actif",bouton(200,76,"actif_on","actif_off")),("remettre",bouton(200,76,"remettre_on","remettre_off"))]
PQ,PR,PP,PM="Parameter 14","Parameter 15","Parameter 16","Parameter 17"; 
PF,PB="Parameter 12","Parameter 13"; NF=spec.NC+3
def vis(k): return ["IndexedEnabling/%d/%d/%s"%(k,NL,PL)]
for LG in (0,1):
    f=Image.open(OUT+"/"+N("liste1")); g1=grille(f,[(i,b) for i,(b,_) in enumerate(spec.BOUTONS)],6,24,96,1232,512,PB,NBT+1); save(f,N("liste1"))
LG=0
defs.append(("liste boutons",G.component_definition([],img2("liste1")+fermer()+g1,"ff17181b")))
HAUT=160     # les pages des onglets commencent sous la rangee d'onglets
def anneau(w,h):   # le choix actuel : entoure de rouge, texte toujours lisible
    n="rond_%dx%d.png"%(w,h)
    if not os.path.exists(OUT+"/"+n):
        im=Image.new("RGBA",(w*S,h*S),(0,0,0,0)); ImageDraw.Draw(im).rounded_rectangle((S,S,w*S-S-1,h*S-S-1),14*S,fill=(232,31,64,40),outline=(255,60,90,255),width=5*S); save(im.resize((w,h),Image.LANCZOS),n)
    return n
def fixe(i,b,inv): return G.entry("fond","Image",G.obj(("version",2),("imageType","Regular"),("colour","0"),("image",i)),"%d %d %d %d"%b,"No","Show","Always",(),inv)
NROND=1+NO*spec.NC
def places(n,x,y,w,h,cols,gap): cw=(w-(cols-1)*gap)//cols; return [(x+(i%cols)*(cw+gap),y-HAUT+(i//cols)*(h+gap),cw,h) for i in range(n)]
def pose(f,o,cs,size=26):   # cs : (case, texte, place)
    for i,t,b in cs: case(f,i,t,b,PF,NF,size)
# les anneaux avant les boutons : une image posee par-dessus prendrait le toucher
def touches(o,cs): return [fixe(anneau(b[2],b[3]),b,["IndexedEnabling/%d/%d/%s"%(1+o*spec.NC+i,NROND,PR)]) for i,_,b in cs]+[btn("case","vide.png","vide.png",i,NF,b,[("Data",PF)]) for i,_,b in cs]
def page(o,cs,dessin,extra=(),size=26):
    global LG
    for LG in (0,1):
        f=Image.new("RGB",(1280,628-HAUT),BG); dessin(f); pose(f,o,cs,size); save(f,N("grille%d"%o))
    LG=0
    fond=[G.entry("fond","Image",G.obj(("version",2),("imageType","Regular"),("colour","0"),("image","grille%d_%d.png"%(o,l))),"0 0 1280 %d"%(628-HAUT),"No","Show","Always",(),vl(l)) for l in (0,1)]
    defs.append(("onglet %d"%o,G.component_definition([],fond+list(extra)+touches(o,cs),"ff17181b")))
noms=lambda o:[t for _,t in spec.CASES[o]]
suite=lambda o,pl,d=0:[(d+i,noms(o)[d+i],b) for i,b in enumerate(pl)]
sous=lambda t,y:(lambda f:text(f,(32,y-HAUT),t,"Regular",24,MUT))
# 0 Vues
page(0,suite(0,places(6,24,200,1232,72,6,8))+suite(0,places(24,24,318,1232,68,6,8),6),lambda f:(sous("Mixer",181)(f),sous("Autres vues",298)(f)))
# 1 Deplacer
dep=[]; rangs=[]
for c,(l,x,lw,cw,nb) in enumerate(((("Piste précédente","Piste suivante")+(() if spec.SANS_STEP else ("Step Prev","Step Next")),32,214,96,4),(("Matrice haut","Matrice bas","Matrice gauche","Matrice droite"),704,200,112,3))):
    for r,t in enumerate(l):
        y=172-HAUT+r*84; rangs.append((t,x,y+37)); dep+=[(len(dep)+k,"x%d"%(1,4,8,16)[k],(x+lw+k*(cw+8),y,cw,74)) for k in range(nb)]
page(1,dep+suite(1,places(2,24,340,630,158,2,8) if spec.SANS_STEP else places(6,24,524,1232,82,6,8),len(dep)),lambda f:[text(f,(x,y),t,"SemiBold",26,TXT) for t,x,y in rangs])
# 2 Pistes : 4 pages de 16 numeros, puis quoi faire de la piste choisie
PBQ=places(4,24,166,1232,52,4,8); PNU=places(16,24,228,1232,64,8,8)
quoi=lambda l,d,y=424:[(d+i,t,b) for i,((_,t),b) in enumerate(zip(l,places(len(l),24,y,1232,88,7,8)))]
def deuxrangs(l,d,n): return quoi(l[:n],d)+quoi(l[n:],d+n,520)      # les effets toujours sur la seconde rangee
AP=deuxrangs(spec.ACT_PISTE,16,7); AB=deuxrangs(spec.ACT_BUS,0,6)
ex=[]
for q_ in range(4):
    for LG in (0,1):
        f=Image.new("RGB",(1280,210),BG)
        for k,t in enumerate(("1 à 16","17 à 32","33 à 48","49 à 64")): button("_b.png",PBQ[k][2],52,"#4f5462" if k==q_ else "#1f2126","#8b909c" if k==q_ else LINE,t,size=25); c=Image.open(OUT+"/_b.png"); f.paste(c,PBQ[k][:2],c)
        for k in range(16): button("_b.png",PNU[k][2],64,KEY,LINE,str(16*q_+k+1),size=30); c=Image.open(OUT+"/_b.png"); f.paste(c,PNU[k][:2],c)
        save(f,N("banque%d"%q_))
    LG=0
    kb=[G.entry("fond","Image",G.obj(("version",2),("imageType","Regular"),("colour","0"),("image","banque%d_%d.png"%(q_,l))),"0 0 1280 210","No","Show","Always",(),vl(l)) for l in (0,1)]
    kb+=[fixe(anneau(PNU[k][2],64),PNU[k],["IndexedEnabling/%d/%d/%s"%(16*q_+k,spec.NP,PP)]) for k in range(16)]
    defs.append(("banque %d"%q_,G.component_definition([],kb,"ff17181b"))); ex.append(G.entry("banque","banque %d"%q_,D,"0 0 1280 210","No","Show","Always",(),["IndexedEnabling/%d/4/%s"%(q_,PQ)]))
os.remove(OUT+"/_b.png")
ex+=[btn("pistes","vide.png","vide.png",k,4,PBQ[k],[("Data",PQ)]) for k in range(4)]+[btn("piste","vide.png","vide.png",k,NF,PNU[k],[("Data",PF)]) for k in range(16)]
qui=lambda ps:[G.entry("qui","Label",G.label_data("Value","ffffffff",38,"left verticallyCentred",None,"SemiBold"),"250 %d 600 40"%(376-HAUT),"No","Show","Always",[("Data",p)],vl(l)) for l,p in enumerate(ps)]
titre=lambda f:text(f,(32,396-HAUT),"Que faire avec","SemiBold",28,TXT)
page(2,AP,titre,ex+qui((PP,"Parameter %d"%ENP)),25)
# 3 Sorties
BU="Parameter %d"%PBUS; PBU=places(8,24,174,1232,88,8,8)+places(7,24,270,1232,88,7,8); NB_=["Submix %d"%i for i in range(1,9)]+["Return %d"%i for i in range(1,5)]+["Master (1/2)","Out 3/4","Out 5/6"]
def sorties(f):
    titre(f)
    for t,b in zip(NB_,PBU): button("_b.png",b[2],b[3],KEY,LINE,t,size=26); c=Image.open(OUT+"/_b.png"); f.paste(c,b[:2],c)
ex=[fixe(anneau(b[2],b[3]),b,["IndexedEnabling/%d/15/%s"%(k,BU)]) for k,b in enumerate(PBU)]+[btn("sortie","vide.png","vide.png",k,15,b,[("Data",BU)]) for k,b in enumerate(PBU)]
page(3,AB,sorties,ex+qui((BU,BU)),25); os.remove(OUT+"/_b.png")
# 4 Commandes
page(4,suite(4,places(6,24,172,1232,120,3,10)) if spec.SANS_STEP else suite(4,places(6,24,172,1232,88,6,8))+suite(4,places(15,24,318,1232,90,5,10),6),(lambda f:None) if spec.SANS_STEP else sous("Mode des 16 boutons Step",290))
# 5 Macros : une grande case par macro, sa chaine en dessous
MA=[(k,"",(24+(k//4)*621,10+(k%4)*112,611,102)) for k in range(spec.NM)]
for LG in (0,1):
    f=Image.new("RGB",(1280,628-HAUT),BG)
    for k,_,b in MA: c=card(b[2],b[3],KEY,LINE); text(c,(20,24),noms(5)[k],"SemiBold",29,TXT); f.paste(c,b[:2],c)
    save(f,N("grille5"))
LG=0
defs.append(("onglet 5",G.component_definition([],[G.entry("fond","Image",G.obj(("version",2),("imageType","Regular"),("colour","0"),("image","grille5_%d.png"%l)),"0 0 1280 %d"%(628-HAUT),"No","Show","Always",(),vl(l)) for l in (0,1)]
 +[ligne(4+k,l,b[0]+20,b[1]+40+l*28,b[2]-34) for k,_,b in MA for l in (0,1)]+touches(5,MA),"ff17181b")))
# la rangee d'onglets : une bande de NO images qui suit l'onglet ; Origine et Rien sont peints dans les titres
PON=[(24+o*207,92,199,60) for o in range(NO)]; PCO=((0,(696,16,190,60)),(1,(894,16,150,60)))
for LG in (0,1):
    bande=Image.new("RGB",(1232,60*NO),BG)
    for k in range(NO):
        for o,t in enumerate(spec.ONGLETS): button("_case.png",199,60,"#e6e8ec" if o==k else CARD,None,t,tc="#17181b" if o==k else MUT); c=Image.open(OUT+"/_case.png"); bande.paste(c,(o*207,60*k),c)
    save(bande,N("onglets"))
    for g in range(4+spec.NE):
        f=Image.open(OUT+"/"+N("liste%d"%(g+2))); pose(f,0,[(i,spec.ACTIONS[i][1],b) for i,b in PCO],28); f.save(OUT+"/"+N("liste%d"%(g+2)))
LG=0
os.remove(OUT+"/_case.png"); communs=film2("onglets","onglets",NO,(24,92,1232,60),PO)
communs+=[btn(spec.ONGLETS[o],"vide.png","vide.png",o,NO,PON[o],[("Data",PO)]) for o in range(NO)]
communs+=[btn(spec.ACTIONS[i][1],"vide.png","vide.png",spec.NC+i,NF,b,[("Data",PF)]) for i,b in PCO]
# titres : une image et une valeur par geste ou etape, dans un bloc par langue (une visibilite dans l'autre)
kids=[]
for l in (0,1):
    t_=[]
    for g in range(4+spec.NE):
        t_.append(img("liste%d_%d.png"%(g+2,l),vis(2+g)))
        t_.append(G.entry("actuel","Label",G.label_data("Value","ffffffff",36,"left verticallyCentred",None,"SemiBold"),"126 52 560 36","No","Show","Always",[("Data","Parameter %d"%((3,ENG)[l]+g if g<4 else (18,ENE)[l]+g-4))],vis(2+g)))
    defs.append(("titres %d"%l,G.component_definition([],t_,"00000000")))
    kids.append(G.entry("titres","titres %d"%l,D,"0 0 1280 628","No","Show","Always",(),vl(l)))
kids+=fermer()+communs
kids+=[G.entry("onglet","onglet %d"%o,D,"0 %d 1280 %d"%(HAUT,628-HAUT),"Children","Show","Always",[("Data",PF)],["IndexedEnabling/%d/%d/%s"%(o,NO,PO)]) for o in range(NO)]
for LG in (0,1): button(N("vide_etape"),348,60,KEY,LINE,"Laisser cette étape vide",size=28)
LG=0
defs.append(("vide etape",G.component_definition([],btn2("vide etape","vide_etape","vide_etape",spec.NC,NF,(0,0,348,60),[("Data",PF)]),"00000000")))
kids.append(G.entry("vide etape","vide etape",D,"696 16 348 60","No","Show","Always",[("Data",PF)],["RangedEnabling/6/%d/%d/%s"%(5+spec.NE,NL,PL)]))
defs.append(("liste fonctions",G.component_definition([],kids,"ff17181b")))
def use(n,d,p,b,inv=None,foc="Yes"): return G.entry(n,d,D,"%d %d %d %d"%b,foc,"Show","Always",[("Data","Parameter %d"%p)],inv)
p1=[*img2("page1"),use("apprendre","apprendre",1,APP),use("choix","choix bouton",2,(BTN[0],BTN[1]+38,BTN[2],66)),
 *film2("statut","statut",len(spec.STATUTS),STA,"Parameter 0")]
p1+=[use(spec.GESTES[g],"choix %d"%g,3+g,(ROWX+VALX,ROWY+g*ROWP+12,VALW,ROWH-24)) for g in range(4)]
p1[-4:]=[x for g in range(4) for x in (ligne(g,0,ROWX+VALX+184,ROWY+g*ROWP+20,506),ligne(g,1,ROWX+VALX+184,ROWY+g*ROWP+52,506),p1[len(p1)-4+g])]
p1+=[use("liste boutons","liste boutons",13,(0,0,1280,628),vis(1),"Children"),use("liste fonctions","liste fonctions",12,(0,0,1280,628),["RangedEnabling/2/5/%d/%s"%(NL,PL)],"Children")]
bx=ROWX+ROWW-224
bande=Image.new("RGB",(420,152),CARD)     # deux langues cote a cote, la choisie en rouge
for k in (0,1):
    for m,t in enumerate(("Français","English")): button("_l.png",200,76,RED if m==k else FIELD,RED if m==k else LINE,t); c=Image.open(OUT+"/_l.png"); bande.paste(c,(m*220,76*k),c)
save(bande,"langue.png"); os.remove(OUT+"/_l.png"); lx=bx-220
p2=[*img2("page2"),G.entry("langue","Image",G.obj(("version",2),("imageType","FilmStrip"),("colour","0"),("image","langue.png"),("numFrames",2),("handleName","Data")),"%d %d 420 76"%(lx,OY(0)+12),"No","Show","Always",[("Data",PLG)])]
p2+=[btn(t,"vide.png","vide.png",m,2,(lx+m*220,OY(0)+12,200,76),[("Data",PLG)]) for m,t in enumerate(("Francais","English"))]
p2+=[use("actif","actif",7,(bx,OY(1)+12,200,76)),use("remettre","remettre",8,(bx,OY(2)+12,200,76)),use("tout","remettre",9,(bx,OY(3)+12,200,76))]
# page MACROS : 8 macros en haut, leurs 8 etapes dessous
MX=lambda i:24+i*155; EX=lambda e:24; EY=lambda e:124+e*100; FX=220
EW,EH=1232,90; bande=Image.new("RGB",(1232,80*spec.NM),BG)
for k in range(spec.NM):
    for m in range(spec.NM): button("_m.png",147,80,RED if m==k else CARD,None,"Macro %d"%(m+1),tc=TXT if m==k else MUT); c=Image.open(OUT+"/_m.png"); bande.paste(c,(m*155,80*k),c)
save(bande,"macros.png"); os.remove(OUT+"/_m.png")
for LG in (0,1):
    bg=Image.new("RGB",(1280,628),BG)
    for e in range(spec.NE):
        put(card(EW,EH,CARD),EX(e),EY(e)); text(bg,(EX(e)+24,EY(e)+EH//2),"Étape %d"%(e+1),"SemiBold",30,TXT)
        put(card(EW-FX-8,EH-16,FIELD,LINE,2,12),EX(e)+FX,EY(e)+8); chevron(EX(e)+EW-44,EY(e)+EH//2)
    text(bg,(32,604),"Pour lancer la macro : page MAPPING, choisis un geste, puis l'onglet Macros.","Regular",23,MUT)
    save(bg,N("page3")); button(N("vider_off"),250,64,FIELD,LINE,"Vider la macro",size=26); button(N("vider_on"),250,64,ORG,ORG,"Vidée",tc="#1a1104",size=26)
LG=0
defs+=[("etape %d"%e,champs(EW-FX-8,EH-16,38,6+e,(18+e,ENE+e))) for e in range(spec.NE)]+[("vider",bouton(250,64,"vider_on","vider_off"))]
p3=[*img2("page3"),G.entry("macros","Image",G.obj(("version",2),("imageType","FilmStrip"),("colour","0"),("image","macros.png"),("numFrames",spec.NM),("handleName","Data")),"24 24 1232 80","No","Show","Always",[("Data",PM)])]
p3+=[btn("macro %d"%(m+1),"vide.png","vide.png",m,spec.NM,(MX(m),24,147,80),[("Data",PM)]) for m in range(spec.NM)]
p3+=[use("etape %d"%(e+1),"etape %d"%e,18+e,(EX(e)+FX,EY(e)+8,EW-FX-8,EH-16)) for e in range(spec.NE)]+[use("vider","vider",18+spec.NE,(1006,540,250,64))]
p3+=[ligne(12,0,32,526,950,"ffffffff"),ligne(12,1,32,555,950,"ffffffff")]
p3.append(use("liste fonctions","liste fonctions",12,(0,0,1280,628),["RangedEnabling/6/%d/%d/%s"%(5+spec.NE,NL,PL)],"Children"))
tab=lambda i,n,c:G.obj(("version",1),("tabName",n),("fnKeyIndex",i),("fnKeySubIndex",0),("componentDefinition",G.component_definition([],c,"ff17181b")),("qlinkBoundsData",[]))
rep=lambda p,l:G.obj(("key","Parameter %d"%p),("value",l))
A=[a for _,a in spec.ACTIONS]
tui=G.obj(("pageData",G.obj(("version",1),("componentDefinitions",G.obj(("version",2),("importFiles",[]),("localComponentDefinitions",[G.obj(("key",k),("value",v)) for k,v in defs]))),
 ("replacementStrings",[rep(0,spec.STATUTS),rep(1,["Off","On"]),rep(2,[b for b,_ in spec.BOUTONS])]+[rep(i,A) for i in (3,4,5,6)]+[rep(i,["Off","On"]) for i in (7,8,9)]+[rep(10,spec.LISTES),rep(11,spec.ONGLETS),rep(12,["Case %d"%(i+1) for i in range(spec.NC)]+["Origine","Rien","-"]),rep(13,[b for b,_ in spec.BOUTONS]+["-"]),rep(14,["1-16","17-32","33-48","49-64"]),rep(16,["Piste %d"%i for i in range(1,spec.NP+1)]),rep(17,["Macro %d"%(i+1) for i in range(spec.NM)])]+[rep(18+e,["Vide"]+A[1:]) for e in range(spec.NE)]+[rep(18+spec.NE,["Off","On"]),rep(PBUS,["Submix %d"%i for i in range(1,9)]+["Return %d"%i for i in range(1,5)]+["Master (1/2)","Out 3/4","Out 5/6"]),rep(PBUS+1,["Français","English"]),rep(ENB,[spec.tr(b,1) for b,_ in spec.BOUTONS])]+[rep(ENG+g,[spec.tr(a,1) for a in A]) for g in range(4)]+[rep(ENE+e,["Empty"]+[spec.tr(a,1) for a in A[1:]]) for e in range(spec.NE)]+[rep(ENP,["Track %d"%i for i in range(1,spec.NP+1)])]),
 ("info",G.obj(("version",1),("type","CompleteDescription"))),("tabs",[tab(0,"MAPPING",p1),tab(1,"MACROS",p3),tab(2,"OPTIONS",p2)]))))
none=G.obj(*[("Q-Link %d"%i,-1) for i in range(1,17)])   # aucun Q-Link : pas de reglage change par accident
q=G.obj(("version",4),("info",G.obj(("version",1),("type","CompleteDescription"))),("Screen Mode Q-Links",G.obj(("version",4),("map",[G.obj(("Tab",t),("SubTab",1),("Bank Direction","Column"),("Q-Links",none)) for t in (1,2,3)]))),("Program Mode Q-Links",none))
open(OUT+"/TUI.json","w",encoding="utf-8",newline="\n").write(G.dump_json(tui)+"\n"); open(OUT+"/Q-Links.json","w",newline="\n").write(G.dump_json(q)+"\n")
