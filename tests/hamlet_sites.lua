local G=require("sim.game")
local W,H,E,L=G.world,G.hamlets,G.work,G.hamlets.land
local count=tonumber(arg[1]) or 26
local n,near,roads=0,0,0
for i=1,count do
    local s=G.new(i*6587,1+(i-1)%4,2,1+(i-1)%13)
    s.tech.roads=true
    local seen={}
    for _,kind in ipairs(W.land.types) do
        local all=L.sites(s,W,kind)
        assert(#all>=2)
        local free=0
        for _,site in ipairs(all) do
            n=n+1
            local name=L.name(s,site,W)
            assert(not seen[name],name);seen[name]=true
            local k=L.site(s,site,W)
            local t=s.map.tiles[site]
            if t.far then assert(not k)
            elseif k then free=free+1 end
        end
        if free>0 then near=near+1 end
    end
    assert(E.place(s,"bridge",W.key(math.floor(W.river(s,0)+.5),0),true))
    for _,kind in ipairs(W.land.types) do
        for _,site in ipairs(L.sites(s,W,kind)) do
            local k=L.site(s,site,W)
            if k then
                assert(W.allowed(s,"hamlet",k))
                assert(L.anchor(s,k,W)==site)
                local path=G.paths.plan(s,W.center,k)
                if path then roads=roads+1 end
            end
        end
    end
end
print(count.." maps",near.."/"..(count*6).." types on near bank",roads.."/"..n.." accessible sites")
assert(roads==n)
