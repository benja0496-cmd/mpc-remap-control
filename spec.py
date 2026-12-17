import os,re
# Source unique des boutons et des fonctions : produit table.h (C/C++), tables.lua et sert a l'ecran.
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
# Ecran Track Select (pads = pistes), ouvert sur une banque : tenu tant que le bouton est tenu
BANQUES="ABCD"
ACTIONS+=[(920+i,"Track Select "+b) for i,b in enumerate(BANQUES)]
# Mode des 16 boutons Step (Set tenu + bouton 1 a 16) : 929 + numero. Le 15 (Visuals) n'est pas propose : 15 cases par question.
MODES_STEP=["Drum Seq","Note Seq","Step Edit","Note Length","Last Step","Automation","Clip Launch","Row Launch","Track Select","Track Arm","Track Mute","Pad Mute","Next Seq","Q-Link Pad Grid",None,"Edit Actions"]
ACTIONS+=[(930+i,"Boutons Step > "+m) for i,m in enumerate(MODES_STEP) if m]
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
MIXER,PISTE,STEP,P_PREC,P_SUIV,S_PREV,S_NEXT,SUBMIX,RETURN,SORTIE,AFF_PISTE,AFF_BUS,MATRICE,M_HAUT,M_BAS,M_GAUCHE,M_DROITE,TSEL,MSTEP=range(19)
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
QUESTIONS+=[("Track Select : quelle banque ?",[("%s (%d-%d)"%(b,16*i+1,16*i+16),920+i) for i,b in enumerate(BANQUES)],None)]
QUESTIONS+=[("Boutons Step : quel mode ?",[(m,930+i) for i,m in enumerate(MODES_STEP) if m],None)]
assert all(len(r)<=NQ for _,r,_ in QUESTIONS)
V=lambda n:10+VUES.index(n)
# MACHINE=force : boutons de l'Akai Force (mpc-sdk, controller-mode-midi, force.md), au depart tous d'origine.
# Jamais remappes : Menu, Shift, Rec, Stop, Play, les boutons Track Select et Track Assign, les Q-Link.
MACHINE=os.environ.get("MACHINE","live3"); FORCE=MACHINE=="force"; GEN1=MACHINE=="gen1"; XL=MACHINE=="xl"
if FORCE:
    BOUTONS=[("Navigate",0x00),("Knobs",0x01),("Matrix",0x03),("Note",0x04),("Master",0x05),("Clip",0x09),("Mixer",0x0B),("Step Seq",0x75),("Arp",0x76),("Launch",0x74),
     ("Load",0x23),("Save",0x24),("Edit",0x25),("Copy",0x7A),("Delete",0x26),("Undo",0x43),("Tap Tempo",0x35),("Plus +",0x36),("Moins -",0x37),
     ("Flèche haut",0x70),("Flèche bas",0x71),("Flèche gauche",0x72),("Flèche droite",0x73),
     ("Select",0x34),("Mute",0x5B),("Solo",0x5C),("Rec Arm",0x5D),("Clip Stop",0x5E),("Stop All Clips",0x5F),("Crossfader A",0x7B),("Crossfader B",0x7C)]
    BOUTONS+=[("Scène %d"%(i+1),0x38+i) for i in range(8)]
# MACHINE=gen1 : MPC Live, Live II, One, One+, X, X SE (data/mpc-live.json, mpc-live-ii, mpc-one, mpc-x). Meme table pour toutes ; un
# bouton que la machine n'a pas n'envoie jamais son numero. Les MPC Key et les Gen2 ont d'autres numeros : ne pas les ajouter ici.
# Jamais remappes : Menu, Shift, Play, Play Start, Stop, Rec, Overdub, les touches F, le pave numerique.
if GEN1:
    BOUTONS=[("Main",0x34),("Track Edit",0x02),("Mixer",0x74),("Program Mix",0x03),("Pad Mixer",0x73),("Step Seq",0x29),("Track Mute",0x2B),("Next Seq",0x2A),("Seq Edit",0x05),
     ("Sample Edit",0x06),("Sampler / TC",0x7D),("TC / F1",0x0C),("Song",0x08),("XYFX",0x7E),("Notes",0x7F),("Browse",0x32),("Window",0x33),("Q-Link",0x00),
     ("Undo",0x43),("Copy",0x7A),("Delete",0x7C),("Erase",0x09),("Note Repeat",0x0B),("Full Level",0x27),("16 Level",0x28),("Tap Tempo",0x35),
     ("Pad Bank A",0x23),("Pad Bank B",0x24),("Pad Bank C",0x25),("Pad Bank D",0x26),("Plus +",0x36),("Moins -",0x37),("Locate",0x46),
     ("Step <",0x44),("Step >",0x45),("Bar <<",0x47),("Bar >>",0x48),("Flèche haut",0x38),("Flèche bas",0x39),("Flèche gauche",0x41),("Flèche droite",0x42),("Mute",0x4C)]
