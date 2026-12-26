local G=require("sim.game")
local D,C,S,O=G.data,G.core,G.story,G.orders
local B=require("view.widgets")
local M={}
local floor,min=math.floor,math.min
local function adjust(a,id,label,x,y,w,amount)
    local u=a.ui
    u:text(label,x,y,21,B.text,"bold","left",w*.32)
    local step=w*.64/6.7
    local center=x+w*.678
    for i,n in ipairs({-100,-10,-1,1,10,100}) do
        local k=(i<=3 and i-4 or i-3)
        local txt=n<0 and tostring(n) or "+"..n
        if a.item=="coin" then n=n*10;txt=n<0 and tostring(n) or "+"..n end
        B.button(a,id..":"..n,center+k*step,y,step-4,60,txt)
    end
    u:text(amount,center,y,23,B.gold,"bold","center",step-3)
end
local function is_sold(s,id)
    for _,k in ipairs(S.wares(s)) do if k==id then return true end end
end
function M.instructions(a)
    local u,s,k,r=a.ui,a.s,a.item,a.rule
    local coin=k=="coin"
    local x,y,w,h,cx=B.start(a,D.item[k].name,1078,673,k,"STOCK INSTRUCTIONS")
    local l=x+43
    local tw=w-86
    local stored=floor(s.stock[k]).." in store"
    if not coin then stored=stored.."    ·    Production target "..C.target(s,k) end
    u:text(stored,l,y+115,22,B.gold,"bold","left",tw*.66)
    B.button(a,"clear_order",x+w-129,y+116,190,54,"Clear all","loop")
    adjust(a,"keep","Reserve",l,y+183,tw,r.keep)
    local info=coin and "Keep this much silver out of automatic purchases and public service budgets." or "Workshops and traders leave this amount alone. People can still eat, heat homes and use essentials."
    u:text(info,l,y+244,20,B.sub,"regular","left",tw)
    B.line(u,cx,y+279,tw)
    if coin then
        u:icon("coin",cx,y+373,122)
        u:wrap("Manual purchases and grants still draw on the full treasury. Open Trade to see each caravan’s orders.",cx,y+475,tw*.72,23,B.paper,"regular","center",3,27)
    elseif not O.open(s) then
        u:icon("scroll",cx,y+366,109)
        u:wrap("Finish your town’s first civic chapter to have passing merchants refill supplies or buy surplus every season.",cx,y+452,tw*.72,23,B.text,"regular","center",3,26)
        B.button(a,"projects",cx,y+546,332,61,"Civic chapters","scroll")
    else
        B.small(u,l,y+320,"STANDING ORDER")
        local st=tw*.551
        B.tabs(a,O.modes,"ordermode",r.mode,l+st*.5+221,y+319,st,61)
        local traded=is_sold(s,k)
        if r.mode==1 then
            u:text("Choose a buying or selling rule for the start of each season.",l,y+397,22,B.sub,"regular","left",tw)
        else
            adjust(a,"threshold",r.mode==2 and "Restock to" or "Sell above",l,y+394,tw,r.line)
        end
        if r.mode~=1 then
            u:text("Per visit",l,y+469,21,B.text,"bold","left",155)
            B.tabs(a,{"5","20","50","Any"},"volume",r.volume,l+317,y+469,346,60)
        end
        if O.requestable[k] then
            B.button(a,"auto_offer",x+w-243,y+465,393,60,r.requests and "Fill requests from surplus" or "Manual requests",r.requests and "check" or "scroll",r.requests and "green" or nil)
        end
        local buy,sell=S.market(s,k)
        local price=traded and "Current prices    ·    Buy "..buy.."    ·    Sell "..sell or "The caravan does not carry this good."
        if r.mode~=1 and r.line>C.target(s,k) then price=price.."    ·    Above production target" end
        u:text(price,l,y+534,20,traded and B.sub or B.gold,"regular","left",tw)
    end
    local ok,reason=O.valid(s,k,r)
    B.button(a,"back",cx-w*.214,y+h-62,w*.374,67,"Cancel","back")
    B.button(a,"save_order",cx+w*.203,y+h-62,w*.417,67,ok and "Save instructions" or reason,"check",ok and "gold" or "muted")
    B.done(a)
