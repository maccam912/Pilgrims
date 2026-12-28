-- The book is a read-only snapshot. Older dates and current traffic
-- survive saves, while worn-out routes disappear from the live list.
local G,B=require("sim.game"),require("sim.pathbook")
local W,Play=G.world,require("tests.play")
local a,b,c=W.key(1,0),W.key(2,0),W.key(3,0)
local function cross(s,k,q,n)
    for _=1,n do W.tread(s,k,q) end
end
do
    local s=G.new()
    assert(not B.suggest and not B.plan and #B.report(s).formed==0)
    cross(s,a,b,30)
    Play.run(s,1)
    assert(s.pathNotice and W.formed(s,a)==1 and W.formed(s,b)==1)
    cross(s,b,c,30)
    Play.run(s,1)
    local n=0
    for _,log in ipairs(s.journal) do if log.kind=="path" then n=n+1;assert(log.k==a) end end
    assert(n==1)
    local rows=B.report(G.restore(G.pack(s))).formed
    assert(#rows==3 and rows[1].k==c and rows[1].day==2 and rows[2].k==a and rows[3].k==b)
end
do
    local s=G.new(7346,1,2,7)
    s.chapterwork.stage=3
    local function credit(n)
        local report=B.report(s)
        assert(report.goal==166 and report.chapter==4 and report.total==n)
        for _,g in ipairs(G.projects.conditions(s,4)) do
            if g.kind=="roads" then assert(g.n==n);return end
        end
        error("Missing path goal")
    end
    credit(0)
    cross(s,a,b,30)
    W.paths_at_dawn(s)
    credit(2)
    for _=1,120 do W.paths_at_dawn(s) end
    s=G.restore(G.pack(s))
    assert(not next(s.roads) and #B.report(s).tracks==0)
    credit(2)
    cross(s,a,b,30);cross(s,b,c,30)
    W.paths_at_dawn(s)
    credit(3)
end
local n=tonumber(arg[1]) or 13
for i=1,n do
    local s=G.new(i*6343,(i-1)%4+1,2,(i-1)%13+1)
    local b,c=W.key(-1,-1),W.key(0,-1)
    cross(s,W.center,a,3)
    cross(s,b,c,6)
    local tools,changes=s.stock.tools,s.map.revision
    local r=B.report(s)
    assert(#r.tracks==3 and r.tracks[1].k==b and r.tracks[2].k==c and r.tracks[3].k==a)
    assert(r.tracks[1].n==48 and r.tracks[3].n==24)
    assert(#s.orders==0 and not next(s.roads) and s.stock.tools==tools and s.map.revision==changes)
    cross(s,b,c,30)
    W.paths_at_dawn(s)
    assert(r.tracks[1].n==48 and #r.formed==0)
    local fresh=B.report(s)
    assert(fresh.laid==2 and #fresh.formed==2 and #fresh.tracks==0)
end
print(n,"towns with read-only reports, formation dates, overgrowth and lasting chapter credit")
