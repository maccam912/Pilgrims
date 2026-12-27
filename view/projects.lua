local G=require("sim.game")
local B=require("view.widgets")
local V=require("sim.wards")
local D,C,W,E,P=G.data,G.core,G.world,G.work,G.projects
local min,max,floor=math.min,math.max,math.floor
local M={prosperity=require("view.prosperity")}
local function chapter_button(a,row,index,x,y,w,done)
    local u=a.ui
    local id="objective:"..index
    local good=done or row.ok
    u:rect(x+w/2,y,w,58,B.down(a,id) and B.mid or B.base,1,10)
    u:icon(row.icon,x+31,y,42)
    u:text(row.label,x+65,y-4,21,good and B.green or B.paper,"bold","left",w-224)
    u:text(done and "Met" or (row.n.." / "..row.need),x+w-39,y-5,21,good and B.green or B.gold,"bold","right",127)
    u:icon("next",x+w-19,y-3,19,B.dull)
    B.progress(u,x+w/2+12,y+19,w-101,8,good and 1 or row.n/row.need,good and B.green or B.brass)
    u:hit(id,x+w/2,y,w,64)
end
local function grant(a,t,n,x,y,w,done)
    local u,s=a.ui,a.s
    local goods={}
    for _,k in ipairs(D.stock_order) do
        if t.goods[k] then goods[#goods+1]={k,t.goods[k],s.stock[k]} end
    end
    local step=w/#goods
    for i,row in ipairs(goods) do
        local pos=x+(i-.5)*step
        local k,cost,stock=unpack(row)
        u:rect(pos,y,step-5,58,B.base,1,10)
        u:icon(k,pos-step/2+30,y,43)
        u:text(cost,pos+step/2-15,y-1,23,done and B.sub or stock>=cost and B.text or B.red,"bold","right",step-74)
        u:hit("stock:"..k,pos,y,step-3,58)
    end
    if not done then
        u:rect(x+w*.234,y+65,w*.468,57,B.base,1,10)
        u:rect(x+w*.737,y+65,w*.51,57,B.base,1,10)
        u:hit("accounts:coin",x+w*.234,y+65,w*.468,58)
        u:hit("knowledge",x+w*.737,y+65,w*.51,58)
    end
    u:icon("coin",x+26,y+65,36)
    u:text(P.grants[n].." silver",x+56,y+66,21,done and B.sub or s.stock.coin>=P.grants[n] and B.text or B.red,"bold","left",w*.47-53)
    u:icon("book",x+w*.482+26,y+65,36)
    u:text(P.ideas[n].." knowledge",x+w*.482+53,y+66,21,done and B.sub or s.ideas>=P.ideas[n] and B.text or B.red,"bold","left",w*.51-60)
end
function M.projects(a)
    local u,s=a.ui,a.s
    local x,y,w,h,cx=B.start(a,"Civic chapters",1118,677,"scroll",s.name)
    local n=a.tab
    local t=P.chapter(s,n)
    local prev=s.chapterwork.stage
    local done=prev>=n
    local rows=P.conditions(s,n)
    local ok,why,goal,short=P.ready(s,n,rows)
    local tabs={}
    for i=1,6 do tabs[i]=i<=prev and "Met  "..i or (i==prev+1 and "Now  "..i or "Ch.  "..i) end
    B.tabs(a,tabs,"tab",n,cx,y+111,w-56,62)
    local wide=(w-98)*.48
    local left=x+38
    local right=left+wide+38
    local rw=x+w-right-32
    u:rect(right-18,y+374,1.6,421,B.edge,.8)
    u:icon(t.icon,left+42,y+198,82)
    u:text(t.name,left+98,y+179,30,B.light,"serif","left",wide-97)
    local label=done and "Sealed in year "..(floor((s.chapterwork.dates[n] or 0)/96)+1) or ok and "Ready to sign" or "Chapter "..n.." of 6"
    u:text(label,left+98,y+222,20,done and B.green or B.gold,"bold","left",wide-97)
    u:wrap(t.story,left,y+266,wide,21,B.text,"regular","left",4,24)
    B.line(u,left+wide/2,y+365,wide)
    B.small(u,left,y+390,done and "GRANT PAID" or "COUNCIL GRANT")
    grant(a,t,n,left,y+440,wide,done)
    B.small(u,right,y+171,done and "RECORD OF THE COUNCIL" or "TAP A GOAL FOR DETAILS")
    for i,row in ipairs(rows) do chapter_button(a,row,i,right,y+224+(i-1)*64,rw,done) end
    u:wrap(P.reward[n],right,y+527,rw,21,done and B.green or B.gold,"regular","left",2,24)
    local by=y+h-59
    B.button(a,"landmark",left+wide*.232,by,wide*.457,69,"Landmark",D.monuments[s.province],prev>=3 and "green" or nil)
    B.button(a,"roads",left+wide*.741,by,wide*.497,69,"Lantern Roads","chart")
    if goal and rows[goal].kind=="roads" then
        local row=rows[goal]
        local leftToPlan=row.need-row.n-require("sim.pathbook").queued(s)
        local status=leftToPlan>0 and C.units(leftToPlan,"tile").." to plan" or "Work ordered"
        B.button(a,"pathbook",right+rw*.5,by,rw,70,"Path book  ·  "..status,"tool_road","gold")
    elseif goal then
        B.button(a,"objective:"..goal,right+rw*.5,by,rw,70,why,"next","green")
    elseif short then
        local id=short=="coin" and "accounts:coin" or short=="knowledge" and "requests" or "supply:"..short
        local action=short=="coin" and "Treasury" or short=="knowledge" and "Requests" or "Supply"
        B.button(a,id,right+rw*.5,by,rw,70,why.."   ·   "..action,"next","green")
    elseif done and n==6 then
        B.button(a,"high",right+rw*.5,by,rw,70,"High council","lantern","gold")
    elseif done and n<6 then
        B.button(a,"tab:"..(n+1),right+rw*.5,by,rw,70,"Next chapter","next","gold")
    else
        B.button(a,"ratify",right+rw*.5,by,rw,70,ok and "Sign the grant" or why,ok and "scroll" or done and "check" or "lock",ok and "gold" or "muted")
    end
    B.done(a)
end
local links={
    roads={"pathbook","Path book","path"},
    charter={"charter","Valley charter","scroll"},relics={"trails","Trails","camp"},
    fisheries={"browse:fish","Fishing pier","fish"},insulated={"browse:house","Homes","house"},
    watch={"browse:watch","Watchtower","watch"},outpost={"browse:shed","Depot","shed"},
    watered={"browse:well","Well","well"},pollinated={"browse:hives","Hives","hives"},
    trees={"browse:woodward","Rangers’ lodge","woodward"},lit={"browse:lamp","Lanterns","lamp"},
    ice={"examine:icehouse","Knowledge","book"},tempering={"examine:tempering","Knowledge","book"},
    fuelStock={"stock:firewood","Firewood","firewood"},pantry={"stores","Stores","food"},foodDays={"food","Meals","food"},
    districts3={"districts","Districts","hearthcourt"},sites={"sites","Site map","compass"},
    seals={"roads","Roads","chart"},neighbours={"partners","Partners","cart"},departures={"roads","Roads","chart"},
    mastersCare={"training:Care","Training","school"},mastersFood={"training:Food","Training","school"},
    mastersCraft={"training:Craft","Training","school"},mastery={"training:Wood","Training","school"},
    healed={"supply:herbs","Herb supply","herbs"}
}
local function visit(b)
    return {"look:"..b.k,b.done and "Visit" or "View site",b.type}
end
local function service(s,id)
    local best
    for _,b in ipairs(s.map.bytype[id] or {}) do
        if not best or V.level(b)>V.level(best) or V.level(b)==V.level(best) and b.cycle>best.cycle then
            best=b
        end
    end
    if best then return {"ward:"..best.k,"Services",id} end
end
local function link(row,s)
    if row.kind=="charter" and not G.story.chapter(s) then return {"roads","Roads","chart"} end
    local k=row.key
    if row.kind=="make" then return {"supply:"..k,"Supply",k} end
    if row.kind=="send" then return {"roads","Send cargo","cart"} end
    if row.kind=="far" then
        local action,label,b=G.story.charter.crossing(s)
        return {action,label,b and b.type or "bridge"}
    end
    if row.kind=="grown" or row.kind=="occupants" then
        if not row.ok and C.beds(s)<=#s.people and not (row.kind=="grown" and not s.policy.family) then
            local home=G.story.charter.housing(s,1)
            if home then return visit(home) end
            return {"browse:cabin","Add beds","cabin"}
        end
        return {"policy","Policies","hall"}
    end
    if row.kind=="mead" then
        for _,b in ipairs(s.map.bytype.brewery or {}) do
            if row.ok==(b.recipe==2 and b.want>0) then return visit(b) end
        end
        k="brewery"
    end
    if row.kind=="build" or row.kind=="hall" or row.kind=="mead" then
        if D.building[k].monument then return {"landmark","Landmark",k} end
        if row.kind=="hall" then
            local district=service(s,k)
            if district then return district end
        end
        for _,b in ipairs(s.buildings) do
            if b.type==k and (not b.done or row.ok) then return visit(b) end
        end
        return {"browse:"..k,"Build",k}
    end
    return links[row.kind] or {"work","People","people"}
end
local function production(s,row,n)
    if row.ok then return nil,row.info end
    local k=row.key
    local status,working=G.supply.status(s,k,E)
    if status~="Stock target met" and status~="Food storage full" then
        return status,row.info,nil,working
    end
    local stored=floor(s.stock[k]).." stored   ·   Target "..C.target(s,k)
    local rule=s.rules and s.rules[k]
    local sale=P.sale(s,n,k)
    if sale then
        local note="Sell surplus above "..sale.line.." each season to make room for new batches. Review the order before saving."
        return status.."   ·   "..stored,note,{"surplus:"..k,"Sell surplus","coin"}
    elseif status=="Food storage full" then
        return status,"Expand the pantry or ship food to another town so local crews can deliver again.",{"browse:barn","Granary","barn"}
    elseif rule and rule.mode==3 and not s.limits[k] then
        return status.."   ·   "..stored,"Your order offers goods above "..rule.line.." at the start of each season. Sales depend on reserves and the merchant’s purse.",{"instructions:"..k,"Orders","scroll"}
    elseif s.limits[k] then
        return "Manual target met   ·   "..stored,"Raise the target or choose Auto. A guild order cannot override a manual limit.",{"stock:"..k,"Target","tool_stores"}
    elseif C.target(s,k)>=C.limit(s,k) then
        return "Storage full   ·   "..stored,"Add storage or use some of this stock so the next batch has room.",{"browse:shed","Storehouse","shed"}
    else
        return status.."   ·   "..stored,"Raise the production target or issue a guild order to make more. Imports do not count.",{"stock:"..k,"Target","tool_stores"}
    end
end
function M.objective(a)
    local u,s=a.ui,a.s
    local item=a.topic
    local row=P.conditions(s,item.n)[item.i]
    if row.kind=="years" then return M.prosperity(a,row) end
    local t=P.chapter(s,item.n)
    if row.kind=="make" then
        local x,y,w,h,cx=B.start(a,t.name,909,637,"scroll","CHAPTER "..item.n)
        u:icon(row.icon,x+133,y+191,135)
        u:text(row.label,x+238,y+139,34,B.light,"serif","left",w-272)
        u:text(row.n.." / "..row.need,x+239,y+192,26,row.ok and B.green or B.gold,"bold","left")
        B.progress(u,x+239+(w-293)*.5,y+237,w-293,17,row.n/row.need,B.green)
        B.line(u,cx,y+299,w-77)
        local left=math.max(0,row.need-row.n)
        local made,days=G.accounts.pace(s,row.key,left)
        local note="Record four full seasons to estimate a finish."
        if row.ok then note="Goal met"
        elseif made==0 then note="No local deliveries in the last four seasons"
        elseif days then
            local duration=days>192 and string.format("%.1f years",days/96) or C.units(days,"day")
            note=made.." made last year   ·   About "..duration.." at that pace"
        end
        u:text(note,cx,y+344,24,row.ok and B.green or B.gold,"bold","center",w-96)
        local status,info,action,working=production(s,row,item.n)
        if status then u:text(status,cx,y+402,22,working and B.green or B.gold,"bold","center",w-78) end
        u:wrap(info,cx,y+(status and 452 or 407),w-110,22,B.text,"regular","center",status and 3 or 4,26)
        local step=(w-55)/(action and 4 or 3)
        local by=y+h-62
        local first=x+27.5+step*.5
        B.button(a,"accounts:"..row.key,first,by,step-9,69,"History","book")
        B.button(a,"supply:"..row.key,first+step,by,step-9,69,"Supply",row.key,"green")
        if action then B.button(a,action[1],first+2*step,by,step-9,69,action[2],action[3],"green") end
        B.button(a,"guild:"..row.key,x+w-27.5-step*.5,by,step-9,69,s.workorder and "Open order" or "Guild order","cart","gold",left>0 and left or nil)
        B.done(a)
        return
    end
    local x,y,w,h,cx=B.start(a,t.name,869,573,"scroll","CHAPTER "..item.n)
    u:icon(row.icon,cx,y+168,136)
    u:text(row.label,cx,y+269,34,B.light,"serif","center",w-89)
    local sealed=item.n<=s.chapterwork.stage
    local status=sealed and "Sealed   ·   Today    " or row.ok and "Met    " or "Now    "
    u:text(status..row.n.." / "..row.need,cx,y+319,24,(sealed or row.ok) and B.green or B.gold,"bold")
    u:wrap(row.info,cx,y+375,w-139,23,B.text,"regular","center",4,27)
    local ref=link(row,s)
    B.button(a,"back",cx-w*.202,y+h-64,w*.362,66,"Chapters","back")
    B.button(a,ref[1],cx+w*.202,y+h-64,w*.362,66,ref[2],ref[3],"gold")
    B.done(a)
end
function M.landmark(a)
    local u,s=a.ui,a.s
    local id=D.monuments[s.province]
    local spec=D.building[id]
    local x,y,w,h,cx=B.start(a,spec.name,998,614,"scroll",s.name)
    local left=x+w*.237
    local r=x+w*.464
    local rw=x+w-r-40
    local ok,why=E.available(s,id)
    local placed
    for _,b in ipairs(s.buildings) do if b.type==id then placed=b;break end end
    u:icon(s.snowpack>.54 and id.."_snow" or id,left,y+294,352)
    B.small(u,r,y+139,placed and (placed.done and "BUILT" or "UNDER CONSTRUCTION") or "LOCAL LANDMARK")
    u:wrap(spec.desc,r,y+196,rw,25,B.text,"regular","left",5,29)
    B.line(u,r+rw/2,y+344,rw)
    u:text(placed and "Construction cost" or "Materials needed",r,y+383,22,B.sub,"bold","left")
    B.cost(u,spec.cost,r,y+437,rw,38,not placed and s or nil)
    local note=placed and (placed.done and "The whole town benefits." or "Your builders are at work.") or ok and "Permanently occupies one tile." or why
    u:text(note,r+rw/2,y+483,21,placed and B.green or B.gold,"bold","center",rw)
    B.button(a,"projects",left,y+h-66,w*.32,70,"Chapters","scroll")
    B.button(a,placed and "look:"..placed.k or "raise_landmark",r+rw/2,y+h-66,rw,70,placed and "View on map" or "Choose site",placed and "compass" or "build",(placed or ok) and "gold" or "muted")
    B.done(a)
end
return M
