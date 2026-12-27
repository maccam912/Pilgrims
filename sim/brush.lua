-- A stroke is only a preview until release. Pinching to zoom or receiving
-- a council decision can discard it without changing a single tile.
local W=require("sim.world")
local C=require("sim.core")
local E=require("sim.work")
local B={}

-- Start over a marked tile to erase. Cross only the sampled tiles, without
-- the corner connections used for roads. Revisiting a tile never toggles it.
function B.gather(s,t,k)
    local order=s.map.queue[k]
    if not t then t={mark=not order,cells={},tiles={},count=0} end
    if t.cells[k]~=nil or t.mark==(order~=nil) then return t end
    local ok,why=E.can_mark(s,k,t.mark,t.cells)
    if ok then
        t.cells[k]=t.mark and 1 or -1
        t.count=t.count+1
        t.tiles[t.count]={k=k,kind=s.map.tiles[k].kind,order=order,pave=order and order.pave}
    elseif why then
        t.cells[k]=0
        t.reason=t.reason or why
    end
    return t
end

function B.apply_gather(s,t)
    local count,reason=0,t.reason
    -- The clock can run under the brush. Only confirm the exact resources
    -- and orders previewed, in swipe order so the last outcrop stays put.
    for _,cell in ipairs(t.tiles) do
        local k=cell.k
        local order=s.map.queue[k]
        if s.map.tiles[k].kind==cell.kind and order==cell.order and (not order or order.pave==cell.pave) then
            local ok,why=E.mark(s,k,t.mark)
            if ok then count=count+1 else reason=reason or why end
        else
            reason=reason or "Work changed while brushing"
        end
    end
    if count==0 then return false,reason or "Brush a tree, rock or ruin" end
    local note=C.units(count,"tile")..(t.mark and " marked" or " unmarked")
    if reason then note=note.."  ·  "..reason end
    return true,note
end

local function add(s,t,k)
    if t.cells[k]~=nil then return end
    local ok,why=W.allowed(s,"road",k)
    if not ok then
        t.blocked=t.blocked+1
        t.cells[k]=0
        t.reason=t.reason or why
    elseif t.lay~=not not s.roads[k] then
        t.cells[k]=t.lay and 1 or -1
        t.count=t.count+1
    end
end

-- A swipe through a diamond's corner skips both cardinal neighbours.
-- Prefer an existing connection. Break ties the same way in reverse.
local function corner(s,t,prev,k)
    if not W.allowed(s,"road",prev) or not W.allowed(s,"road",k) then return end
    if not t.lay and not (s.roads[k] and s.roads[prev]) then return end
    local x,y=W.xy(prev)
    local xx,yy=W.xy(k)
    if math.abs(x-xx)~=1 or math.abs(y-yy)~=1 then return end
    local a,b=W.key(x,yy),W.key(xx,y)
    if a>b then a,b=b,a end
    if s.roads[a] or t.cells[a]==1 then add(s,t,a)
    elseif s.roads[b] or t.cells[b]==1 then add(s,t,b)
    elseif t.lay then
        if W.allowed(s,"road",a) then add(s,t,a)
        elseif W.allowed(s,"road",b) then add(s,t,b)
        else t.blocked=t.blocked+1 end
    end
end
function B.visit(s,t,k)
    if not t then t={lay=not s.roads[k],cells={},count=0,blocked=0} end
    local prev=t.last
    if prev~=k then
        local delta=prev and math.abs(prev-k)
        if delta==W.N-1 or delta==W.N+1 then corner(s,t,prev,k) end
        add(s,t,k)
        t.last=k
    end
    return t
end
function B.apply(s,t)
    local stroke={lay=t.lay,tiles={}}
    local count=0
    for k,change in pairs(t.cells) do
        if change~=0 and t.lay~=not not s.roads[k] and W.allowed(s,"road",k) then
            stroke.tiles[k]={track=s.tracks[k],survey=s.lastPath and s.lastPath[k],formed=W.formed(s,k)}
            if s.lastPath then s.lastPath[k]=nil end
            W.set_road(s,k,t.lay)
            count=count+1
        end
    end
    if count==0 then return false,t.reason or "No path changes" end
    W.index(s);s.reassign=true
    local label=C.units(count,"path tile")..(t.lay and " laid" or " lifted")
    if t.blocked>0 or count<t.count then label=label.."  ·  Obstructions skipped" end
    return true,label,stroke
end
function B.undo(s,stroke)
    -- Time may have passed between strokes. Never disturb a new order,
    -- building or sapling, or pave over a source of materials.
    for k in pairs(stroke.tiles) do
        local t=s.map.tiles[k]
        if stroke.lay~=not not s.roads[k] or s.map.build[k] or s.map.queue[k]
                or t.kind and t.kind~="ridge" then return false,"Land changed since this stroke" end
    end
    for k,v in pairs(stroke.tiles) do
        W.set_road(s,k,not stroke.lay,v.formed)
        s.tracks[k]=v.track
        if s.lastPath then s.lastPath[k]=v.survey end
    end
    W.index(s);s.reassign=true
    return true,"Last stroke undone"
end
return B