end
function M.contracts(a,x,y,w,h,cx)
    local s,u=a.s,a.ui
    local rules=O.active(s)
    local first,last=B.pages(a,#rules,4,cx,y+h-53,237)
    local l=x+35
    local r=x+w-35
    if #rules==0 then
        u:icon("cart",cx,y+236,144)
        u:text("No instructions yet",cx,y+343,32,B.gold,"serif")
        local text=O.open(s) and "Tap a good in Stores, then choose Orders to set a reserve, buy below a threshold, sell surplus or supply specific requests." or
            "Use Orders in Stores to reserve materials. Your first civic chapter unlocks seasonal buying and selling."
        u:wrap(text,cx,y+397,w*.687,23,B.text,"regular","center",3,29)
    else
        u:text("Stock",l+20,y+176,19,B.gold,"bold","left")
        u:text("Reserve",l+w*.326,y+176,19,B.gold,"bold")
        u:text("Order",l+w*.546,y+176,19,B.gold,"bold")
        u:text("Requests",l+w*.772,y+176,19,B.gold,"bold")
        for j=first,last do
            local k=rules[j]
            local rule=s.rules[k]
            local yy=y+234+(j-first)*76
            u:rect(cx,yy,w-56,70,B.base,1,10)
            u:icon(k,l+42,yy,52)
            u:text(D.item[k].name,l+87,yy,22,B.text,"bold","left",w*.221)
            u:text(rule.keep,l+w*.326,yy,22,B.paper,"bold")
            local text=rule.mode==1 and "Off" or O.modes[rule.mode].." "..rule.line
            u:text(text,l+w*.546,yy,22,rule.mode==1 and B.dull or B.text,"bold",nil,w*.239)
            u:text(rule.requests and "Auto" or "Manual",l+w*.772,yy,21,rule.requests and B.green or B.sub)
            u:icon("next",r-23,yy,23,B.sub)
            u:hit("instructions:"..k,cx,yy,w-49,75)
        end
    end
    u:wrap("Automatic sales and requests protect tools, 14 days of food and at least 18 days of heating fuel.",cx,y+527,w-126,20,B.sub,"regular","center",2,24)
    B.button(a,"stores",x+183,y+h-55,295,65,"Open stores","barn","green")
    B.button(a,"receipts",x+w-183,y+h-55,295,65,"Last caravan","scroll")
end
function M.receipts(a)
    local u,s=a.ui,a.s
    local list=s.trades and s.trades.list or {}
    local x,y,w,h,cx=B.start(a,"Last caravan",908,655,"cart","AUTOMATIC ORDERS")
    local first,last=B.pages(a,#list,6,cx,y+h-54,249)
    if #list==0 then
        u:icon("cart",cx,y+243,176)
        u:wrap("The caravan made no automatic trades this season. Check reserves, the merchant’s stock and how much silver each side has.",cx,y+414,w-204,24,B.sub,"regular","center",4,30)
    else
        for i=first,last do
            local t=list[i]
            local yy=y+129+(i-first)*66
            u:rect(cx,yy,w-59,61,B.base,1,10)
            u:icon(t.id,x+69,yy,46)
            u:text(D.item[t.id].name,x+121,yy,22,B.text,"bold","left",w*.276)
            local act=t.offer and "Supplied " or t.n<0 and "Sold " or "Bought "
            u:text(act..math.abs(t.n),cx+39,yy,21,B.paper,"bold","center",w*.264)
            u:text((t.coin>0 and "+" or "")..t.coin.." silver",x+w-66,yy,22,t.coin>0 and B.green or B.gold,"bold","right")
        end
        u:text("Net trading income    "..s.trades.total.." silver",cx,y+538,22,B.gold,"bold")
    end
    B.done(a)
end
return M