# MACHINE=xl : MPC XL (data/mpc-xl.json), 64 bits. Elle a les 16 boutons Step comme la Live III, mais d'autres numeros et pas de touches F.
# Jamais remappes : Menu, Shift, transport, pave numerique, boutons Step 1 a 16, Q-Link touches, Touch Strip, Pad Bank.
if XL:
    BOUTONS=[("Main",0x34),("Track Edit",0x0C),("Matrix",0x70),("Arrange",0x20),("Mixer",0x21),("Mix Tracks",0x01),("Mix Outputs",0x02),("Mix Returns",0x03),("Mix Submixes",0x05),
     ("Track FX",0x39),("Sounds",0x0D),("Browse",0x29),("Save",0x32),("Sampler",0x7D),("Sample Edit",0x2B),("XYFX",0x7E),("Grid",0x33),("Next Seq",0x1F),("Track Mute",0x3A),("Pad Mute",0x3C),
     ("TC",0x2D),("Tap Tempo",0x35),("Metronome",0x3D),("Locate",0x46),("Step <",0x44),("Step >",0x45),("Bar <<",0x47),("Bar >>",0x48),("Undo",0x43),("Copy",0x7A),("Delete",0x7C),
     ("Erase",0x09),("Note Repeat",0x0B),("Full Level",0x27),("16 Level",0x28),("Rec to Arrange",0x2F),("Favourites",0x08),("Loop On",0x4A),("Step Set",0x0A),("Step Prev",0x6D),("Step Next",0x6C),("Q-Link",0x00)]
# reglages de la v2 : appui, double, long, shift
DEF={0x46:(V("Track Edit"),V("MIDI Learn"),V("Q-Link Edit"),V("Clip Editor")),0x44:(2,0,0,0),0x45:(3,0,0,0),0x47:(4,0,0,0),0x48:(5,0,0,0),
0x70:(V("Clip Editor"),V("Clip Matrix"),0,0),0x21:(0,V("Step Sequencer"),0,0),0x6C:(54,0,0,0),0x6D:(55,0,0,0)}
GESTES=["Appui","Double appui","Appui long","Shift + bouton"]
STATUTS=["Module absent","Actif","Script absent","Désactivé","Redémarre la MPC","Addin Restore","Autre machine"]   # les 3 derniers : version a copier
LISTES=["Fermée","Boutons"]+GESTES+["Étape %d"%(i+1) for i in range(NE)]
SANS_STEP=FORCE or GEN1          # pas de rangee de 16 boutons Step, ni Set, Step Prev, Step Next
LIVE3=MACHINE=="live3"
if not LIVE3: DEF={}; STATUTS=STATUTS+["Dossier absent"]
ONGLETS=["Vues","Déplacement","Pistes","Macros"]
def onglet(i): return 3 if 97<=i<128 else 1 if i>=900 else 2 if i>=128 or 65<=i<97 or i in (58,60,61,62,63,64) else 0 if i<2 or 10<=i<40 else 1
# Case k de chaque onglet -> action ou question (1000+q). NC cases au plus, puis Origine, Rien, "aucun".
MENU={Q(MIXER):"Mixer…",Q(PISTE):"Piste…",Q(STEP):"Step…",Q(MATRICE):"Matrice…",Q(TSEL):"Track Select…",Q(MSTEP):"Boutons Step…",Q(SUBMIX):"Submix…",Q(RETURN):"Return…",Q(SORTIE):"Master…"}
nom=lambda a:MENU.get(a) or NOM[a].replace("Vue ","")
CASES=[[(a,nom(a)) for a in [Q(MIXER)]+[10+i for i,v in enumerate(VUES) if v!="Track Mixer"]],
 [(a,nom(a)) for a in (Q(PISTE),*(() if SANS_STEP else (Q(STEP),)),Q(MATRICE),*(() if SANS_STEP else (Q(TSEL),Q(MSTEP))),6,7,42,43,50,51,52,53)],[(a,nom(a)) for a in list(range(65,97))+[Q(SUBMIX),Q(RETURN),Q(SORTIE)]],[(97+i,nom(97+i)) for i in range(NM)]]
