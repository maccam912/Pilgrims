local G=require("sim.game")
local B=require("view.widgets")
local D,C,E,Q,O=G.data,G.core,G.work,G.supply,G.workorders
local M={}
local floor,min,max=math.floor,math.min,math.max
local function order_status(s,id,p)
    local text,ok=Q.status(s,id,E)
    if text=="Stock target met" then
        if s.limits[id] then return "Manual target met" end
        if D.item[id].rot and C.food(s)>=C.foodcap(s) then return "Food storage full" end
        if s.stock[id]+(s.map.cargo[id] or 0)>=C.limit(s,id)-.01 then return "Storage full" end
        if p.targets[id] and p.targets[id]>C.target(s,id) then return "Order raises the target",true end
    end
    return text,ok
end
local function adjust(a,x,y,width)
    local u=a.ui
    local step=(width-99)/6
    for i,n in ipairs({-100,-10,-1,1,10,100}) do
        local px=x+step*(i-.5)+(i>3 and 99 or 0)
        B.button(a,"guild_amount:"..n,px,y,step-3,59,n>0 and "+"..n or tostring(n))
    end
    u:text(a.topic,x+width/2,y,31,B.text,"bold",nil,90)
end
local function materials(a,p,l,y,w,rocks)
    local u,s=a.ui,a.s
    local mid=l+w/2
    if #p.rows==1 then
        local row=p.rows[1]
        local kind=row.route.kind
        u:text("Source",mid,y+124,30,B.light,"serif")
        B.line(u,mid,y+159,w)
        u:figure(B.source(kind,row.id),mid,y+298,212)
        local desc=D.building[kind].desc
        if rocks=="exhausted" then desc="Trade for workshop supplies. Purchases cannot fill this guild order." end
        u:wrap(desc,mid,y+447,w-68,23,B.text,"regular","center",4,29)
        if rocks=="exhausted" then
            B.button(a,"trade",mid,y+597,w*.72,66,"Trade","coin")
        elseif kind=="field" or kind=="orchard" then
            B.button(a,"farms",mid,y+597,w*.72,66,"Farm book","field","green")
        else
            B.button(a,"browse:"..kind,mid,y+597,w*.72,66,D.building[kind].name,"tool_build")
        end
        return
    end
    u:text("Materials",l+7,y+124,30,B.light,"serif","left")
    u:text("Need",l+w-182,y+124,20,B.sub,"bold")
    u:text("Free",l+w-109,y+124,20,B.sub,"bold")
    u:text("Short",l+w-34,y+124,20,B.sub,"bold")
    B.line(u,mid,y+159,w)
    local from,to=B.pages(a,#p.rows-1,5,mid,y+607,296)
    for i=from,to do
        local r=p.rows[i+1]
        local name=D.item[r.id].name
        local key="supply:"..r.id
        local yy=y+206+(i-from)*78
        local ready=r.short==0
        local state,ok
        if ready then state=r.cargo>0 and "Including deliveries" or "In store";ok=true
        else state,ok=order_status(s,r.id,p) end
        u:rect(mid,yy,w,73,B.down(a,key) and B.mid or i%2==1 and B.base or B.ink,1,7)
        u:icon(r.id,l+36,yy,51)
        u:text(name,l+71,yy-13,22,B.text,"bold","left",w-307)
        u:text(state,l+71,yy+16,18,ok and B.green or B.red,"regular","left",w-296)
        for j,n in ipairs({r.need,r.have,r.short}) do
            u:text(n,l+w-182+(j-1)*74,yy,21,j<3 and B.sub or ready and B.green or B.red,"bold",nil,68)
        end
        u:hit(key,mid,yy,w,75)
    end
    if #p.rows<=6 then
        u:wrap("Estimates use current recipes, reserves and goods on the way. Tap a material to trace its supply.",mid,y+589,w-32,20,B.sub,"regular","center",3,24)
    end
end
function M.guild(a)
    local u,s,id=a.ui,a.s,a.item
    local q=s.workorder
    if q then id=q.id end
    local n=q and q.amount-q.done or a.topic
    local p=O.plan(s,id,n)
    local x,y,w,h,cx=B.start(a,"Guild order",1134,676,"cart",floor(s.stock.coin).." SILVER")
    local l=x+31
    local width=(w-100)*.5
    local mid=l+width*.5
    u:rect(cx,y+h*.552,2,h-128,B.edge,.84)
    u:icon(id,l+61,y+160,109)
    u:text(D.item[id].name,l+138,y+132,32,B.light,"serif","left",width-148)
    local row=p.rows[1]
    local source=D.building[row.route.kind].name
    local line=source..(row.lots and "    ·    "..C.units(row.lots,"batch","batches") or "")
    u:text(line,l+138,y+177,20,B.sub,"bold","left",width-142)
    if q then
        u:text(q.done.." / "..q.amount.." delivered",l+8,y+257,24,B.text,"bold","left",width*.63)
        u:text(C.units(q.finish-s.day,"day").." left",l+width-9,y+257,22,B.gold,"bold","right",width*.34)
        B.progress(u,mid,y+297,width-15,17,q.done/q.amount,B.green)
    else
        u:text("Quantity",l+7,y+233,20,B.sub,"bold","left")
        u:text("Fee    "..O.price(id,n).." silver",l+width-7,y+233,21,B.gold,"bold","right")
        adjust(a,l,y+288,width)
    end
    local can,why,rocks
    if q then rocks=O.outcrops(s,row.site)
    else can,why,rocks=O.valid(s,id,n) end
    local status,ok=order_status(s,id,p)
    if row.cargo>=n then status="On the way";ok=true
    elseif rocks then status,ok="Site exhausted",false end
    u:text(status,mid,y+361,25,ok and B.green or B.red,"bold",nil,width-25)
    B.line(u,mid,y+395,width)
    local note=q and "The guild holds the next batch of materials and gives crews priority after starred work and builders. Your targets and reserves still apply."
        or "Prioritise local deliveries for up to one year. Starred jobs and builders come first. Check your reserves, manual limits and storage before paying."
    if rocks and row.cargo>=n then
        note=q and "Workers already carry enough to fill this order. The guild will count the goods on delivery."
            or "Workers already carry enough to fill this order. They will deliver the goods without a guild fee."
    elseif rocks=="exhausted" then
        local mineral=id=="ore" and "iron" or "stone"
        note="No "..mineral.." outcrops remain in this valley. Only new local deliveries count."
        if row.cargo>0 then note=note.." Workers have "..row.cargo.." on the way." end
    elseif rocks=="bridge" then
        note="The remaining outcrops are across the river. Finish a bridge, then build a new site or mark rocks for gathering."
    elseif rocks=="marked" then
        note="The remaining outcrops are marked for work. Gathered ore and stone count on delivery. Cancel a mark to keep an outcrop for a new site."
    elseif rocks=="open" then
        note="Build beside another outcrop or mark rocks for gathering. Only local deliveries count."
    end
    u:wrap(note,l+5,y+435,width-10,21,B.text,"regular","left",5,26)
    local by=y+h-68
    B.button(a,"supply:"..id,l+width*.225,by,width*.435,68,"Supply",id)
    local right=l+width*.731
    local ww=width*.53
    if q then B.button(a,"stop_guild",right,by,ww,68,"End order",nil,"red")
    elseif not s.tech.guilds then B.button(a,"examine:guilds",right,by,ww,68,"Trade guilds","book","green")
    else
        B.button(a,"hire_guild",right,by,ww,68,can and "Issue order" or why,can and "scroll" or nil,can and "gold" or "muted")
    end
    materials(a,p,cx+19,y,width,rocks)
    B.done(a)
end
return M
