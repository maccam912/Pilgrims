local G=require("sim.game")
local S,C=G.story,G.core
local B=require("view.widgets")
local M={}
local function notes(r)
    local desc=C.items(r.reward)
    if r.guests then desc="+"..r.guests.." adults" end
    if r.ideas>0 then desc=desc..(desc~="" and " · " or "").."+"..r.ideas.." knowledge" end
    if r.cheer~=0 then desc=desc..(desc~="" and " · " or "")..(r.cheer>0 and "+" or "")..r.cheer.." morale" end
    return desc
end
function M.event(a)
    local s,u=a.s,a.ui
    local e=s.event
    if e.almanac then return require("view.almanac").forecast(a) end
    local x,y,w,h,cx=B.start(a,e.name,982,610,e.icon,"COUNCIL DECISION")
    u:icon(e.icon,x+136,y+181,156)
    u:wrap(e.text,x+254,y+128,w-299,25,B.text,"regular","left",4,31)
    local step=(w-42)/3
    for i,r in ipairs(e.choices) do
        local xx=x+21+step*(i-.5)
        local ok,why=S.permitted(s,r)
        B.card(u,xx,y+380,step-15,224,B.base,ok and B.brass or B.edge,1,13)
        if not next(r.cost) then u:text("No supplies",xx,y+311,20,B.dull,"bold")
        else B.cost(u,r.cost,xx,y+311,step-45,37,s,true) end
        B.line(u,xx,y+341,step-55)
        u:wrap(why or notes(r),xx,y+371,step-38,20,ok and B.green or B.red,"regular","center",2,23)
        B.button(a,"choice:"..i,xx,y+446,step-42,62,r.label,nil,ok and "green" or "muted")
    end
    B.button(a,"choice:0",cx,y+h-57,255,59,"Let it pass",nil,"plain")
    B.done(a)
end
return M
