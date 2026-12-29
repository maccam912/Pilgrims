-- Foot traffic belongs to an undirected edge. Two neighbouring tiles may be
-- busy without anyone ever crossing between them. Keep the strongest imprint
-- on each patch of ground for planting, the Path book and the valley map.
local P={}
local abs,min,max=math.abs,math.min,math.max

function P.init(W)
    local N=W.N
    local directions={1,-1,N,-N,N+1,N-1,1-N,-1-N}
    W.directions=directions
    local offsets={1,N,N+1,N-1}
    local index={[1]=0,[N]=1,[N+1]=2,[N-1]=3}
    -- Four positive directions per tile, including both diagonal slopes.
    local function edge(a,b)
        if a>b then a,b=b,a end
        return 4*a+index[b-a]
    end
    local function endpoints(e)
        local i=e%4
        local k=(e-i)/4
        return k,k+offsets[i+1]
    end

    local function open(m,k)
        local t=m.tiles[k]
        return t and not t.wet and not t.kind and not t.site and not m.build[k] and not m.queue[k]
    end
    function W.can_wear(s,k)
        local t=s.map.tiles[k]
        return open(s.map,k) and abs(t.x)<W.R and abs(t.y)<W.R and (not t.far or s.map.far)
    end
    -- Every plot has a narrow walkable edge, even during construction.
    function W.walkable(m,k)
        local t=m.tiles[k]
        return t and abs(t.x)<W.R and abs(t.y)<W.R and (not t.wet or m.bridges[k])
    end
    -- Open both sides of the corner, even for a diagonal into a door.
    -- A deck can only be entered and left at its two landings.
    function W.can_step(m,a,b)
        if not W.walkable(m,a) or not W.walkable(m,b) then return false end
        local d=b-a
        if abs(d)==1 then return true end
        if abs(d)==N then return not W.railing(m,a,b) end
        if abs(d)~=N-1 and abs(d)~=N+1 then return false end
        local u,t=m.tiles[a],m.tiles[b]
        if u.wet or t.wet or u.kind or t.kind or u.site or t.site then return false end
        local side=d>0 and N or -N
        return open(m,a+side) and open(m,b-side)
    end

    W.path_marks=160
    W.faint_marks=24
    W.full_marks=240
    function W.bonus(s,n) return (s.tech.roads and .60 or .45)*min(n/W.full_marks,1) end
    function W.road_cost(s) return 1/(1+W.bonus(s,W.full_marks)) end
    function W.formed(s,k)
        local value=s.roads[k]
        return type(value)=="number" and value or nil
    end
    local function markable(s,a,b)
        local m=s.map
        local left,right=open(m,a),open(m,b)
        return (left and (right or m.build[b]) or right and m.build[a]) and W.can_step(m,a,b)
    end
    function W.tread(s,a,b,stroll)
        if not markable(s,a,b) then return end
        local key=edge(a,b)
        local n=s.traffic[key] or 0
        if n>=W.full_marks then return end
        n=min(W.full_marks,n+(stroll and 1 or s.tech.roads and 12 or 8))
        s.traffic[key]=n
        if not s.map.build[a] then s.tracks[a]=max(n,s.tracks[a] or 0) end
        if not s.map.build[b] then s.tracks[b]=max(n,s.tracks[b] or 0) end
        local changes=s.map.terrainChanges
        changes[#changes+1]=a
    end
    local function wear(s,a,b) return s.traffic[edge(a,b)] or 0 end
    W.wear=wear

    -- Leave the weakest side of a one-tile loop unjoined. Break equal
    -- strengths by the same edge number from either direction. This affects
    -- the ink only, never the traveller's choice of route.
    local function weakest(s,a,b,side,n)
        local c,d=a+side,b+side
        local rank=edge(a,b)
        local function stronger(x,y)
            local v=wear(s,x,y)
            return v>n or v==n and edge(x,y)<rank
        end
        return stronger(a,c) and stronger(b,d) and stronger(c,d)
    end
    function W.link(s,a,b)
        local n=wear(s,a,b)
        if n<W.faint_marks then return 0 end
        local d=abs(b-a)
        local side=d==1 and N or d==N and 1 or d==N+1 and N-1 or N+1
        if weakest(s,a,b,side,n) or weakest(s,a,b,-side,n) then return 0 end
        return n
    end

    -- Old journals stored permanent tiles and a negative "keep clear" flag.
    -- Seed only their cardinal joins. Both old and new lanes now grow over.
    function W.restore_traffic(s)
        if not s.pathHistory then
            s.pathHistory={}
            for k in pairs(s.roads) do s.pathHistory[k]=true end
        end
        if s.traffic then return end
        s.traffic={}
        s.lastPath,s.lastTracks=nil,nil
        for i=#s.orders,1,-1 do
            local order=s.orders[i]
            if order.kind=="ridge" then
                table.remove(s.orders,i)
                s.stock.tools=s.stock.tools+1
                s.reassign=true
            else order.pave=nil end
        end
        for k,n in pairs(s.tracks) do
            if n<=0 then s.tracks[k]=nil
            else s.tracks[k]=min(W.path_marks-1,n) end
        end
        for k in pairs(s.roads) do
            if W.can_wear(s,k) then s.tracks[k]=W.full_marks
            else s.roads[k]=nil end
        end
        for k,n in pairs(s.tracks) do
            for i=1,4 do
                local q=k+directions[i]
                local v=s.tracks[q] or s.map.build[q] and n
                if v and markable(s,k,q) then s.traffic[edge(k,q)]=min(n,v) end
            end
        end
    end
    -- A tile loses its old speed and date if its last busy link is severed.
    local function refresh(s,k)
        local n=0
        if W.can_wear(s,k) then
            for _,d in ipairs(directions) do n=max(n,wear(s,k,k+d)) end
        end
        s.tracks[k]=n>0 and n or nil
        if n<W.path_marks then s.roads[k]=nil end
    end
    function W.prune_traffic(s)
        for key in pairs(s.traffic) do
            local a,b=endpoints(key)
            if not markable(s,a,b) then
                s.traffic[key]=nil
                refresh(s,a);refresh(s,b)
            end
        end
    end
    -- Construction can close a diagonal even when it covers neither end.
    function W.clear_traffic(s,k)
        s.tracks[k],s.roads[k]=nil,nil
        local function remove(a,b)
            local key=edge(a,b)
            if s.traffic[key] then
                s.traffic[key]=nil
                if a~=k then refresh(s,a) end
                refresh(s,b)
            end
        end
        for _,d in ipairs(directions) do remove(k,k+d) end
        for _,dx in ipairs({-1,1}) do
            remove(k+dx,k+N)
            remove(k+dx,k-N)
        end
    end
    function W.paths_at_dawn(s)
        local first,changed
        local function fade(n) return n>2 and n-2 or nil end
        for key,n in pairs(s.traffic) do s.traffic[key]=fade(n) end
        for k,n in pairs(s.tracks) do
            n=W.can_wear(s,k) and fade(n) or nil
            s.tracks[k]=n
            if n and n>=W.path_marks then
                if not s.roads[k] then
                    s.roads[k]=s.day
                    s.pathHistory[k]=true
                    if not first or k<first then first=k end
                end
            elseif s.roads[k] then
                s.roads[k]=nil
                changed=true
            end
        end
        if first or changed then s.map.revision=s.map.revision+1 end
        W.reset_paths(s)
        return first
    end
end
return P
