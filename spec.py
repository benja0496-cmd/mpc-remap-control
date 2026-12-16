# Source unique des boutons et des fonctions : produit table.h (C/C++), tables.lua et sert a l'ecran.
import os
BOUTONS=[("Locate",0x46),("Flèche <",0x44),("Flèche >",0x45),("Flèche <<",0x47),("Flèche >>",0x48),
("Arrange",0x70),("Mixer",0x21),("Main",0x34),("Sounds",0x79),("Edit",0x0C),("Sample Edit",0x2B),("Track Mute",0x2C),
("Mutes",0x72),("Q-Link",0x00),("Load",0x29),("Save",0x32),("TC",0x2D),("Tap Tempo",0x35),("Loop On",0x4A),
("Undo",0x43),("Copy",0x7A),("Erase",0x09),("Note Repeat",0x0B),("Full Level",0x27),("16 Level",0x28),
("Pad Bank A",0x23),("Pad Bank B",0x24),("Pad Bank C",0x25),("Pad Bank D",0x26),("Plus +",0x36),("Moins -",0x37),
("Mic On",0x22),("Step Set",0x0A),("Step Prev",0x6D),("Step Next",0x6C),("Rec to Arrange",0x20)]
VUES=["Main Mode","Track Edit","Track Mixer","Pad Mixer","Arrange","Clip Matrix","Clip Editor","Grid View","Step Sequencer",
"List Edit","Q-Link Edit","MIDI Learn","MIDI Control","Browser","Sampler","Sample Edit","Sounds","Looper","Song",
"Next Sequence","Track Mute","Pad Mute","XYFX","Input","Navigate"]
ACTIONS=[(0,"Origine"),(1,"Rien")]
ACTIONS+=[(12,"Mixer"),(35,"Mixer > Volume"),(36,"Mixer > Pan/Volume"),(37,"Mixer > Send"),(38,"Mixer > Effets"),(39,"Mixer > Entrée/Sortie")]
ACTIONS+=[(58,"Master"),(61,"Master > Pan/Volume"),(62,"Master > Effets"),(63,"Return 1 > Pan/Volume"),(64,"Return 1 > Effets")]
ACTIONS+=[(10+i,"Vue "+v) for i,v in enumerate(VUES) if v!="Track Mixer"]
PREC,SUIV,SPREV,SNEXT=[2,8,4,40],[3,9,5,41],[49,45,47,55],[48,44,46,54]   # x1, x4, x8, x16
FOIS=["x1","x4","x8","x16"]
ACTIONS+=[(a,n+("" if f=="x1" else " "+f)) for n,l in (("Piste précédente",PREC),("Piste suivante",SUIV),("Step Prev",SPREV),("Step Next",SNEXT)) for a,f in zip(l,FOIS)]
ACTIONS+=[(6,"Première piste"),(7,"Dernière piste"),
(42,"Preset précédent"),(43,"Preset suivant"),(50,"Undo"),(51,"Redo"),(52,"Métronome"),(53,"Tap Tempo"),(60,"Submix 1 (Mixer)")]
# Deplacement de la case choisie dans la matrice de clips : 900 + 4 x sens + (0 x1, 1 x4, 2 x8)
SENS=["haut","bas","gauche","droite"]
ACTIONS+=[(900+4*d+k,"Matrice "+s+f) for d,s in enumerate(SENS) for k,f in enumerate((""," x4"," x8"))]
NM,NE=8,4   # macros, etapes par macro
ACTIONS+=[(97+i,"Macro %d"%(i+1)) for i in range(NM)]
AFF=["Plugin","Effet 1","Effet 2","Effet 3","Effet 4"]
def aff(n,d): return 64+n if d==0 else 128+(n-1)*8+d       # piste n (1 a 32), affichage d (0 : aucun)
ACTIONS+=[(aff(n,d),"Piste %d"%n+(" > "+AFF[d-1] if d else "")) for n in range(1,33) for d in range(6)]
# Submix 1 a 8, Return 1 a 4, sorties : 384 + 8 x sortie + affichage (0 afficher, 1 pan/volume, 2 a 5 effet 1 a 4)
BUS=["Submix %d"%i for i in range(1,9)]+["Return %d"%i for i in range(1,5)]+["Master 1/2","Out 3/4","Out 5/6"]
ACTIONS+=[(384+8*b+d,n+["","  > Pan/Volume"," > Effet 1"," > Effet 2"," > Effet 3"," > Effet 4"][d].replace("  "," ")) for b,n in enumerate(BUS) for d in range(6)]
# Vues du mixeur : 512 + 8 x (piste 0 a 31, puis sortie 32 a 46) + vue. Pan/Volume d'une sortie garde son ancien numero.
VUE5=["Volume","Pan/Volume","Send","Effets","Entrée/Sortie"]
ACTIONS+=[(512+8*k+v,n+" > "+t) for k,n in enumerate(["Piste %d"%i for i in range(1,33)]+BUS) for v,t in enumerate(VUE5) if k<32 or v!=1]
assert len({i for i,_ in ACTIONS})==len(ACTIONS)
NOM=dict(ACTIONS)
# Questions : titre, reponses (libelle, valeur), question precedente (None : la liste).
# Valeur : action ; 1000+q : question q ; 2000+b : sortie b, puis question AFF_BUS. Pour AFF_PISTE et AFF_BUS, c'est le numero d'affichage.
NQ=15; PAGES=["Volume","Pan / Volume","Send","Effets","Entrée / Sortie"]; Q=lambda n:1000+n
MIXER,PISTE,STEP,P_PREC,P_SUIV,S_PREV,S_NEXT,SUBMIX,RETURN,SORTIE,AFF_PISTE,AFF_BUS,MATRICE,M_HAUT,M_BAS,M_GAUCHE,M_DROITE=range(17)
fois=lambda l:list(zip(FOIS,l))
QUESTIONS=[("Mixer : quelle page veux-tu afficher ?",[("Volume",35),("Pan / Volume",36),("Send",37),("Effets",38),("Entrée / Sortie",39),("La dernière utilisée",12)],None),
("Piste : dans quel sens ?",[("Précédente",Q(P_PREC)),("Suivante",Q(P_SUIV))],None),("Step : dans quel sens ?",[("Step Prev",Q(S_PREV)),("Step Next",Q(S_NEXT))],None),
("Piste précédente : de combien ?",fois(PREC),PISTE),("Piste suivante : de combien ?",fois(SUIV),PISTE),("Step Prev : de combien ?",fois(SPREV),STEP),("Step Next : de combien ?",fois(SNEXT),STEP),
("Quel Submix ?",[("Submix %d"%(i+1),2000+i) for i in range(4)]+[None]+[("Submix %d"%(i+1),2000+i) for i in range(4,8)],None),("Quel Return ?",[("Return %d"%(i+1),2008+i) for i in range(4)],None),
("Quelle sortie ?",[("Master (1/2)",2012),("Out 3/4",2013),("Out 5/6",2014)],None),
("Que veux-tu afficher ?",[("Juste la sélectionner",0),("Son plugin",1),None,None,None]+[(t,10+v) for v,t in enumerate(PAGES)]+[("Effet %d"%i,1+i) for i in range(1,5)],None),
("Que veux-tu afficher ?",[("Juste l'afficher",0),None,None,None,None]+[(t,1 if v==1 else 10+v) for v,t in enumerate(PAGES)]+[("Effet %d"%i,1+i) for i in range(1,5)],None)]
QUESTIONS+=[("Matrice : dans quel sens ?",[(s.capitalize(),Q(M_HAUT+d)) for d,s in enumerate(SENS)],None)]
QUESTIONS+=[("Matrice, %s : de combien de cases ?"%s,[(f,900+4*d+k) for k,f in enumerate(("x1","x4","x8"))],MATRICE) for d,s in enumerate(SENS)]
assert all(len(r)<=NQ for _,r,_ in QUESTIONS)
V=lambda n:10+VUES.index(n)
# reglages de la v2 : appui, double, long, shift
DEF={0x46:(V("Track Edit"),V("MIDI Learn"),V("Q-Link Edit"),V("Clip Editor")),0x44:(2,0,0,0),0x45:(3,0,0,0),0x47:(4,0,0,0),0x48:(5,0,0,0),
0x70:(V("Clip Editor"),V("Clip Matrix"),0,0),0x21:(0,V("Step Sequencer"),0,0),0x6C:(54,0,0,0),0x6D:(55,0,0,0)}
GESTES=["Appui","Double appui","Appui long","Shift + bouton"]
STATUTS=["Module absent","Actif","Script absent","Désactivé"]
LISTES=["Fermée","Boutons"]+GESTES+["Étape %d"%(i+1) for i in range(NE)]
ONGLETS=["Vues","Déplacement","Pistes","Macros"]
def onglet(i): return 3 if 97<=i<128 else 1 if i>=900 else 2 if i>=128 or 65<=i<97 or i in (58,60,61,62,63,64) else 0 if i<2 or 10<=i<40 else 1
# Case k de chaque onglet -> action ou question (1000+q). NC cases au plus, puis Origine, Rien, "aucun".
MENU={Q(MIXER):"Mixer…",Q(PISTE):"Piste…",Q(STEP):"Step…",Q(MATRICE):"Matrice…",Q(SUBMIX):"Submix…",Q(RETURN):"Return…",Q(SORTIE):"Master…"}
nom=lambda a:MENU.get(a) or NOM[a].replace("Vue ","")
CASES=[[(a,nom(a)) for a in [Q(MIXER)]+[10+i for i,v in enumerate(VUES) if v!="Track Mixer"]],
 [(a,nom(a)) for a in (Q(PISTE),Q(STEP),Q(MATRICE),6,7,42,43,50,51,52,53)],[(a,nom(a)) for a in list(range(65,97))+[Q(SUBMIX),Q(RETURN),Q(SORTIE)]],[(97+i,nom(97+i)) for i in range(NM)]]
