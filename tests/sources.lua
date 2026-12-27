-- Optional replay for a complete network. At each dawn, compare the supply
-- book's default source with the staffed alternatives in that same town.
local G=require("sim.game")
local E,Q,D,C=G.work,G.supply,G.data,G.core
local P=require("tests.play")
local s=require("tests.import")(assert(arg[1],"Supply a thirteen-town campaign"))
local function decline(_,choice) if choice then return 0 end end
local function alternative(id)
    -- A fold with a full pantry may be working for wool alone.
    if D.item[id].rot and C.food(s)>=C.foodcap(s) then return end
    for _,row in ipairs(Q.sources[id]) do
        for _,b in ipairs(s.map.bytype[row.kind] or {}) do
            if Q.matches(b,row) and b.staff>0 and not E.block(s,b,id) then return b end
        end
    end
end
local checked,missed,reasons=0,0,{}
for i=1,13 do
    if s.event then assert(G.story.choose(s,0)) end
    if i~=s.province then assert(G.realm.visit(s,i)) end
    for _=1,D.year_length do
        for _,id in ipairs(D.stock_order) do
            local r,b=Q.select(s,id)
            if b and Q.matches(b,r) and b.want>0 then
                checked=checked+1
                local why=E.block(s,b,id)
                local other=why and alternative(id)
                if other then
                    local key=id.." · "..b.type.." · "..why.." instead of "..other.type
                    reasons[key]=(reasons[key] or 0)+1
                    missed=missed+1
                end
            end
        end
        P.run(s,1,decline)
        assert(not s.over)
    end
end
for k,v in pairs(reasons) do print(k,v) end
print(checked,"active source selections",missed,"blocked with staffed alternatives")
assert(missed==0)
