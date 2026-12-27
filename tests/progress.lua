-- Walk a full connected campaign with public player actions. No starting
-- bonuses. Individual towns are deliberately paused while not open.
io.stdout:setvbuf("line")
local G,T,P=require("sim.game"),require("tests.township"),require("tests.play")
local C,D,R,S=G.core,G.data,G.realm,G.story
-- Leave routes to the settlers, optionally picking the first suggestion
-- when a chapter explicitly calls for more paths.
P.paths=os.getenv("PILGRIMS_PATHS")
assert(not P.paths or P.paths=="natural" or P.paths=="survey","Expected natural or survey")
local min,max,floor=math.min,math.max,math.floor
local seed,years,max_towns,output=tonumber(arg[1]) or 7346,tonumber(arg[2]) or 165,tonumber(arg[3]) or 13,arg[4]
local s=arg[7] and require("tests.import")(arg[7]) or G.new(seed,tonumber(arg[5]) or 1,tonumber(arg[6]) or 2)
local actors={}
local began=os.clock()
local function log(t,action,n)
    local info=R.summary(t)
    print(("%6ds  Y%4d (%4.1fh)  %2d %-15s age%3d  %-9s %s"):format(os.clock()-began,floor(t.realm.day/96),t.realm.day*D.day_seconds/3600,t.province,t.name,t.winters,action,n))
end
local function send()
    if s.winters<4 or #s.people<47 or s.stock.coin<185 then return end
    local target,low
    for id,t in pairs(s.archives) do
        local n=t.chapterwork.routes[s.province] or 0
        for _,f in ipairs(s.realm.freight) do if f.to==id and f.from==s.province then n=n+1 end end
        if (not low or low>n or low==n and id<target) and not t.over then target,low=id,n end
    end
    if not target then return end
    local p=s.chapterwork
    local book=G.projects.stories[s.province]
    for i=1,min(6,p.stage+2) do
        for _,g in ipairs(book[i].goals) do
            if g[1]=="send" then
                local k=g[2]
                local amount=min(g[3]-(p.sent[k] or 0),100,floor(s.stock[k]*.57))
                if amount>0 and R.send(s,target,k,amount) then return end
            end
        end
    end
    if low>=1 then return end
    for _,k in ipairs({"coat","plank","tools","log","firewood","stone","chart","bread"}) do
        local amount=math.ceil(100/D.item[k].price)
        if s.stock[k]>amount*2.25 and R.send(s,target,k,amount) then return end
    end
end
local function visit(id)
    if id~=s.province then assert(R.visit(s,id)) end
end
local function examine()
    if s.realm.founded>=max_towns or s.winters<7 or #s.people<65 then return end
    for i=2,max_towns do
        local kit=(i==3 or i==8 or i>10) and 3 or 1
        if R.can_found(s,i,kit) then
            local from=s.province
            log(s,"found",i)
            assert(R.found(s,i,kit));visit(from)
            return
        end
    end
end
for round=1,years do
    local complete=0
    for id=1,max_towns do
        if R.town(s,id) then
            visit(id)
            if s.chapterwork.stage<6 then
                actors[id]=actors[id] or T.player(id,log)
                for i=1,2 do
                    P.run(s,48,actors[id])
                    if s.event then S.choose(s,actors[id](s,true)) end
                    if s.over then T.report(s);error(s.over) end
                    send()
                end
                examine()
                if s.winters%10==0 or s.winters==4 then T.report(s) end
            else
                complete=complete+1
                send()
            end
        end
    end
    if round%5==0 then
        local v=R.summary(s)
        print("ROUND",round,"towns",v.towns,"seals",v.seals,"years",v.winters,"healthy",v.healthy,"delivered",v.delivered,"stages",table.concat(v.level,","))
    end
    if complete==max_towns then break end
end
for id=1,max_towns do if R.town(s,id) then visit(id);T.report(s) end end
visit(1)
if output and output~="-" then require("tests.export")(s,output) end
log(s,"done",s.realm.fame)