NC=35; assert max(len(c) for c in CASES)<=NC
assert len({n for _,n in BOUTONS})==len(BOUTONS) and all(i<1000 for i,_ in ACTIONS)
# ---- anglais : phrases entieres, puis morceaux. Tout texte francais oublie arrete la fabrication.
EN={"Origine":"Original","Rien":"Nothing","Vide":"Empty","Fermer":"Close","Retour":"Back","APPRENDRE":"LEARN","puis appuie sur un vrai bouton":"then press a real button",
"J'ÉCOUTE…":"LISTENING…","appuie sur le bouton à régler":"press the button to set up","Module absent":"Module missing","à réinstaller":"reinstall it","Actif":"Active","les réglages s'appliquent":"settings are applied",
"Redémarre la MPC":"Restart the MPC","éteins puis rallume":"power it off, then on","Dossier absent":"Folder missing","%s introuvable"%("Force Documents" if FORCE else "MPC Documents"):"%s not found"%("Force Documents" if FORCE else "MPC Documents"),"à retirer d'abord":"remove it first","voir GitHub":"see GitHub","manque : voir GitHub":"missing: see GitHub","Autre machine":"Wrong device","MPC Live III seulement":"MPC Live III only",
"Script absent":"Script missing","voir Enhancements":"see Enhancements","Désactivé":"Disabled","fonctions d'origine":"original functions","Bouton à régler":"Button to set up",
"Appui":"Press","Double appui":"Double press","Appui long":"Long press","Shift + bouton":"Shift + button","un appui normal":"a normal press","deux appuis rapides":"two quick presses",
"bouton maintenu une demi-seconde":"button held for half a second","Shift tenu, puis le bouton":"hold Shift, then the button","Language / Langue":"Language / Langue","La langue de cet écran.":"The language of this screen.",
"Remappage":"Remapping","Coupe tous les réglages d'un coup. Les boutons retrouvent leur fonction d'origine.":"Turns every setting off at once. The buttons get their original function back.",
"Remettre ce bouton":"Reset this button","Le bouton choisi sur la page MAPPING reprend le réglage de départ.":"The button chosen on the MAPPING page goes back to its default.",
"Tout remettre":"Reset all","Tous les boutons reprennent leur réglage de départ.":"Every button goes back to its default.",
"« Origine » garde la fonction de la MPC. « Rien » rend le geste muet.":"\"Original\" keeps the MPC's function. \"Nothing\" makes the gesture do nothing.",
"Play, Play Start, Stop, Rec, Overdub, Menu et Shift ne sont jamais remappés.":"Play, Play Start, Stop, Rec, Overdub, Menu and Shift are never remapped.",
"Play, Stop, Rec, Menu, Shift et les boutons de pistes ne sont jamais remappés.":"Play, Stop, Rec, Menu, Shift and the track buttons are never remapped.",
"Les réglages restent actifs dans tous les projets, même sans ce plugin.":"Settings stay active in every project, even without this plugin.",
"Activé":"On","Coupé":"Off","Remettre":"Reset","Fait":"Done","Vues":"Views","Déplacement":"Navigation","Pistes":"Tracks","Laisser cette étape vide":"Leave this step empty",
"Quel bouton veux-tu régler ?":"Which button do you want to set up?","Actuel :":"Now:","Vider la macro":"Clear macro","Vidée":"Cleared",
"Pour lancer la macro : page MAPPING, choisis un geste, puis l'onglet Macros.":"To run the macro: MAPPING page, pick a gesture, then the Macros tab.",
"Mixer : quelle page veux-tu afficher ?":"Mixer: which page do you want to show?","Que veux-tu afficher ?":"What do you want to show?","Entrée / Sortie":"I/O","La dernière utilisée":"Last one used",
"Juste la sélectionner":"Just select it","Juste l'afficher":"Just show it","Son plugin":"Its plugin","Effets":"Effects","Send":"Sends","Précédente":"Previous","Suivante":"Next",
"Haut":"Up","Bas":"Down","Gauche":"Left","Droite":"Right","Piste…":"Track…","Matrice…":"Matrix…","Quel Submix ?":"Which submix?","Quel Return ?":"Which return?","Quelle sortie ?":"Which output?",
"Piste : dans quel sens ?":"Track: which way?","Step : dans quel sens ?":"Step: which way?","Matrice : dans quel sens ?":"Matrix: which way?",
"Une vue du mixeur :":"A mixer page:","Ouvrir un effet :":"Open an effect:",
"Effet : la MPC ouvre le mixeur, vue Effets, puis l'emplacement choisi. S'il est vide, elle propose d'en charger un.":"Effect: the MPC opens the mixer's Effects page, then the chosen slot. If it is empty, it offers to load one.",
"Pour toujours retomber au même endroit":"To always land in the same place",
"Quand les 16 boutons du haut montrent tes pistes, leur nombre doit être un multiple du saut.":"When the 16 top buttons show your tracks, their number must be a multiple of the jump.",
"Exemple pour x16 : 16, 32 ou 48 pistes. S'il en manque, ajoute des pistes vides à la fin du projet.":"For x16: 16, 32 or 48 tracks. If some are missing, add empty tracks at the end of the project.",
"Boutons Step : quel mode ?":"Step buttons: which mode?","Boutons Step…":"Step buttons…","Track Select : quelle banque ?":"Track Select: which bank?","Deux façons de l'utiliser":"Two ways to use it",
"Bouton maintenu : l'écran reste ouvert tant que tu tiens le bouton.":"Hold the button: the screen stays open for as long as you hold it.",
"Appui court : il reste ouvert jusqu'au choix d'une piste, ou 4 secondes.":"Short press: it stays open until you pick a track, or for 4 seconds.",
"Au bout du projet":"At the end of the project","Le saut s'arrête sur la première ou la dernière piste. Le retour peut alors tomber ailleurs.":"The jump stops on the first or last track. Coming back can then land elsewhere.",
"Exemple avec 27 pistes, en x16 : piste 1, 17, 27, puis retour sur 11.":"Example with 27 tracks, x16: track 1, 17, 27, then back to 11."}
MOTS=[("Boutons Step >","Step buttons >"),("Matrice, haut : de combien de cases ?","Matrix, up: how many cells?"),("Matrice, bas : de combien de cases ?","Matrix, down: how many cells?"),("Matrice, gauche : de combien de cases ?","Matrix, left: how many cells?"),("Matrice, droite : de combien de cases ?","Matrix, right: how many cells?"),
("Matrice haut","Matrix up"),("Matrice bas","Matrix down"),("Matrice gauche","Matrix left"),("Matrice droite","Matrix right"),
("Piste précédente","Previous track"),("Piste suivante","Next track"),("Première piste","First track"),("Dernière piste","Last track"),("Preset précédent","Previous preset"),("Preset suivant","Next preset"),
("Métronome","Metronome"),("Entrée/Sortie","I/O"),("Effets","Effects"),("> Send","> Sends"),("Effet ","Effect "),("Piste ","Track "),("Vue ",""),("Flèche haut","Arrow up"),("Flèche bas","Arrow down"),("Flèche gauche","Arrow left"),("Flèche droite","Arrow right"),("Scène ","Scene "),("Flèche ","Arrow "),("Moins -","Minus -"),
(" : que doit faire le bouton ?",": what should the button do?"),(" : de combien ?",": how many?"),(" de la macro : que faut-il faire ?"," of the macro: what should it do?"),("Étape ","Step ")]
def tr(t,l):
    if not l: return t
    if t in EN: return EN[t]
    m=re.match(r"(Appui long|Double appui|Appui|Shift \+ bouton)( : que.*)",t)
    if m: return EN[m[1]]+dict(MOTS)[m[2]]
    for a,b in MOTS: t=t.replace(a,b)
    assert not re.search(r"[éèêàçùÉ]|Piste|Vue|Effet\b|bouton\b|Matrice|quel|combien",t),"non traduit : "+t
    return t
