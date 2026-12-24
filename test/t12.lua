local bad=0
-- Faux ecran de mixeur : defilement en pixels, fenetres, pistes. o : options de panne.
local function mpcSim(o)
  local W={i=o.start or 0,mode=o.mode or "Main Mode",pop=o.pop or "No Popup",off=o.off or 0,tab=1,log={},pend={},now=0,msg="",preset=0}
  local n=o.n or 20; local base=o.base or 0
  local function dans(t,f) W.pend[#W.pend+1]={W.now+t,f} end
  local function L(s) W.log[#W.log+1]=s end
  local D
  local noms,types={},{}; for k=1,n do noms[k]="P"..(k-1); types[k]="Drum" end; local nn=n; local mt={}
  for _,s in ipairs(o.sorties or {}) do noms[#noms+1]=s[1]; types[#types+1]=s[2]; mt[#mt+1]=s end; n=#noms; W.noms=noms
  local vue={}; for k=1,nn do vue[k]=k-1 end; for _,ty in ipairs{"Submix","Send","Output"} do for k=nn+1,n do if types[k]==ty then vue[#vue+1]=k-1 end end end; W.vue=vue
  local mtt=setmetatable({},{__index=function(_,k) local s=mt[k+1]; return {Name={value=s and s[1] or ""},Type=(not o.sanstype) and {value=s and s[2] or "Drum"} or nil} end})
  local cur=setmetatable({Next=function() dans(2,function() W.i=math.min(W.i+1,n-1) end) end,Previous=function() dans(2,function() W.i=math.max(W.i-1,0) end) end,
    NextPluginPreset=function() L("preset+") end,PrevPluginPreset=function() L("preset-") end},{__index=function(_,k) if k=="Index" then return {value=W.i+base} elseif k=="Name" then return {value=noms[W.i+1]} elseif k=="Type" then return {value=types[W.i+1]} end end})
  local cs=setmetatable({},{__index=function(_,k) return {Press=function() if k:find("fKey") then if W.mode=="Track Mixer" and W.pop=="No Popup" and not o.fkeyKO then W.tab=tonumber(k:sub(5)) end else L(k) end end,Release=function()end} end})
  local function tap(x,y)
    if o.ecranKO then return end
    if W.pop~="No Popup" then L("TAP SUR FENETRE"); return end
    if W.mode~="Track Mixer" then L("TAP HORS MIXEUR"); return end
    if y>740 then W.tab=math.floor(x/(1280/6))+1; return end
    local p=vue[math.floor((x+W.off)/160)+1] or -1
    if p<0 or p>=n then return end
    if y<104 then dans(2,function() W.i=p; W.voir() end)
    elseif W.tab~=4 then L("TAP MAUVAIS ONGLET "..y)
    else local s=math.floor((y-(368-43))/86.5)+1; if s>=1 and s<=4 then
       if o.vide then dans(4,function() W.pop="New Plugin" end) else dans(4,function() W.pop="Insert Effect Parameter Edit" end) end
       L("effet"..s.."@"..noms[p+1]) else L("TAP VIDE") end end
  end
  mpc={tracks={currentTrack=cur,GetCount=function() return n end,SizeNormalTracks=function() return nn end,SizeMasterTracks=function() return #mt end,masterTracks=mtt,SetCurrentTrack=function(v) if o.sct then dans(3,function() W.i=v; W.voir() end) else error("refus") end end},masterClipMatrix={SelectTrack=function(v) if not o.mcmKO then dans(3,function() W.i=nn+v; W.voir() end) end end},clipMatrix={SelectTrack=function(v) dans(3,function() W.i=v; W.voir() end) end},
    ui={ShowTUIFeedback=function(s) W.msg=s end,popups={CloseCurrentPopup=function() if not o.popKO then dans(2,function() W.pop="No Popup" end) end end}},commandManager={Undo=function() L("undo") end},controlSurface=cs,
    tui={MouseDown=function(x,y) assert(not D,"doigt deja pose"); D={x,y,x} end,MouseDrag=function(x,y) W.off=math.max(0,math.min((n+6)*160-1280,W.off-(x-D[3]))); D[3]=x; D.g=true end,MouseUp=function(x,y) assert(D,"rien a lever"); if not D.g then tap(x,y) end D=nil end},
    engineMode=setmetatable({RequestModeChange=function(m) L("vue "..m); if not (o.refus and m=="Track Mixer") then dans(1,function() W.mode=m end) end end},{__index=function(_,k) if k=="CurrentMode" then return {value=W.mode} elseif k=="CurrentPopup" and not o.popnil then return {value=W.pop} end end})}
  boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
  W.voir=function() if not o.suit then return end; for k,v in ipairs(vue) do if v==W.i then local x=(k-1)*160; if x<W.off then W.off=x elseif x+160>W.off+1280 then W.off=x-1120 end end end end
  local pr=print; print=function() end; dofile("pkg/mpc_remap_control_v2.0/boutonsPistes.lua"); boutonsPistes.OnLoad(); print=pr
  W.tick=function(k) print=function(...) if o.v then pr(...) end end; for _=1,k do W.now=W.now+1; local r={}; for _,e in ipairs(W.pend) do if e[1]<=W.now then e[2]() else r[#r+1]=e end end; W.pend=r; boutonsPistes.HandleTimer() end print=pr end
  W.act=function(a) print=function()end; if a>=128 then boutonsPistes.HandleMIDICC(15,111,a//128) end boutonsPistes.HandleMIDICC(15,110,a%128); print=pr end
  W.macro=function(t) boutonsPistes.HandleMIDICC(15,112,#t); for _,a in ipairs(t) do W.act(a) end end
  W.fini=function() return not D end
  return W
end
local function aff(p,d) return 128+(p-1)*8+d end
local function ck(nom,W,want) local r=table.concat(W.log,"+").."|"..W.noms[W.i+1].."|"..W.mode.."|"..W.pop; local ok=r==want and W.fini(); if not ok then bad=bad+1 end; print((ok and "ok    " or "ECHEC ")..nom.." = "..r..(ok and "" or "  ATTENDU "..want).."  "..W.msg) end
local F="Insert Effect Parameter Edit"
local function un(nom,o,a,want,t) local W=mpcSim(o); W.act(a); W.tick(t or 500); ck(nom,W,want); return W end
un("plugin",{},aff(5,1),"vue Track Edit|P4|Track Edit|No Popup")
for s=1,4 do un("piste 3 effet "..s,{start=9},aff(3,s+1),"vue Track Mixer+effet"..s.."@P2|P2|Track Mixer|"..F) end
un("piste 1",{start=0},aff(1,2),"vue Track Mixer+effet1@P0|P0|Track Mixer|"..F)
un("piste 8",{},aff(8,3),"vue Track Mixer+effet2@P7|P7|Track Mixer|"..F)
un("piste 15, le mixeur suit",{suit=true},aff(15,4),"vue Track Mixer+effet3@P14|P14|Track Mixer|"..F)
un("piste 15, sans suivi",{},aff(15,4),"vue Track Mixer+effet3@P14|P14|Track Mixer|"..F,900)
un("piste 32, sans suivi",{n=32},aff(32,5),"vue Track Mixer+effet4@P31|P31|Track Mixer|"..F,1500)
un("piste 2, ecran loin a droite",{n=32,off=160*20},aff(2,2),"vue Track Mixer+effet1@P1|P1|Track Mixer|"..F,1500)
un("defilement decale",{off=160*3+40},aff(6,2),"vue Track Mixer+effet1@P5|P5|Track Mixer|"..F)
un("index base 1",{base=1},aff(6,2),"vue Track Mixer+effet1@P5|P5|Track Mixer|"..F)
un("une seule piste",{n=1},aff(1,2),"vue Track Mixer+effet1@P0|P0|Track Mixer|"..F)
un("touche F en panne",{fkeyKO=true},aff(4,2),"vue Track Mixer+effet1@P3|P3|Track Mixer|"..F)
un("emplacement vide",{vide=true},aff(4,2),"vue Track Mixer+effet1@P3|P3|Track Mixer|New Plugin")
un("ecran sourd",{ecranKO=true},aff(4,2),"vue Track Mixer|P3|Track Mixer|No Popup")
un("mixeur refuse",{refus=true},aff(4,2),"vue Track Mixer+mix|P3|Main Mode|No Popup")
un("autre fenetre ouverte",{pop="New Project"},aff(4,2),"|P3|Main Mode|New Project")
un("fenetre d'effet qui reste",{pop=F,popKO=true},aff(4,2),"|P3|Main Mode|"..F)
un("piste absente",{n=4,start=1},aff(9,2),"|P1|Main Mode|No Popup")
un("fenetres illisibles",{popnil=true},aff(4,2),"vue Track Mixer+effet1@P3|P3|Track Mixer|"..F)
local W=un("effet 1 puis effet 2",{},aff(4,2),"vue Track Mixer+effet1@P3|P3|Track Mixer|"..F); W.act(aff(4,3)); W.tick(400); ck("  ... effet 2",W,"vue Track Mixer+effet1@P3+effet2@P3|P3|Track Mixer|"..F)
W.act(11); W.tick(60); ck("  ... puis Track Edit",W,"vue Track Mixer+effet1@P3+effet2@P3+vue Track Edit|P3|Track Edit|No Popup")
W=un("vide puis autre piste",{vide=true},aff(4,2),"vue Track Mixer+effet1@P3|P3|Track Mixer|New Plugin"); W.act(aff(6,3)); W.tick(400); ck("  ... autre",W,"vue Track Mixer+effet1@P3+effet2@P5|P5|Track Mixer|New Plugin")
for k=1,60 do W=mpcSim{start=2}; W.act(aff(6,2)); W.tick(k); W.act(14); W.tick(200); if W.mode~="Arrange" or table.concat(W.log):find("TAP") or not W.fini() then bad=bad+1; print("ECHEC interrompu a",k,table.concat(W.log,"+")) end end print("ok    interrompu a tout moment")
un("preset +",{},43,"preset+|P0|Main Mode|No Popup") un("preset -",{},42,"preset-|P0|Main Mode|No Popup")
W=mpcSim{}; W.macro{69,43,3,46,11}; W.tick(300); local s=0; for _,x in ipairs(W.log) do if x=="stepSeqNext" then s=s+1 end end; W.log={W.log[1],s.." steps",W.log[#W.log]}; ck("macro piste 5, preset, suivante, step x8, track edit",W,"preset++8 steps+vue Track Edit|P5|Track Edit|No Popup")
W=mpcSim{start=1}; W.macro{aff(4,2)}; W.tick(400); ck("macro effet",W,"vue Track Mixer+effet1@P3|P3|Track Mixer|"..F)
W=mpcSim{}; W.macro{14,50,38}; W.tick(300); ck("macro vues",W,"vue Arrange+undo+vue Track Mixer|P0|Track Mixer|No Popup"); if W.tab~=4 then bad=bad+1 print("ECHEC onglet") end
W=mpcSim{}; W.macro{69,14,50}; W.tick(3); boutonsPistes.HandleMIDICC(15,112,0); W.act(67); W.tick(200); ck("macro interrompue",W,"|P2|Main Mode|No Popup")
W=mpcSim{}; boutonsPistes.HandleMIDICC(15,112,5); W.tick(60); W.act(67); W.tick(60); ck("macro incomplete, bouton suivant ok",W,"|P2|Main Mode|No Popup")
local S={}; for k=1,8 do S[#S+1]={"Submix "..k,"Submix"} end; for k=1,4 do S[#S+1]={"Return "..k,"Send"} end; for _,x in ipairs{"1/2","3/4","5/6"} do S[#S+1]={"Outputs "..x,"Output"} end
local S2={}; for k=13,15 do S2[#S2+1]=S[k] end; for k=9,12 do S2[#S2+1]=S[k] end; for k=1,8 do S2[#S2+1]=S[k] end   -- MPC les range dans un autre ordre que l'ecran
local titres={}; for k=1,15 do titres[k]=S[k][1] end
for nom,o in pairs{["ecran qui suit"]={suit=true},["autre ordre"]={suit=true,s=S2},["sans type"]={suit=true,sanstype=true},["sans suivi"]={},["deja sur les sorties"]={off=160*27},["SetCurrentTrack seul"]={suit=true,mcmKO=true,sct=true}} do
  local ko=0
  for b=0,14 do for s=1,4 do local W=mpcSim{n=20,start=3,sorties=o.s or S,suit=o.suit,sanstype=o.sanstype,off=o.off,mcmKO=o.mcmKO,sct=o.sct}; W.act(384+8*b+s+1); W.tick(1500)
    local r=table.concat(W.log,"+").."|"..W.noms[W.i+1].."|"..W.pop; local w="vue Track Mixer+effet"..s.."@"..titres[b+1].."|"..titres[b+1].."|"..F; if r~=w or not W.fini() then ko=ko+1; if ko<3 then print("ECHEC",nom,r,"ATTENDU",w,W.msg) end end end end
  bad=bad+ko; print((ko==0 and "ok    " or "ECHEC ").."effets des 15 sorties, "..nom) end
W=mpcSim{n=20,sorties=S}; W.act(384+8*12); W.tick(200); ck("Master : afficher",W,"vue Track Mixer|Outputs 1/2|Track Mixer|No Popup")
W=mpcSim{n=20,sorties=S}; W.act(384+8*9+1); W.tick(200); ck("Return 2 pan/volume",W,"vue Track Mixer|Return 2|Track Mixer|No Popup"); if W.tab~=2 then bad=bad+1 print("ECHEC onglet",W.tab) end
W=mpcSim{n=20,sorties=S,suit=true}; W.act(384+8*8+2); W.tick(400); W.act(384+8*12+3); W.tick(500); ck("Return 1 effet 1, puis Master effet 2",W,"vue Track Mixer+effet1@Return 1+effet2@Outputs 1/2|Outputs 1/2|Track Mixer|"..F); W.act(aff(2,2)); W.tick(900); ck("  ... puis piste 2 effet 1",W,"vue Track Mixer+effet1@Return 1+effet2@Outputs 1/2+effet1@P1|P1|Track Mixer|"..F)
W=mpcSim{n=20,sorties={S[1],S[13]},start=2}; W.act(384+8*14+2); W.tick(2500); ck("sortie absente",W,"|P2|Main Mode|No Popup")
for k=1,80 do W=mpcSim{n=20,sorties=S,suit=true}; W.act(384+8*12+2); W.tick(k); W.act(14); W.tick(200); if W.mode~="Arrange" or table.concat(W.log):find("TAP") or not W.fini() then bad=bad+1; print("ECHEC interrompu",k,table.concat(W.log,"+")) end end print("ok    sortie interrompue a tout moment")
W=mpcSim{n=20,sorties=S,suit=true}; W.macro{384+8*12+2}; W.tick(500); ck("macro : Master effet 1",W,"vue Track Mixer+effet1@Outputs 1/2|Outputs 1/2|Track Mixer|"..F)
do local ko=0
  for k=0,46 do for v=0,4 do local W=mpcSim{n=32,start=3,sorties=S,suit=true}; W.act(512+8*k+v); W.tick(200); local w=k<32 and "P"..k or titres[k-31]; if table.concat(W.log,"+")~="vue Track Mixer" or W.noms[W.i+1]~=w or W.tab~=v+1 then ko=ko+1; if ko<4 then print("ECHEC vue",k,v,W.noms[W.i+1],W.tab,table.concat(W.log,"+")) end end end end
  bad=bad+ko; print((ko==0 and "ok    " or "ECHEC ").."5 vues des 47 pistes et sorties") end
W=mpcSim{n=20,sorties=S,suit=true}; W.act(384+8*12+2); W.tick(400); W.act(512+8*32); W.tick(300); ck("Master effet 1 ouvert, puis Submix 1 volume",W,"vue Track Mixer+effet1@Outputs 1/2|Submix 1|Track Mixer|No Popup"); if W.tab~=1 then bad=bad+1 print("ECHEC onglet",W.tab) end
W=mpcSim{n=20,sorties=S,suit=true}; W.macro{512+8*4+2,512+8*44+4}; W.tick(500); ck("macro : piste 5 send, puis master I/O",W,"vue Track Mixer|Outputs 1/2|Track Mixer|No Popup"); if W.tab~=5 then bad=bad+1 print("ECHEC onglet",W.tab) end
do local function mat(o) local W=mpcSim{n=32}; local M={c=o.c or 0,l=o.l or 0,x=o.x or 0,y=o.y or 0,n=0}; local pend
   mpc.clipMatrix.GetSelectedClipColumn=function() return M.c end; mpc.clipMatrix.GetSelectedClipRow=function() return M.l end; mpc.clipMatrix.GetColumns=function() return 27 end; mpc.clipMatrix.GetRows=function() return o.ligs or 40 end
   mpc.clipMatrix.SelectClip=function(c,l) M.n=M.n+1; if o.lent then M.att={c,l} else M.c,M.l=c,l end end
   mpc.clipMatrixAperture=setmetatable({GetColumns=function() return 8 end,GetRows=function() return 5 end,MoveToColumn=function(c) M.x=c end,MoveToRow=function(l) M.y=l end},{__index=function(_,k) if k=="OriginX" then return {value=M.x} elseif k=="OriginY" then return {value=M.y} end end})
   for _,a in ipairs(o.seq) do if a<0 then W.tick(-a) else W.act(a) end end; if M.att then M.c,M.l=M.att[1],M.att[2] end; return M end
  local function v(nom,o,c,l,x,y) local M=mat(o); local ok=M.c==c and M.l==l and M.x==x and M.y==y; if not ok then bad=bad+1 end; print((ok and "ok    " or "ECHEC ").."matrice "..nom.." : "..M.c..","..M.l.." vue "..M.x..","..M.y) end
  v("bas",{seq={904}},0,1,0,0) v("bas x4",{seq={905}},0,4,0,0) v("bas x8, la vue suit",{seq={906}},0,8,0,4) v("haut au bord",{l=2,seq={902}},0,0,0,0) v("haut, la vue remonte",{l=10,y=10,seq={901}},0,6,0,6)
  v("droite x4",{seq={913}},4,0,0,0) v("droite x8",{seq={914}},8,0,1,0) v("gauche",{c=5,seq={908}},4,0,0,0) v("droite au bord",{c=24,x=19,seq={914}},26,0,19,0) v("gauche x8 bord",{c=3,seq={910}},0,0,0,0)
  v("appuis rapides, MPC lente",{lent=true,seq={904,904,912}},1,2,0,0) v("rien de choisi",{c=-1,l=-1,seq={904}},0,1,0,0) end
do local ko=0   -- pistes 33 a 64 : les 11 choix, mixeur qui suit ou non
  local function id(p,k) return 4096+16*(p-33)+k end
  for p=33,64 do for _,k in ipairs{0,1,2,3,4,5,8,9,10,11,12} do for _,suit in ipairs{true,false} do
    local W=mpcSim{n=64,suit=suit,start=(p*7)%64}; W.act(id(p,k)); W.tick(3000)
    local l=table.concat(W.log,"+"); local v=k==0 and "" or k==1 and "vue Track Edit" or k<=5 and "vue Track Mixer+effet"..(k-1).."@P"..(p-1) or "vue Track Mixer"
    if l~=v or W.i~=p-1 or (k>=8 and W.tab~=k-7) or not W.fini() then ko=ko+1; if ko<6 then print("ECHEC piste",p,k,suit,l,W.i,W.tab,W.msg) end end end end end
  local W=mpcSim{n=30}; W.act(id(50,1)); W.tick(50); if not W.msg:find("50") or W.i~=0 then ko=ko+1 print("ECHEC absente",W.msg) end
  bad=bad+ko; print(ko==0 and "ok    pistes 33 a 64 (704 essais)" or "ECHEC pistes") end
print(bad==0 and "SCRIPT OK" or "ECHECS "..bad)
