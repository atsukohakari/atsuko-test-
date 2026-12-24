local R = loadmodule("Hub/modules/rabbit.lua")
local follow, mood = R.decide(3, false, "thinking")
T.eq(follow, true)
T.eq(mood, "thinking")
T.eq(R.decide(0.7, true), true)
T.eq(R.decide(0.7, false), false)
T.eq(R.decide(0, true), false)
local x,v = 0,0
for i = 1,100 do x,v = R.spring(x,v,3,0.033) end
T.ok(math.abs(x-3) < 0.001)
local keys = { {0, {0,1,2}}, {1,{10,11,12}} }
T.eq(R.sample(keys,0.5),5)
T.eq(R.sample(keys,2),10)
T.eq(R.sample(nil,1),0)
local reads = 0
R.init({Core = {canUse = function() return false end}, FS = {read = function() reads += 1 end}})
T.eq(R.start(), false)
T.eq(reads, 0)
