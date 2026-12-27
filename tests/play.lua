-- A reproducible player. All stock changes and work go through the public commands.
local G=require("sim.game")
local C,W,E,S,D=G.core,G.world,G.work,G.story,G.data
local P={}
function P.site(s,id,edge)
    local def=D.building[id]
    if def.site then
        local k=W.land.closest(s,W,def.site,W.center,true)
        if k and W.allowed(s,id,k) then return k end
        return
    end
    local top,at=-1e9
    local spread=#s.buildings>18
    local range=math.min(45,11+math.floor(#s.buildings/32)*3)
    if id=="fish" then range=range+8 end
    local need={}
    local service=id=="market" or id=="well" or id=="watch"
    if spread and (service or def.store) then
        for _,b in ipairs(s.buildings) do
            local kind=D.building[b.type]
            if service and kind.beds and not W.service(s,b.k,id) or not service and kind.jobs>0 then
                local minutes=1000
                for _,k in ipairs(s.map.stores) do minutes=math.min(minutes,W.distance(k,b.k)) end
                if minutes>4 or service then need[#need+1]=b.k end
            end
        end
    end
    for y=-range,range do for x=-range,range do
        local t=s.map.tiles[W.key(x,y)]
        if (not edge or t.far) and W.allowed(s,id,t.k) then
            local q=W.survey(s,t.k,id)
            local dist=math.abs(t.x)+math.abs(t.y)
            local want=(id=="hunt" or id=="forester" or id=="gather") and 15 or 4
            if id=="fish" then want=38 end
            local v=q*want-dist-(s.roads[t.k] and 4 or 0)-(t.kind=="tree" and 2 or 0)
            if t.bank and D.building[id].terrain~="bank" then v=v-5 end
            if id=="forester" and W.service(s,t.k,"gather",3) then v=v-4 end
            if spread and not t.wet then
                -- Reserve lanes, seek intact forests and serve distant producers.
                if (x+1)%4==0 or (y+1)%4==0 then v=v-13 end
                if def.terrain=="wood" then v=v+q*16 end
                if id=="field" or id=="orchard" then v=v+(q-.7)*17 end
                if def.beds and W.service(s,t.k,"well") then v=v+2 end
                for _,key in ipairs(need) do
                    local d=W.distance(key,t.k)
                    if d<=6 then v=v+(7-d)*.81 end
                end
            end
            if v>top then at=t.k;top=v end
        end
    end end
    return at
end
function P.place(s,id,edge)
    if E.available(s,id) then
        local k=P.site(s,id,edge)
        if k then
            local ok,_,b=E.place(s,id,k)
            if ok and not P.paths and #s.buildings>18 and not s.map.tiles[k].wet then
                W.near(s,k,2,function(t)
                    if not t.kind and not s.roads[t.k] and ((t.x+1)%4==0 or (t.y+1)%4==0) then
                        E.road(s,t.k,true)
                    end
                end)
            end
            return ok and b
        end
    end
end
function P.mark(s,kind,n)
    local targets={}
    local protect=kind=="ore" and "mine" or kind=="stone" and "quarry"
    for dist=1,W.R*2 do
        for x=math.max(1-W.R,-dist),math.min(W.R-1,dist) do
            local y=dist-math.abs(x)
            if y<W.R then
                for sign=-1,1,2 do
                    local t=s.map.tiles[W.key(x,y*sign)]
                    if t.kind==kind and not s.map.queue[t.k] and (s.map.far or not t.far)
                        and not (protect and W.service(s,t.k,protect)) then
                        targets[#targets+1]=t.k
                    end
                    if y==0 then break end
                end
            end
        end
        if #targets>=n then break end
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
