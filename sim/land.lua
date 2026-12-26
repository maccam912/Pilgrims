-- Distinct bands of land and discoverable natural sites beyond the town green.
-- Site positions are a property of the seed. Building and removing a works leaves
-- the underlying spring / vein intact.
local L={}
local Regions=require("sim.regions")
local abs,min,max,sin,cos,floor=math.abs,math.min,math.max,math.sin,math.cos,math.floor
L.types={"claybank","brine","coppervein","crystal","crocus","hotspring"}
L.sites={
    claybank={name="Potter’s bank",short="Clay",icon="clay",works="claypit",range=7,col="CE6F4A",
        text="Soft red clay lies close to the surface. A clay pit here feeds both potters and brickmakers."},
    brine={name="Salt seep",short="Salt",icon="salt",works="saltpan",range=10,col="FFFAE4",
        text="Mineral water collects in a shallow pool. Evaporate it in salt pans to help preserve food."},
    coppervein={name="Greenstone vein",short="Copper",icon="copper",works="copperpit",range=14,col="4FE4BD",
        text="Green stains betray native copper in the rock. Dig this vein to supply the town’s metalworkers."},
    crystal={name="Crystal ridge",short="Quartz",icon="quartz",works="crystalpit",range=19,col="7CDBFF",
        text="Pale, glassy crystals grow in the clefts here. Dig quartz to fire a glass furnace."},
    crocus={name="Crocus terrace",short="Crocus",icon="saffron",works="garden",range=23,col="E6A1F9",
        text="Wild autumn crocuses mark a sunny terrace. Cultivate saffron for medicines and export."},
    hotspring={name="Thermal spring",short="Spring",icon="hotspring",works="wintergarden",range=29,col="FFE064",
        text="A warm spring bubbles up through the stone. A glass roof can trap that heat all winter."}
}
function L.profile(s,W)
    local old=(s.terrain_version or 1)<2
    local phase=W.noise(s.seed,4,5,74)
    s.map.sweep=old and 0 or (phase-.5)*.37
    s.map.bend=old and 0 or 1.5+W.noise(s.seed,8,6,41)*3.8
    s.map.shade=old and 0 or s.region
    local spec=Regions.spec(s)
    s.map.sweep=spec.sweep or s.map.sweep
    s.map.bend=spec.bend or s.map.bend
    s.width=spec.width or s.width
    s.map.land=spec
end
function L.habitat(s,t,high,richness)
    local x,y=t.x,t.y
    local v=sin(.156*x+s.phase)+cos(.193*y-s.phase*.53)+.74*sin(.111*x+.259*y)
    local hills=sin(.182*x-.086*y+s.phase)+cos(.101*x+.107*y)
    local land=s.map.land
    local mountain=((s.region==2 and .39 or .15)+(land.mines or 0))*hills
    if s.region==4 then v=v+.98*cos(.204*x-.102*y) end
    high=high+mountain+.29*hills
    local forest=richness*.067+v*.19+(land.trees or 0)
    local fertile=(s.region==3 and .14 or .07)*v-.09*hills
    t.zone=v>1 and 1 or hills>1.1 and 2 or v<-.8 and 3 or 0
    t.fert=floor(max(52,min(149,t.fert*(1+fertile)))+.5)
    return high,forest
end
local function fits(s,t,blocked)
    return t and not t.wet and not blocked[t.k] and not s.map.build[t.k] and t.base~="ruin" and
        abs(t.x)<=60 and abs(t.y)<=60
end
local function choose(s,W,kind,index,dist,side,blocked)
    local best,score=nil,-1e6

    for i=1,136 do
        local angle=W.noise(s.seed,index,i,127)*math.pi*2
        local r=dist+W.noise(s.seed,i,index,143)*6.2
        local x,y=floor(sin(angle)*r+.5),floor(cos(angle)*r+.5)
        local t=s.map.tiles[W.key(x,y)]
        if fits(s,t,blocked) then
            local rank=W.noise(s.seed,index,i,171)
            if t.far==side then rank=rank+12 end
            if t.kind=="ridge" or t.kind=="tree" then rank=rank-.73 end
            if kind=="claybank" then rank=rank+min(4,4.5/(abs(t.shore)+1))
            elseif kind=="brine" and t.bank then rank=rank+1.1
            elseif kind=="crocus" then rank=rank+t.fert*.017 end
            if rank>score then score=rank;best=t end
        end
    end
    return best
end
function L.lay(s,W)
    local m=s.map
    m.lodes={};m.sites={};m.ruins={}
    local blocked={}
    for _,kind in ipairs(L.types) do m.lodes[kind]={} end
    if (s.terrain_version or 1)>=1 then
        -- Choose before applying player changes. Roads, clearing and new buildings
        -- must never re-roll a valley when it is next opened.
        for ring=1,4 do
            for i,kind in ipairs(L.types) do
                local spec=L.sites[kind]

                local radius=ring==1 and spec.range or 11+ring*10+(i%2)*3
                local t=choose(s,W,kind,ring*29+i,radius,ring==1 and i>=3 or ring~=1 and ring%2==0,blocked)
                if t then
                    t.base=nil;t.kind=nil;t.site=kind
                    local list=m.lodes[kind]; list[#list+1]=t.k
                    m.sites[#m.sites+1]=t.k
                    W.near(s,t.k,4,function(q) blocked[q.k]=true end)
                end
            end
        end
        for i=1,8 do
            local t=choose(s,W,"ruin",200+i,16+i*4,i%2==0,blocked)
            if t then
                t.base="ruin";t.kind="ruin"
                W.near(s,t.k,5,function(q) blocked[q.k]=true end)
            end
        end
        local spec=s.map.land
        if spec.site then
            local list=m.lodes[spec.site]
            for i,r in ipairs({10,19,28,39}) do
                local t=choose(s,W,spec.site,310+i,r,i%2==0,blocked)
                if t then
                    t.base=nil;t.kind=nil;t.site=spec.site
                    list[#list+1]=t.k;m.sites[#m.sites+1]=t.k
                    W.near(s,t.k,5,function(q) blocked[q.k]=true end)
                end
            end
        end
    end
end
function L.closest(s,W,kind,from,unbuilt)
    local best,dist=nil,1e9
    for _,k in ipairs(s.map.lodes[kind] or {}) do
        local occupied=s.map.build[k]
        if not (occupied and unbuilt) then
            local v=W.distance(k,from)
            if s.map.tiles[k].far and not s.map.far then v=v+1000 end
            if v<dist then dist=v;best=k end
        end
    end
    return best
end
return L
