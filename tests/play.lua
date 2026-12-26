-- A reproducible player. All stock changes and work go through the public commands.
local G=require("sim.game")
local C,W,E,S,D=G.core,G.world,G.work,G.story,G.data
local P={}
function P.site(s,id,edge)
    local top,at=-1e9
    for _,t in ipairs(s.map.tiles) do
        if (not edge or t.far) and (math.abs(t.x)<12 and math.abs(t.y)<12) and W.allowed(s,id,t.k) then
            local q=W.survey(s,t.k,id)
            local dist=math.abs(t.x)+math.abs(t.y)
            local want=(id=="hunt" or id=="forester" or id=="gather") and 15 or 4
            local v=q*want-dist-(s.roads[t.k] and 4 or 0)-(t.kind=="tree" and 2 or 0)
            if t.bank and D.building[id].terrain~="bank" then v=v-5 end
            if id=="forester" and W.service(s,t.k,"gather",3) then v=v-4 end
            if v>top then at=t.k;top=v end
        end
    end
    return at
end
function P.place(s,id,edge)
    if E.available(s,id) then
        local k=P.site(s,id,edge)
        if k then
            local ok,_,b=E.place(s,id,k)
            return ok and b
        end
    end
end
function P.mark(s,kind,n)
    local targets={}
    for _,t in ipairs(s.map.tiles) do
        if t.kind==kind and not s.map.queue[t.k] and (s.map.far or not t.far) then
            targets[#targets+1]=t.k
        end
    end
    table.sort(targets,function(a,b)
        local da,db=W.distance(a,W.center),W.distance(b,W.center)
        return da<db or da==db and a<b
    end)
    for i=1,math.min(#targets,n) do E.mark(s,targets[i],true) end
end
function P.report(s)
    local m=C.summary(s)
    print(string.format("Year %2d d%02d pop %2d/%2d  hp %3d mood %2d  food %3d  heat %3d  log %3d  stone %3d  tools %2d  spare %d  chapter %d",
       C.year(s),s.day%96,#s.people,C.beds(s),m.hp,s.mood,C.food(s),s.stock.firewood,s.stock.log,s.stock.stone,s.stock.tools,m.idle,s.chapter))
end
function P.run(s,days,act,show)
    local last=s.day+days
    while s.day<last and not s.over do
        if s.event then
            local i=act and act(s,true) or 3
            if not S.choose(s,i or 3) then assert(S.choose(s,0)) end
        end
        if s.tick==0 then
            if act then act(s,false) end
            if show and s.day%show==0 then P.report(s) end
        end
        assert(G.step(s))
    end
    return s
end
function P.basic(s,choice)
    if choice then return 3 end
    if s.day==0 then for _,id in ipairs({"cabin","fish","cutter","forester","hunt"}) do assert(P.place(s,id),id) end end
    if s.day==18 then P.mark(s,"stone",3) end
    if s.day==28 then P.place(s,"tailor") end
end
return P