NC=35; assert max(len(c) for c in CASES)<=NC
assert len({n for _,n in BOUTONS})==len(BOUTONS) and all(i<1000 for i,_ in ACTIONS)
def q(s): return '"'+s+'"'
# Noms courts pour la chaine d'une macro, et leur largeur en pixels (caracteres de 25) : le plugin coupe les lignes.
def court(a):
    t=NOM[a].replace("Vue ","").replace(" (Mixer)","")
    return t
TAILLE=25
def largeurs():
    from PIL import ImageFont
    f=ImageFont.truetype(os.environ["MPC_SDK"]+"/tools/fonts/TitilliumWeb-Regular.ttf",TAILLE)
    return [int(f.getlength(court(a))*1.04+1) for a,_ in ACTIONS]
if __name__=="__main__":
    o=["// Produit par spec.py","#ifndef TABLE_H","#define TABLE_H","enum { NB = %d, NA = %d, NM = %d, NE = %d, NO = %d, NQ = %d, NQU = %d, NBUS = %d, Q_PISTE = %d, Q_BUS = %d, M_ID = 97 };"%(len(BOUTONS),len(ACTIONS),NM,NE,len(ONGLETS),NQ,len(QUESTIONS),len(BUS),AFF_PISTE,AFF_BUS)]
    o.append("static const unsigned char B_NOTE[NB] = {%s};"%", ".join(str(n) for _,n in BOUTONS))
    o.append("static const unsigned char B_DEF[NB][4] = {%s};"%", ".join("{%d,%d,%d,%d}"%DEF.get(n,(0,0,0,0)) for _,n in BOUTONS))
    o.append("enum { NC = %d };"%NC)
    o.append("static const unsigned short CASE[%d][NC] = {%s};"%(len(ONGLETS),", ".join("{"+",".join(str(a) for a,_ in c)+"}" for c in CASES)))
    o.append("static const unsigned char A_ONGLET[NA] = {%s};"%", ".join(str(onglet(i)) for i,_ in ACTIONS))
    o.append("static const unsigned short A_ID[NA] = {%s};"%", ".join(str(i) for i,_ in ACTIONS))
    o.append("static const short QUESTION[%d][NQ] = {%s};"%(len(QUESTIONS),", ".join("{"+",".join(str(r[k][1]) if k<len(r) and r[k] else "-1" for k in range(NQ))+"}" for _,r,_ in QUESTIONS)))
    o.append("static const signed char PARENT[NQU] = {%s};"%", ".join("-1" if p is None else str(p) for _,_,p in QUESTIONS))
    o+=["#ifdef __cplusplus","static const char *const B_NOM[NB] = {%s};"%", ".join(q(b) for b,_ in BOUTONS),
        "static const char *const A_COURT[NA] = {%s};"%", ".join(q(court(a)) for a,_ in ACTIONS),
        "static const short A_LARGE[NA] = {%s};"%", ".join(map(str,largeurs())),
        "static const char *const A_NOM[NA] = {%s};"%", ".join(q(a) for _,a in ACTIONS),"#endif","#endif"]
    open("table.h","w").write("\n".join(o)+"\n")
    open("vues.lua.txt","w").write("\n".join('  [%d] = "%s",'%(10+i,v) for i,v in enumerate(VUES)))
