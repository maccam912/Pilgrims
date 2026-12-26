-- Keep one crown on a cluster, leaving low wooded ledges around the edge.
-- No generator changes. A pass can be cut without moving a nearby summit.
local W=require("sim.world")
local floor=math.floor
local function rank(s,t)
    if t.prominence then return t.prominence end
    local base=t.flavor*.83
    local count=0
    W.near(s,t.k,2,function(q,d)
        if d>0 and q.base=="ridge" then
            base=base+(d==1 and 1 or d==2 and .71 or .41)
            if d<=2 then count=count+1 end
        end
    end)
    t.prominence=base;t.adjacent=count
    return base
end
local function profile(s,t)
    local value=rank(s,t)
    local n=t.adjacent
    local crown=n>=5
    if crown then
        W.near(s,t.k,3,function(q,d)
            if d>0 and q.base=="ridge" and rank(s,q)>value then crown=false end
        end)
    end
    local v=(t.x+2*t.y+s.seed+floor(t.x/5)+floor(t.y/3))
    local noise=W.noise(s.seed,t.x,t.y,339)
    local idx,size
    if crown then
        idx=floor(noise*3)
        size=1.68+t.alt*.125
    elseif n>=6 or n==5 and t.flavor>.665 then
        idx=(n>=7 and v%5==0) and 3 or 4+v%3
        size=.82+n*.049+t.flavor*.175
    else
        idx=7+v%4
        size=.847+n*.059+noise*.145
    end
    t.ridge=idx==0 and "ridge" or "ridge"..idx
    t.height=size
end
return function(s,t)
    if not t.ridge then profile(s,t) end
    local h=t.height
    -- Leave a notch in the skyline for the flag on the next landing.
    local k=t.k
    if s.roads[k-1] or s.roads[k-W.N] or s.roads[k-W.N-1] then
        h=h*.71
    end
    return t.ridge,h
end
