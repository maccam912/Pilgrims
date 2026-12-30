-- Each trade helps the other two in its row. A second copy of the
-- same trade cannot stand in for the missing one.
local N={radius=3,work=6,fuel=5,homes={cabin=true,house=true,rowhouse=true},partners={}}
local function group(a,b,c)
    N.partners[a]={b,c}
    N.partners[b]={a,c}
    N.partners[c]={a,b}
end
group("forester","cutter","sawyer")
group("fish","smoke","hunt")
group("field","mill","bakery")
group("fold","weave","tailor")
group("hives","brewery","tavern")
group("mine","kiln","smith")
group("healer","clinic","apothecary")
group("claypit","brickworks","pottery")
group("saltpan","cooper","preserve")
group("steelworks","gearworks","cartwright")
group("papermill","inkshop","binder")
group("glassworks","optic","lanternwright")
group("school","college","surveyor")

-- Index the ground around each building once per layout change. A preview
-- can include construction sites without granting their benefits early.
function N.index(s,W)
    local m=s.map
    m.nearby={};m.planned={}
    for _,b in ipairs(s.buildings) do
        local kind=N.homes[b.type] and "home" or b.type
        if kind=="home" or N.partners[kind] then
            local bank=m.tiles[b.k].far
            local index=b.done and m.nearby or m.planned
            W.near(s,b.k,N.radius,function(t,d)
                if d>0 and not t.wet and t.far==bank then
                    local row=index[t.k]
                    if not row then row={};index[t.k]=row end
                    row[kind]=(row[kind] or 0)+1
                end
            end)
        end
    end
end

local empty={}
-- Return the percentage, and which trades contribute to it.
function N.bonus(s,id,k,preview)
    local near=s.map.nearby[k] or empty
    local sites=preview and s.map.planned[k] or empty
    if N.homes[id] then
        local homes=(near.home or 0)+(sites.home or 0)
        return N.fuel*math.min(2,homes),homes
    end
    local pair=N.partners[id]
    if not pair then return 0 end
    local first=near[pair[1]] or sites[pair[1]]
    local second=near[pair[2]] or sites[pair[2]]
    return (first and N.work or 0)+(second and N.work or 0),first,second
end
function N.speed(s,b)
    if not b.done or not N.partners[b.type] then return 1 end
    return 1+N.bonus(s,b.type,b.k)*.01
end
return N
