-- Load a 13-town campaign separately for each possible keepsake. The only
-- help the maker gets is an order for the trade goal and buying the final
-- materials from the normal caravan. No promotion, work or supplies granted.
io.stdout:setvbuf("line")
local G=require("sim.game")
local K,C,R=G.keepsakes,G.core,G.realm
local P=require("tests.play")
local file=assert(arg[1],"Supply the full campaign")
local passed,total,hi,sum=0,0,0,0
local function run(town,skill,path)
    local s=require("tests.import")(file)
    if town~=s.province then assert(R.visit(s,town)) end
    local d=K.books[skill]
    local v=K.story(s,skill,path)
    local function decline(_,choice) if choice then return 0 end end
    local who
    for _,row in ipairs(K.candidates(s,skill,path)) do
        if C.age(s,row.p)<=50 then
            who=who or row.p
            if path==2 or K.condition(s,row.p,skill) then who=row.p;break end
        end
    end
    assert(K.begin(s,skill,path,who.id))
    local year=s.day
    local tag=""
    local function run_order()
        local _,n=K.progress(s)
        if path==2 and n<v.need and not s.workorder then
            local ok,why=G.workorders.start(s,v.good,v.need-n)
            if not ok then tag=why end
        end
    end
    run_order()
    for i=1,5*96 do
        P.run(s,1,decline)
        if s.over then error(s.over) end
        if s.event then assert(G.story.choose(s,0)) end
        if i%96==0 then run_order() end
        if s.promise.ready then
            for key,n in pairs(v.cost) do
                if s.stock[key]<n then G.story.trade(s,key,math.ceil(n-s.stock[key]),true) end
            end
            if K.seal(s) then break end
        end
    end
    total=total+1
    local days=s.day-year
    if s.promise then
        local ticks,n=K.progress(s)
        print("STALL",town,skill,path,v.title,who.name,ticks,d.days,n,v.need,tag)
    else
        passed=passed+1
        hi=math.max(hi,days)
        sum=sum+days
        G.work.assign(s)
        print("OK",town,skill,path,v.title,days,who.name,s.map.heircounts[skill])
    end
end
for _,skill in ipairs(K.order) do
    if not arg[2] or arg[2]==skill then
        for path=1,2 do run(1,skill,path) end
    end
end
for i=2,13 do
    local skill=K.locales[i].skill
    if not arg[2] or arg[2]==skill then run(i,skill,2) end
end
print("Completed",passed,total,"mean days",sum/math.max(1,passed),"max",hi)
assert(passed==total)
