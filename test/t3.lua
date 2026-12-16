local function sim(o)
  local T={i=o.start,n=o.n}; local pend={}; local now=0; local sent=0
  local function set(v) pend[#pend+1]={t=now+(o.lat or 2),v=v} end
  local cur=setmetatable({},{__index=function(_,k) if k=="Index" then return {value=T.i+(o.base or 0)} end end})
  local last=o.start
  cur.Next=function() if o.wrap==nil then set(math.min(T.i+1,T.n-1)) end end
  cur.Previous=function() set(math.max(T.i-1,0)) end
  _G.mpc={tracks={currentTrack=cur,GetCount=function() if o.nocount then error("x") end return T.n end,SizeNormalTracks=function() return 0 end},
   clipMatrix={SelectTrack=function(v) if o.selfail then error("no") end if v>=0 and v<T.n then set(v) end end},ui={ShowTUIFeedback=function(s) T.msg=s end}}
  _G.boutonsPistes={midiOut={SendMIDICC=function() sent=sent+1 end},mappings={script={AddCCToScript=function() end}},timer={Start=function() end}}
  local p=print; print=function() end
  dofile("pkg/mpc_remap_control_v1.0.1/boutonsPistes.lua"); boutonsPistes.OnLoad()
  local function tick(k) for _=1,k do now=now+1; while pend[1] and pend[1].t<=now do T.i=table.remove(pend,1).v end boutonsPistes.HandleTimer() end end
  for _,s in ipairs(o.seq) do if s<0 then tick(-s) else boutonsPistes.HandleMIDICC(15,110,({[102]=2,[103]=3,[104]=4,[105]=5})[s] or s) end end
  tick(120); print=p
  local ok=T.i==o.want and sent>=1
  print((ok and "ok    " or "ECHEC ")..o.name.." -> "..T.i.." (attendu "..o.want..")"); return ok
end
local all=true
for _,o in ipairs{
 {name="suivante",start=3,n=24,seq={103},want=4},{name="precedente",start=3,n=24,seq={102},want=2},
 {name="5 appuis rapides",start=3,n=24,seq={103,103,103,103,103},want=8},
 {name="+8",start=3,n=24,seq={105},want=11},{name="-8",start=20,n=24,seq={104},want=12},
 {name="+8 fin",start=20,n=24,seq={105},want=23},{name="-8 debut",start=3,n=24,seq={104},want=0},
 {name="+8 +8 rapides",start=0,n=24,seq={105,105},want=16},{name="+8 puis +1",start=0,n=24,seq={105,103},want=9},
 {name="index base 1, +8",start=3,n=24,base=1,seq={105},want=11},{name="index base 1, -8",start=20,n=24,base=1,seq={104},want=12},
 {name="sans nombre, +8",start=3,n=24,nocount=true,seq={105},want=11},{name="sans nombre, +8 fin",start=20,n=24,nocount=true,seq={105},want=23},
 {name="SelectTrack en erreur",start=3,n=24,selfail=true,seq={105},want=11},
 {name="deja a la fin",start=23,n=24,seq={105,103},want=23},{name="deja au debut",start=0,n=24,seq={104,102},want=0},
 {name="lent",start=3,n=24,lat=3,seq={103,103,-2,105},want=13}} do all=sim(o) and all end
for _,o in ipairs{{name="piste 17",start=3,n=24,seq={81},want=16},{name="piste 30 absente",start=3,n=24,seq={94},want=3},{name="premiere",start=9,n=24,seq={6},want=0},{name="+4",start=3,n=24,seq={9},want=7},{name="-4",start=3,n=24,seq={8},want=0},{name="+16",start=3,n=24,seq={41},want=19},{name="-16 base1",start=20,n=24,base=1,seq={40},want=4},{name="+16 sans nombre",start=3,n=24,nocount=true,seq={41},want=19},{name="derniere",start=9,n=24,seq={7},want=23}} do all=sim(o) and all end
print(all and "TOUT OK" or "ECHECS")
local bad=0
local function g(a,want,ko)
  local log={}; local cur="Main Mode"
  mpc={tracks={currentTrack={}},ui={ShowTUIFeedback=function()end},commandManager={Undo=function() log[#log+1]="undo" end},engineMode=setmetatable({RequestModeChange=function(n) log[#log+1]=n; if not ko then cur=n end end},{__index=function(_,k) if k=="CurrentMode" then return {value=cur} end end}),controlSurface={matrix={Press=function() log[#log+1]="touche" end}}}
  boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
  local p=print; print=function()end; dofile("pkg/mpc_remap_control_v1.0.1/boutonsPistes.lua"); boutonsPistes.OnLoad(); boutonsPistes.HandleMIDICC(15,110,a); for _=1,30 do boutonsPistes.HandleTimer() end; print=p
  local r=table.concat(log,"+"); if r~=want then bad=bad+1; print("ECHEC",a,r,want) end
end
g(11,"Track Edit") g(15,"Clip Matrix") g(15,"Clip Matrix+touche",true) g(16,"Clip Editor") g(18,"Step Sequencer") g(20,"Q-Link Edit") g(21,"MIDI Learn") g(50,"undo") g(1,"")
print(bad==0 and "VUES OK" or "ECHECS")


local function pas(mode,acts,want,wp)
  local n,p,t,par=0,0,0,0
  mpc={tracks={currentTrack={}},ui={ShowTUIFeedback=function()end},engineMode={},controlSurface={stepSequencer={GetCurrentMode=function() return mode end},stepSeqNext={Press=function() n=n+1 end,Release=function()end},stepSeqPrev={Press=function() p=p+1 end,Release=function()end}}}
  boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
  local pr=print; print=function()end; dofile("pkg/mpc_remap_control_v1.0.1/boutonsPistes.lua"); boutonsPistes.OnLoad()
  for _,a in ipairs(acts) do boutonsPistes.HandleMIDICC(15,110,a); assert(n+p-par<=1); par=n+p end
  for _=1,100 do local b=n+p; boutonsPistes.HandleTimer(); assert(n+p-b<=1) end; print=pr
  print((n==want and p==(wp or 0)) and "ok    pas" or "ECHEC pas",mode,n,p)
end
pas("Track Mute",{54},16) pas("Drum Seq",{55},0,16) pas(nil,{54},16) pas("x",{54,54},32) pas("x",{54,55},1,16)

pas("x",{44},4) pas("x",{45},0,4) pas("x",{46},8) pas("x",{47},0,8)
local function bus(nom,a,o,want)
  local noms={"Kick","Bass","Master Kick","Mese"}; local sorties=o.sorties or {"Return 1","Submix 1","Submix 2","Master"}
  local tous={}; for _,n in ipairs(noms) do tous[#tous+1]=n end; for _,n in ipairs(sorties) do tous[#tous+1]=n end
  local i=o.start or 0; local pend={}; local now=0; local mode="Main Mode"; local msg=""
  local function set(v) pend[#pend+1]={now+3,v} end
  local cur=setmetatable({Next=function() if i<(o.fin or #tous)-1 then set(i+1) end end,Previous=function()end},{__index=function(_,k) if k=="Index" then return {value=i} elseif k=="Name" then return {value=tous[i+1]} end end})
  local mt={}; for k,n in ipairs(sorties) do mt[k-1]={Name={value=n}} end
  mpc={tracks={currentTrack=cur,masterTracks=o.sansnoms and {} or mt,SizeMasterTracks=function() return #sorties end,SizeNormalTracks=function() return 4 end,GetCount=function() return #tous end,SetCurrentTrack=function(v) if not o.set then error("refus") end set(v) end},
   masterClipMatrix={SelectTrack=function(v) if o.mcm then set(4+v) end end},clipMatrix={SelectTrack=function(v) set(v) end},ui={ShowTUIFeedback=function(s) msg=s end},
   controlSurface=setmetatable({},{__index=function(_,k) return {Press=function() msg=msg..k.."@"..tous[i+1].."@"..mode end,Release=function()end} end}),
   engineMode=setmetatable({RequestModeChange=function(n) mode=n end},{__index=function(_,k) if k=="CurrentMode" then return {value=mode} end end})}
  boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
  local pr=print; print=function()end; dofile("pkg/mpc_remap_control_v1.0.1/boutonsPistes.lua"); boutonsPistes.OnLoad(); msg=""; boutonsPistes.HandleMIDICC(15,110,a)
  for _=1,300 do now=now+1; while pend[1] and pend[1][1]<=now do i=table.remove(pend,1)[2] end boutonsPistes.HandleTimer() end; print=pr
  local r=tous[i+1].."|"..mode.."|"..(msg:find("introuvable") and "non" or msg)
  print((r==want and "ok    bus " or "ECHEC bus ")..nom.." = "..r)
end
bus("matrice",58,{mcm=true},"Master|Track Mixer|") bus("submix",60,{mcm=true},"Submix 1|Track Mixer|")
bus("setcurrent",58,{set=true},"Master|Track Mixer|") bus("pas a pas",58,{},"Master|Track Mixer|") bus("sans noms",60,{sansnoms=true},"Submix 1|Track Mixer|")
bus("impossible",58,{fin=4},"Kick|Main Mode|non") bus("deja dessus",58,{start=7},"Master|Track Mixer|") bus("outputs",58,{mcm=true,sorties={"Return 1","Outputs 1,2"}},"Outputs 1,2|Track Mixer|")

local function mix(nom,acts,o,want)
  local log={}; local mode=o.mode or "Main Mode"; local pend={}; local now=0
  local cs={mix={Press=function() log[#log+1]="mix"; if o.mix then mode="Track Mixer" end end,Release=function()end}}
  for i=1,6 do cs["fKey"..i]={Press=function() log[#log+1]="F"..i.."@"..mode end,Release=function()end} end
  mpc={tracks={currentTrack={}},ui={ShowTUIFeedback=function()end},controlSurface=cs,engineMode=setmetatable({RequestModeChange=function(n) if not o.refus then pend[#pend+1]={now+(o.lat or 1),n} end end},{__index=function(_,k) if k=="CurrentMode" then return {value=mode} end end})}
  boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
  local pr=print; print=function()end; dofile("pkg/mpc_remap_control_v1.0.1/boutonsPistes.lua"); boutonsPistes.OnLoad()
  local function tick(k) for _=1,k do now=now+1; while pend[1] and pend[1][1]<=now do mode=table.remove(pend,1)[2] end boutonsPistes.HandleTimer() end end
  for _,a in ipairs(acts) do if a<0 then tick(-a) else boutonsPistes.HandleMIDICC(15,110,a) end end tick(150); print=pr
  local r=table.concat(log,"+"); print((r==want and "ok    mix " or "ECHEC mix ")..nom.." = "..r)
end
for i=1,5 do mix("onglet "..i,{34+i},{},"F"..i.."@Track Mixer") end
mix("deja ouvert",{38},{mode="Track Mixer"},"F4@Track Mixer") mix("lent",{37},{lat=8},"F3@Track Mixer") mix("secours",{36},{refus=true,mix=true},"mix+F2@Track Mixer")
mix("refuse : aucun appui",{36},{refus=true},"mix") mix("change d'avis",{35,-2,39},{},"F5@Track Mixer") mix("autre vue entre-temps",{35,-3,11},{},"")

bus("master pan",61,{mcm=true},"Master|Track Mixer|fKey2@Master@Track Mixer") bus("master effets",62,{mcm=true},"Master|Track Mixer|fKey4@Master@Track Mixer")
bus("return pan",63,{mcm=true},"Return 1|Track Mixer|fKey2@Return 1@Track Mixer") bus("return effets",64,{},"Return 1|Track Mixer|fKey4@Return 1@Track Mixer")
bus("effets introuvable",62,{fin=4},"Kick|Main Mode|non") bus("deja master",62,{start=7},"Master|Track Mixer|fKey4@Master@Track Mixer")
pas("x",{48},1) pas("x",{49},0,1) pas("x",{48,48,48},3)
