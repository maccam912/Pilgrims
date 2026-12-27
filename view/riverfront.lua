-- Visual state only. Paused time, reduced motion and a closed workshop
-- leave the machinery where it stopped, even at maximum game speed.
local M={}
local min,max=math.min,math.max
local frames={mill=12,sawyer=8}
function M.frame(s,b,time)
    local m=s.map
    m.mills=m.mills or {}
    local wheel=m.mills[b.k]
    local count=frames[b.type]
    if not wheel or wheel.building~=b then
        wheel={building=b,last=time,phase=0}
        m.mills[b.k]=wheel
    end
    if b.staff>0 and not b.wait then
        local rate=10+m.tiles[b.k].flavor
        wheel.phase=(wheel.phase+rate*max(0,min(.15,time-wheel.last)))%count
    end
    wheel.last=time
    local frame=math.floor(wheel.phase)
    if frame==0 then return b.type end
    return string.format("%s%02d",b.type,frame)
end

function M.jetty(s,t,snow)
    local dir=t.far and -1 or 1
    -- A landing shares the bridge apron. Don't build over a neighbour
    -- where the outside edge of a bend allows a second dry bank tile.
    local nextTile=s.map.tiles[t.k+dir]
    if not nextTile.wet or s.map.build[nextTile.k] then return end
    local id,length
    if t.shore<.43 then id,length="jettyshort",6
    elseif t.shore<.71 then id,length="jetty",10
    else id,length="jettylong",15 end
    local offset=dir*(.35+length*.38/12)
    return snow and id.."_snow" or id,offset
end
return M
