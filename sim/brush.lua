-- A stroke is only a preview until release. Pinching to zoom or receiving
-- a council decision can discard it without changing a single tile.
local C=require("sim.core")
local E=require("sim.work")
local B={}

-- Start over a marked tile to erase. Cross only sampled tiles.
-- Revisiting a tile never toggles it.
function B.gather(s,t,k)
    local order=s.map.queue[k]
    if not t then t={mark=not order,cells={},tiles={},count=0} end
    if t.cells[k]~=nil or t.mark==(order~=nil) then return t end
    local ok,why=E.can_mark(s,k,t.mark,t.cells)
    if ok then
        t.cells[k]=t.mark and 1 or -1
        t.count=t.count+1
        t.tiles[t.count]={k=k,kind=s.map.tiles[k].kind,order=order}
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
        if s.map.tiles[k].kind==cell.kind and order==cell.order then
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

return B
