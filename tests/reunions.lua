-- Replay the same normal town-building strategy on each climate. Count
-- separated children on their birth day and at each seasonal lesson.
local G,P=require("sim.game"),require("tests.play")
local C,T=G.core,G.training
local player=require("tests.steward").player
local manage=require("tests.crafts").manage
local births,apart,seasons,missed=0,0,0,0
local function census(s,newborn)
    local parents={}
    for _,p in ipairs(s.people) do parents[p.lineage]=p end
    for _,child in ipairs(s.people) do
        local parent=parents[child.parent]
        if parent and not C.adult(s,child) and (not newborn or child.born==s.day) then
            local separate=child.home==0 or child.home~=parent.home
            if newborn then
                births=births+1
                if separate then apart=apart+1 end
            else
                seasons=seasons+1
                if separate then missed=missed+1 end
            end
        end
    end
end
local teach=T.family
function T.family(s)
    census(s,false)
    teach(s)
end
for i=1,tonumber(arg[1]) or 8 do
    local s=G.new(7346*i,(i-1)%4+1,2)
    local actor=player({max=115,cadence=3,extra=manage})
    local start=births
    for day=1,96*(tonumber(arg[2]) or 25) do
        local prior=s.births
        P.run(s,1,actor)
        assert(not s.over,s.over)
        if prior~=s.births then census(s,true) end
    end
    assert(s.births==births-start)
    print(s.name,s.winters,"winters",#s.people,"people",s.births,"births")
end
print("Apart at birth",apart,births,"Child-seasons apart",missed,seasons)
