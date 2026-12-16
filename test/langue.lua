-- langue des messages : CC 113, signe de vie, piste absente
local msg,hb="",nil
mpc={tracks={currentTrack={Index={value=0}},GetCount=function() return 3 end},clipMatrix={SelectTrack=function()end},ui={ShowTUIFeedback=function(s) msg=s end},engineMode={}}
local tick=0
boutonsPistes={midiOut={SendMIDICC=function(...) local a={...}; for _,v in ipairs(a) do if type(v)=="number" then hb=a end end end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
local pr=print; print=function()end; dofile("pkg/mpc_remap_control_v1.0.2/boutonsPistes.lua"); boutonsPistes.OnLoad(); print=pr
local function table2s(t) local s={} for _,v in ipairs(t or {}) do s[#s+1]=tostring(v) end return table.concat(s,",") end
local function laisser(n) for _=1,n do tick=tick+1; pcall(boutonsPistes.HandleTimer,tick) end end
print("signe de vie avant :",table2s(hb)); boutonsPistes.HandleMIDICC(15,110,96); laisser(60); print("fr :",msg)
boutonsPistes.HandleMIDICC(15,113,1); msg=""; boutonsPistes.HandleMIDICC(15,110,96); laisser(60); print("en :",msg); print("signe de vie apres :",table2s(hb))
