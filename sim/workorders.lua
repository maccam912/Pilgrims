-- A single paid order in each town. Work and deliveries remain physical.
-- Only the request itself is saved. Each shift replans the outstanding batches.
local C=require("sim.core")
local D=require("sim.data")
local Q=require("sim.supply")
local W=require("sim.world")
local O={term=D.year_length,max=999}
local floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
function O.price(id,n) return 8+ceil(n*D.item[id].price*.065) end
O.buffer=C.work_reserve
local function path(s,id,book,list)
    if book[id] then return end
    local route,b=Q.select(s,id)
    local active=b and Q.matches(b,route) and b.want>0
    local r=Q.recipe(s,b or {type=route.kind},route.number)
    local row={id=id,route=route,site=b,enabled=active or false,recipe=r,need=0}
    book[id]=row
    if r then
        for _,k in ipairs(D.stock_order) do
            if r.need[k] then path(s,k,book,list) end
        end
    end
    list[#list+1]=row
end
-- Traverse consumers before producers. For example a boat's planks and
-- charcoal may both draw from the same log store. Combine demands first, use
-- available materials once, then round the remaining production to batches.
function O.plan(s,id,n)
    local p={rows={},book={},hold={},targets={},posts={},actors={}}
    local list={}
    path(s,id,p.book,list)
    p.book[id].need=n
    p.book[id].requested=true
    for i=#list,1,-1 do
        local row=list[i]
        local item=row.id
        if row.need>0 then
            local stock=s.stock[item]
            local keep=O.buffer(s,item)
            local in_cart=s.map.cargo[item] or 0
            local free=max(0,stock+in_cart-keep)
            row.have=item==id and in_cart or floor(free+.000001)
            row.short=max(0,ceil(row.need-row.have-.000001))
            row.keep=keep
            row.cargo=in_cart
            p.rows[#p.rows+1]=row
            if row.short>0 then
                local active=row.requested and row.enabled
                local r=row.recipe
                if r then
                    row.lots=ceil(row.short/r.out[item])
                    for k,num in pairs(r.need) do
                        local part=p.book[k]
                        part.need=part.need+row.lots*num
                        if active then
                            part.requested=true
                            -- Only the next batch of each link holds inputs
                            -- against competing, unstarred workshop recipes.
                            p.hold[k]=(p.hold[k] or 0)+num
                        end
                    end
                end
                if active then
                    local b=row.site
                    p.posts[#p.posts+1]=b
                    p.actors[b.k]=true
                    if item==id then
                        p.targets[item]=ceil(stock+in_cart)+row.short
                    else
                        p.targets[item]=keep+row.need
                    end
                end
            end
        end
    end
    return p
end
-- A spent site alone does not rule out a delivery. Builders can still
-- gather marked rocks, and loads already on the road count on arrival.
function O.outcrops(s,b)
    if not b or (b.type~="mine" and b.type~="quarry") then return end
    if W.survey(s,b.k,b.type)==0 then return W.deposit(s,b.type) end
end
function O.valid(s,id,n)
    if s.workorder then return false,"A guild order is already open" end
    if not Q.sources[id] or type(n)~="number" or n~=floor(n) or n<1 or n>O.max then return false,"Choose an amount from 1 to "..O.max end
    if not s.tech.guilds then return false,"Learn Trade guilds" end
    local r,b=Q.select(s,id)
    if not b then return false,"Build "..D.building[r.kind].name:lower() end
    if not Q.matches(b,r) then return false,"Set a recipe for "..D.item[id].name:lower() end
    if b.want==0 then return false,"Assign a worker" end
    -- Only the requested good must be made here. A smith can use imports.
    local rocks=O.outcrops(s,b)
    if rocks=="exhausted" and (s.map.cargo[id] or 0)<n then
        return false,id=="ore" and "No iron deposits" or "No stone deposits",rocks
    end
    if O.price(id,n)>s.stock.coin then return false,"Need "..O.price(id,n).." silver",rocks end
    return true,nil,rocks
end
function O.start(s,id,n)
    local ok,why=O.valid(s,id,n)
    if not ok then return false,why end
    local price=O.price(id,n)
    C.adjust(s,"coin",-price,"guild")
    s.workorder={id=id,amount=n,done=0,began=s.day,finish=s.day+O.term,price=price}
    C.log(s,"The guild will prioritise "..C.amount(id,n).." for "..price.." silver.",id)
    s.reassign=true
    return true,"Guild order started"
end
local function close(s,result)
    local q=s.workorder
    local title=D.item[q.id].name
    local label=result=="filled" and "delivered" or result
    local message=title.." order "..label.."  ·  "..q.done.." / "..q.amount
    C.log(s,message,q.id)
    if result~="cancelled" then C.announce(s,message,q.id) end
    q.result=result;q.closed=s.day;q.shift=nil
    s.lastorder=q;s.workorder=nil
    s.map.workorder=nil;s.reassign=true
    return true,message
end
function O.cancel(s)
    if not s.workorder then return false,"No order in progress" end
    return close(s,"cancelled")
end
function O.prepare(s,resume)
    local q=s.workorder
    s.map.workorder=nil
    if not q then return end
    if s.day>=q.finish then close(s,"expired");return end
    local plan=O.plan(s,q.id,q.amount-q.done)
    -- Production uses the limits set when workers took their posts.
    -- Goods may have moved in the meantime. Never save building references.
    if resume and q.shift then
        plan.actors,plan.hold,plan.targets=q.shift.actors,q.shift.hold,q.shift.targets
    else
        q.shift={actors=plan.actors,hold=plan.hold,targets=plan.targets}
    end
    s.map.workorder=plan
    return plan
end
function O.collect(s,load)
    local q=s.workorder
    if not q then return end
    if s.day>=q.finish then close(s,"expired");return end
    -- Imports, gifts and unsent stock never enter this function.
    if load[q.id] then
        q.done=min(q.amount,q.done+load[q.id])
        if q.done>=q.amount then close(s,"filled") else s.reassign=true end
    end
end
function O.blocks(s,b,recipe)
    local plan=s.map.workorder
    if not plan or b.priority or plan.actors[b.k] then return end
    for k,num in pairs(recipe.need) do
        if plan.hold[k] and s.stock[k]-num<O.buffer(s,k)+plan.hold[k] then
            return D.item[k].name.." for guild"
        end
    end
end
return O