def q(s): return '"'+s+'"'
# Noms courts pour la chaine d'une macro, et leur largeur en pixels (caracteres de 25) : le plugin coupe les lignes.
def court(a,l=0):
    t=tr(NOM[a],l).replace("Vue ","").replace(" (Mixer)","")
    return t
TAILLE=25
def largeurs(l=0):
    from PIL import ImageFont
    f=ImageFont.truetype(os.environ["MPC_SDK"]+"/tools/fonts/TitilliumWeb-Regular.ttf",TAILLE)
    return [int(f.getlength(court(a,l))*1.04+1) for a,_ in ACTIONS]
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
    o+=["#ifdef __cplusplus"]
    for nom,n,f in (("char *const B_NOM","NB",lambda l:[q(tr(b,l)) for b,_ in BOUTONS]),("char *const A_COURT","NA",lambda l:[q(court(a,l)) for a,_ in ACTIONS]),
                    ("short A_LARGE","NA",lambda l:map(str,largeurs(l))),("char *const A_NOM","NA",lambda l:[q(tr(t,l)) for _,t in ACTIONS])):
        o.append("static const %s[2][%s] = {%s};"%(nom,n,", ".join("{"+", ".join(f(l))+"}" for l in (0,1))))
    o+=["#endif","#endif"]
    if FORCE: o+=['#define POSER_DOCUMENTS "Force Documents"','#define POSER_CODES " ADA2 "','#define POSER_CARTE "Force"']
    if GEN1: o+=['#define POSER_DOCUMENTS "MPC Documents"','#define POSER_CODES " ACV8 ACVB ACVA ACVA2 ACV5 ACV5S "']
    if XL: o+=['#define POSER_DOCUMENTS "MPC Documents"','#define POSER_CODES " ACVC "']
    open("table.h","w").write("\n".join(o)+"\n")
    open("vues.lua.txt","w").write("\n".join('  [%d] = "%s",'%(10+i,v) for i,v in enumerate(VUES)))
