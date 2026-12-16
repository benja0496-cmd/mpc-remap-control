local i,p=0,{}; local now=0
mpc={tracks={currentTrack=setmetatable({},{__index=function(_,k) if k=="Index" then return {value=i} end end}),GetCount=function() return 27 end},clipMatrix={SelectTrack=function(v) i=v end},ui={ShowTUIFeedback=function()end},engineMode={}}
boutonsPistes={midiOut={SendMIDICC=function()end},mappings={script={AddCCToScript=function()end}},timer={Start=function()end}}
local pr=print; print=function()end; dofile("pkg/mpc_remap_control_v1.0.1/boutonsPistes.lua"); boutonsPistes.OnLoad(); print=pr
local r={1}; for _,a in ipairs{41,41,40} do boutonsPistes.HandleMIDICC(15,110,a); for _=1,30 do boutonsPistes.HandleTimer() end; r[#r+1]=i+1 end; print(table.concat(r," "))
