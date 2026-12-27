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
        u:text(price,l,y+521,20,traded and B.sub or B.gold,"regular","left",tw)
        if r.mode~=1 and traded then
            local amount,unit,need,why=O.quote(s,S,k,r,true)
            local line="No trade needed at current stock"
            if need>0 and amount==0 then
                local days=D.season_length-s.day%D.season_length
                line=why.."   ·   Next caravan in "..C.units(days,"day")
            elseif need>0 then
                local verb=r.mode==2 and "buy" or "sell"
                line="Today you could "..verb.." "..amount.." for "..amount*unit.." silver"
                if why then line=line.."   ·   "..why end
            end
            u:text(line,l,y+552,20,why and B.gold or B.green,"bold","left",tw)
        end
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
    local receipt=O.receipt(s)
    local paid=receipt and receipt.list or {}
    local missed=receipt and receipt.missed or {}
    local review=a.tab==2
    local list=review and missed or paid
    local x,y,w,h,cx=B.start(a,"Last caravan",980,655,"cart")
    B.tabs(a,{"Traded   "..#paid,"Unfilled   "..#missed},"tab",a.tab,cx+92,y+40,w*.49,58)
    local first,last=B.pages(a,#list,5,cx,y+h-54,249)
    if #list==0 then
        u:icon("cart",cx,y+243,176)
        local msg=review and "No shortfalls recorded this season." or "No automatic trades this season. Buy and sell orders run at the start of each season."
        if not review and #missed>0 then msg="No automatic trades this season. See Unfilled for the reason behind each missed order." end
        u:wrap(msg,cx,y+414,w-204,24,B.sub,"regular","center",4,30)
    else
        for i=first,last do
            local t=list[i]
            local yy=y+135+(i-first)*82
            local key="instructions:"..t.id
            u:rect(cx,yy,w-59,75,B.down(a,key) and B.mid or B.base,1,10)
            u:icon(t.id,x+76,yy,50)
            u:text(D.item[t.id].name,x+121,yy,23,B.text,"bold","left",w*.22)
            local act=review and ({"Supplied","Bought","Sold"})[t.mode] or t.offer and "Supplied" or t.n<0 and "Sold" or "Bought"
            local units=act.."   "..math.abs(t.n)..(review and " / "..t.need or "")
            u:text(units,cx-8,yy,21,B.paper,"bold","center",w*.255)
            local line=review and t.why or (t.coin>0 and "+" or "")..t.coin.." silver"
            u:text(line,x+w-86,yy,21,review and B.red or t.coin>0 and B.green or B.gold,"bold","right",w*.28)
            u:icon("next",x+w-58,yy,26,B.gold)
            u:hit(key,cx,yy,w-59,79)
        end
        local total="Net income   "..receipt.total.." silver"
        u:text(total.."   ·   Tap a good to review its orders.",cx,y+537,21,B.gold,"bold","center",w-80)
    end
    B.done(a)
end
return M
