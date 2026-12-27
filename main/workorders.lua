local G=require("sim.game")
local D,C,O=G.data,G.core,G.workorders
local M={}
local function amount(s,id)
    local promise=s.promise
    if promise then
        local story=G.keepsakes.story(s,promise.skill,promise.path)
        local _,n=G.keepsakes.progress(s)
        if story.good==id and n<story.need then return story.need-n end
    end
    local n=s.chapterwork.stage+1
    if n<=6 then
        for _,g in ipairs(G.projects.conditions(s,n)) do
            if g.kind=="make" and g.key==id and not g.ok then return g.need-g.n end
        end
    end
    local q=s.almanac.front
    if q and q.plan==2 and q.good==id and q.amount>q.packed then return q.amount-q.packed end
    return 3*(G.supply.details(s,id).output or 10)
end
function M.act(a,action,value,suggested)
    local s=a.s
    if action=="guild" then
        local id=s.workorder and s.workorder.id or value
        -- Returning from a material's spread should resume the same estimate
        -- instead of growing an endless stack of estimates for that order.
        for i=#a.stack,1,-1 do
            local old=a.stack[i]
            if old.page=="guild" and old.item==id then
                while #a.stack>=i do a:back() end
                return
            end
        end
        a:open("guild")
        a.item=id;a.topic=s.workorder and s.workorder.amount or C.clamp(suggested or amount(s,id),1,O.max)
    elseif action=="guild_amount" then
        a.topic=C.clamp(a.topic+tonumber(value),1,O.max);a.index=1
    elseif action=="hire_guild" then
        local id,n=a.item,a.topic
        local ok,why=O.valid(s,id,n)
        if not ok then return a:toast(why,true) end
        local fee=O.price(id,n)
        a:ask("Issue a guild order?", D.item[id].name.."  ×  "..n..
            ". Prioritise this supply chain for up to a year. The guild raises automatic targets. Leave room in storage for each batch.", "Pay "..fee.." silver","coin",function()
            a:back()
            if a:result(O.start(s,id,n)) then a:changed();a.index=1 end
        end)
        a.confirm.positive=true
    elseif action=="stop_guild" then
        a:ask("End this order?", "Workshops will return to normal. You keep the goods already made. The guild keeps the fee.", "End order","cart",function()
            a:back()
            if a:result(O.cancel(s)) then a:changed();a:back() end
        end)
    end
end
return M
