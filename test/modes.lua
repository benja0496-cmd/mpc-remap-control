-- Boutons Step : Set tenu + bouton, verification du mode
local PK="pkg/mpc_remap_control_v2.0/boutonsPistes.lua"; local bad=0
local MODES={"Drum Seq","Note Seq","Step Edit","Note Length","Last Step","Automation","Clip Launch","Row Launch","Track Select","Track Arm","Track Mute","Pad Mute","Next Seq","Q-Link Pad Grid","Visuals","Edit Actions"}
local function sim(o) o=o or {}
  local W={log={},mode=o.mode or "Drum Seq",msg="",set=false,pas=0,pop=o.pop or "No Popup"}; local function L(x) W.log[#W.log+1]=x end
  local ss={Press=function(n) L("p"..n); if W.set and not o.sourd then W.mode=MODES[n]; if n==5 and not o.sansfen then W.apres=o.lent or 6 end elseif not W.set then W.pas=W.pas+1 end end,Release=function(n) L("r"..n) end,GetCurrentMode=function() if o.muet then error("non") end return W.mode end}
  local cs=setmetatable({},{__index=function(_,k) if k=="stepSequencer" then return ss end return {Press=function() L(k) end,Release=function() L("-"..k); if k=="stepSeqSet" then W.set=false end end,Hold=function() L("+"..k); if k=="stepSeqSet" then W.set=true end end} end})
  mpc={tracks={currentTrack={Index={value=0}},GetCount=function() return 20 end},clipMatrix={SelectTrack=function(v) L("piste"..v) end},controlSurface=cs,ui={ShowTUIFeedback=function(s) W.msg=s end,popups={CloseCurrentPopup=function() L("ferme "..W.pop); W.pop="No Popup"; W.mode=o.mode or "Track Select" end}},engineMode=setmetatable({RequestModeChange=function(m) L("vue "..m) end},{__index=function(_,k) if k=="CurrentMode" then return {value="Main Mode"} elseif k=="CurrentPopup" then return {value=W.pop} end end})}
  boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
  local pr=print; print=function()end; dofile(PK); boutonsPistes.OnLoad(); print=pr; W.msg=""
  W.tick=function(k) for _=1,k do if W.apres then W.apres=W.apres-1; if W.apres==0 then W.pop="Step Last"; W.apres=nil end end boutonsPistes.HandleTimer() end end
  W.act=function(a) if a>=128 then boutonsPistes.HandleMIDICC(15,111,a//128) end boutonsPistes.HandleMIDICC(15,110,a%128) end
  W.macro=function(t) boutonsPistes.HandleMIDICC(15,112,#t); for _,a in ipairs(t) do W.act(a) end end
  return W end
local function ck(n,W,want,mode,msg) local r=table.concat(W.log," "); local ok=r==want and W.mode==mode and W.msg==(msg or "") and not W.set and W.pas==0; if not ok then bad=bad+1 end print((ok and "ok    " or "ECHEC ")..n.." = "..r.." | "..W.mode.." | "..W.msg) end
local W
for n=1,16 do if n~=15 then W=sim{mode=n==1 and "Track Arm" or "Drum Seq"}; W.act(929+n); W.tick(40); if n==5 and W.pop~="Step Last" then bad=bad+1 print("ECHEC fenetre fermee trop tot") end ck(MODES[n],W,"+stepSeqSet p"..n.." r"..n.." -stepSeqSet",MODES[n]) end end
W=sim{mode="Track Arm"}; W.act(939); W.tick(40); ck("deja dans ce mode",W,"","Track Arm")
W=sim{mode="TrackArm"}; W.act(939); W.tick(40); ck("nom ecrit autrement",W,"","TrackArm")
W=sim{sourd=true}; W.act(939); W.tick(60); ck("mode refuse : dit, pas recommence",W,"+stepSeqSet p10 r10 -stepSeqSet","Drum Seq","Boutons Step : Drum Seq, pas Track Arm")
W=sim{muet=true}; W.act(939); W.tick(60); ck("mode inconnu",W,"+stepSeqSet p10 r10 -stepSeqSet","Track Arm")
W=sim{}; W.act(939); W.tick(1); W.act(14); W.tick(40); ck("interrompu avant l'appui",W,"+stepSeqSet -stepSeqSet vue Arrange","Drum Seq")
W=sim{}; W.act(939); W.tick(4); W.act(14); W.tick(40); ck("interrompu pendant l'appui",W,"+stepSeqSet p10 r10 -stepSeqSet vue Arrange","Track Arm")
W=sim{}; W.act(939); W.tick(40); W.act(938); W.tick(40); ck("deux de suite",W,"+stepSeqSet p10 r10 -stepSeqSet +stepSeqSet p9 r9 -stepSeqSet","Track Select")
W=sim{}; W.macro{939,14}; W.tick(80); ck("macro",W,"+stepSeqSet p10 r10 -stepSeqSet vue Arrange","Track Arm")
local B,D="+stepSeqSet p5 r5 -stepSeqSet"," +stepSeqSet p1 r1 -stepSeqSet"
W=sim{}; W.act(934); W.tick(165); ck("Last Step : pas encore 3 s",W,B,"Last Step"); W.tick(10); ck("Last Step : fermee apres 3 s",W,B.." ferme Step Last","Track Select"); W.tick(400); ck("Last Step : puis Drum Seq, une seule fois",W,B.." ferme Step Last"..D,"Drum Seq")
W=sim{lent=50}; W.act(934); W.tick(300); ck("Last Step : fenetre lente",W,B.." ferme Step Last"..D,"Drum Seq")
W=sim{}; W.act(934); W.tick(60); W.pop="No Popup"; W.mode="Track Select"; W.tick(300); ck("Last Step : fermee a la main",W,B..D,"Drum Seq")
W=sim{}; W.act(934); W.tick(60); W.pop="Save Project"; W.tick(300); ck("Last Step : autre fenetre laissee",W,B,"Last Step")
W=sim{}; W.act(934); W.tick(60); W.act(14); W.tick(300); ck("Last Step : action suivante",W,B.." ferme Step Last vue Arrange","Track Select")
W=sim{}; W.macro{934,14}; W.tick(300); ck("Last Step : macro",W,B.." ferme Step Last vue Arrange","Track Select")
W=sim{}; W.act(934); W.tick(178); W.act(939); W.tick(300); ck("Last Step : autre mode demande juste apres",W,B.." ferme Step Last +stepSeqSet p10 r10 -stepSeqSet","Track Arm")
W=sim{mode="Drum Seq"}; W.act(934); W.tick(400); ck("Last Step : on etait deja en Drum Seq",W,B.." ferme Step Last","Drum Seq")
W=sim{sansfen=true}; W.act(934); W.tick(300); ck("Last Step : sans fenetre",W,B,"Last Step","Last Step : fenetre pas trouvee ()")
print(bad==0 and "MODES OK" or "ECHECS "..bad)
