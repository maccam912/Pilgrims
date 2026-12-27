local G=require("sim.game")
local S,C,D=G.story,G.core,G.data
local B=require("view.widgets")
local M={}
local floor,ceil=math.floor,math.ceil

local function provision(s,r)
    local stock,touched={},false
    for _,id in ipairs(D.stock_order) do
        if r.cost[id] then
            local left=floor(s.stock[id]-r.cost[id]+1e-6)
            stock[#stock+1]=C.amount(id,left)
            if left<C.work_reserve(s,id) then touched=true end
        end
    end
    if not stock[1] then return end
    return table.concat(stock," · ").." left",touched
end

local function visitors(a,x,y,w)
    local s,u,e=a.s,a.ui,a.s.event
    local n=e.choices[1].guests
    -- No time passes while the council sits. Share the forecast between
    -- frames, but never put hypothetical people in the save.
    if not a.gate or a.gate.event~=e then
        local q={event=e}
        for _,r in ipairs(e.choices) do
            local count=r.guests or 0
            if not q[count] then q[count]=S.gate(s,count,e.pick) end
        end
        a.gate=q
    end
    local step=math.min(204,(w-46)/n)
    for i,p in ipairs(a.gate[n].people) do
        local xx=x+w/2+step*(i-(n+1)*.5)
        if n>1 then
            local selected=(e.pick or 1)==i
            B.card(u,xx,y+163,step-7,144,selected and B.mid or B.base,selected and B.gold or B.edge)
            if selected then u:icon("check",xx+step*.5-25,y+112,25,B.green) end
            u:hit("visitor:"..i,xx,y+163,step-5,144)
        end
        u:icon(G.homes.portrait(s,p),xx,y+134,82)
        u:text(p.name,xx,y+186,22,B.text,"bold",nil,step-14)
        u:text(p.skill.." · "..D.traits[p.trait].name,xx,y+215,19,B.sub,"regular",nil,step-14)
    end
    u:text(n>1 and "Tap a portrait to choose one guest. Compare the town after each decision."
        or "A traveller is looking for a home.",x+w/2,y+252,19,B.sub,"regular",nil,w-50)
    return a.gate
end

local function needs(s,u,q,x,y,w,why)
    local beds=why or C.units(q.beds,"free bed")
    u:text(beds,x,y,23,why and B.red or B.text,"bold",nil,w)
    u:text("Food at today’s rate   "..C.units(floor(q.food),"day"),x,y+34,20,q.food<21 and B.red or B.sub,"regular",nil,w)
    local have=floor(s.stock.firewood)
    local short=ceil(q.fuel-s.stock.firewood-1e-6)
    local fuel=short>0 and "Need "..short.." more fuel for 16 days" or "Fuel for 16 days   "..ceil(q.fuel).." of "..have
    u:text(fuel,x,y+64,20,short>0 and B.red or B.sub,"regular",nil,w)
end

function M.event(a)
    local s,u=a.s,a.ui
    local e=s.event
    if e.almanac then return require("view.almanac").forecast(a) end
    local n=e.choices[1].guests
    local x,y,w,h,cx=B.start(a,e.name,1072,670,e.icon,n and C.units(n,"VISITOR") or "COUNCIL DECISION")
    local forecast
    if n then forecast=visitors(a,x,y,w)
    else
        u:icon(e.icon,x+132,y+166,149)
        u:wrap(e.text,x+243,y+119,w-290,25,B.text,"regular","left",4,31)
    end
    -- A lone caller has just one welcome option.
    local options=n==1 and {1,3} or {1,2,3}
    local step=(w-42)/#options
    local base=y+h-400
    for j,i in ipairs(options) do
        local r=e.choices[i]
        local xx=x+21+step*(j-.5)
        local ok,why=S.permitted(s,r)
        B.card(u,xx,base+151,step-15,302,B.base,ok and B.brass or B.edge,1,13)
        local label=r.label
        if forecast then
            needs(s,u,forecast[r.guests or 0],xx,base+34,step-42,why)
            if r.guests==1 then label="Welcome "..forecast[1].people[1].name:match("^%S+") end
        else
            local left,reserve=provision(s,r)
            if left then
                B.cost(u,r.cost,xx,base+37,step-45,42,s,true)
                u:text(why or left,xx,base+82,22,why and B.red or B.text,"bold",nil,step-41)
                if ok and reserve then u:text("Uses reserved stock",xx,base+110,19,B.red,"bold",nil,step-41) end
            else
                u:text("No cost",xx,base+65,24,B.sub,"bold")
            end
        end
        B.line(u,xx,base+136,step-55)
        local effect,impact=S.effects(s,r)
        u:wrap(effect~="" and effect or "No further gain",xx,base+165,step-41,21,
            not ok and B.dull or impact<0 and B.red or B.green,"bold","center",2,25)
        B.button(a,"choice:"..i,xx,base+250,step-42,66,label,nil,ok and "green" or "muted")
    end
    B.button(a,"choice:0",cx,y+h-48,255,59,"Let it pass",nil,"plain")
    B.done(a)
end
return M
