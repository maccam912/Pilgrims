-- Survey placement, bank connectivity, and save / reload invariants. Flood fill
-- once from the hall and once across a bridge, independent of the A* walker.
local G=require("sim.game")
local W,E=G.world,G.work
local function reachable(s,start)
    local reached,queue={[start]=true},{start}
    local i=1
    local steps={1,-1,W.N,-W.N}
    while queue[i] do
        for _,d in ipairs(steps) do
            local k=queue[i]+d
            local t=s.map.tiles[k]
            if t and not reached[k] and math.abs(t.x)<W.R and math.abs(t.y)<W.R and
                (not t.wet or s.map.bridges[k]) then
                reached[k]=true;queue[#queue+1]=k
            end
        end
        i=i+1
    end
    return reached,#queue
end
local count=tonumber(arg[1]) or 32
local abroad=arg[2]=="abroad"
local dry,far,sites=0,0,0
for i=1,count do
    local s=G.new(i*6229,1+(i-1)%4,2,abroad and 2+(i-1)%12 or 1)
    local front=reachable(s,W.center)
    for j,t in ipairs(s.map.tiles) do
        if math.max(math.abs(t.x),math.abs(t.y))<W.R and not t.wet then
            assert(not not front[j]==not t.far,("map %s at %d,%d"):format(s.seed,t.x,t.y))
        end
    end
    local y=i%63-31
    local k=W.key(math.floor(W.river(s,y)+.5),y)
    E.place(s,"bridge",k,true)
    local all,n=reachable(s,W.center)
    dry=dry+n
    local initial=table.concat(s.map.sites,",")
    for _,kind in ipairs(W.land.types) do
        local lodes=s.map.lodes[kind]
        assert(#lodes==(s.map.land.site==kind and 8 or 4),kind.." missing in "..s.seed)
        for _,l in ipairs(lodes) do
            assert(all[l])
            if not front[l] then far=far+1 end
            sites=sites+1
        end
    end
    W.change(s,s.map.sites[3],0)
    local state=G.restore(G.pack(s))
    assert(initial==table.concat(state.map.sites,","),"A load changed the seed")
end
print(string.format("%d seeds, %.0f dry interior tiles per seed, %d sites tested, %d across water",count,dry/count,sites,far))
