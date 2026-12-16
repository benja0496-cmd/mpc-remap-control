-- Track Select : touche tenue, banque, fermeture
local PK="pkg/mpc_remap_control_v1.5/boutonsPistes.lua"; local bad=0
local function sim(o)
  local W={log={},i=3,pop="No Popup",now=0,pend={},msg=""}; local function L(x) W.log[#W.log+1]=x end
  local function dans(k,f) W.pend[#W.pend+1]={W.now+k,f} end
  local cs=setmetatable({},{__index=function(_,k) if o.absent and o.absent[k] then return nil end return {Press=function() L(k) end,
    Hold=function() L("+"..k); W.tenu=k; if (o.ouvre or "main")==k then dans(o.lent or 25,function() if W.tenu==k then W.pop="Track Select" end end) end end,
    Release=function() L("-"..k); W.tenu=nil; if not o.natif then W.pop="No Popup" end end} end})
  mpc={tracks={currentTrack=setmetatable({},{__index=function(_,k) if k=="Index" then return {value=W.i} end end}),GetCount=function() return 40 end},clipMatrix={SelectTrack=function(v) W.i=v end},controlSurface=cs,ui={ShowTUIFeedback=function(s) W.msg=s end,popups={CloseCurrentPopup=function() L("close") end}},
    engineMode=setmetatable({RequestModeChange=function(m) L("vue "..m) end},{__index=function(_,k) if k=="CurrentMode" then return {value="Main Mode"} elseif k=="CurrentPopup" and not o.popnil then return {value=W.pop} end end})}
  boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
  local pr=print; print=function()end; dofile(PK); boutonsPistes.OnLoad(); print=pr
  W.tick=function(k) for _=1,k do W.now=W.now+1; local r={}; for _,e in ipairs(W.pend) do if e[1]<=W.now then e[2]() else r[#r+1]=e end end; W.pend=r; boutonsPistes.HandleTimer() end end
  W.act=function(a) if a>=128 then boutonsPistes.HandleMIDICC(15,111,a//128) end boutonsPistes.HandleMIDICC(15,110,a%128) end
  W.relache=function() boutonsPistes.HandleMIDICC(15,114,0) end
  return W end
local function ck(n,W,want) local r=table.concat(W.log," "); if r~=want then bad=bad+1 end print((r==want and "ok    " or "ECHEC ")..n.." = "..r.."  "..W.msg) end
local W
for b=0,3 do W=sim{}; W.act(920+b); W.tick(200); ck("tenu, ouvert "..b,W,"+main bank"..(b+1)); W.i=20; W.tick(50); ck("piste choisie, toujours ouvert",W,"+main bank"..(b+1)); W.relache(); ck("relache",W,"+main bank"..(b+1).." -main") end
W=sim{}; W.act(921); W.relache(); W.tick(200); ck("court : reste ouvert",W,"+main bank2"); W.i=18; W.tick(3); ck("court : piste choisie",W,"+main bank2 -main")
W=sim{}; W.act(921); W.relache(); W.tick(220); ck("court : pas encore 4 s",W,"+main bank2"); W.tick(12); ck("court : 4 s",W,"+main bank2 -main")
W=sim{}; W.act(921); W.relache(); W.tick(100); W.act(921); W.relache(); W.tick(100); ck("court deux fois : ferme",W,"+main bank2 -main")
W=sim{}; W.act(921); W.relache(); W.tick(100); W.act(922); W.relache(); W.tick(100); ck("B puis C",W,"+main bank2 -main +main bank3")
W=sim{}; W.act(921); W.relache(); W.tick(100); W.act(14); W.tick(100); ck("autre fonction",W,"+main bank2 -main vue Arrange")
W=sim{ouvre="trackSelect"}; W.act(923); W.tick(300); W.relache(); ck("repli trackSelect",W,"+main -main +trackSelect bank4 -trackSelect")
W=sim{ouvre="rien"}; W.act(923); W.tick(400); W.relache(); ck("ne s'ouvre pas",W,"+main -main +trackSelect -trackSelect +programSelect -programSelect")
W=sim{popnil=true}; W.act(920); W.tick(100); W.relache(); ck("fenetre inconnue",W,"+main bank1 -main")
W=sim{natif=true}; W.pop="Track Select"; W.act(922); W.tick(5); W.relache(); ck("Main deja tenu",W,"bank3")
W=sim{}; W.act(921); W.tick(5); W.act(3); W.tick(50); ck("interrompu avant ouverture",W,"+main -main")
print(bad==0 and "CHOIX OK" or "ECHECS "..bad)
