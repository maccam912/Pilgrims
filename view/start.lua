local G=require("sim.game")
local B=require("view.widgets")
local D,C=G.data,G.core
local M={}
local min,max,floor=math.min,math.max,math.floor
local climates={"forester","ridge","field","fish"}
function M.title(a)
    local u=a.ui
    local w,h=u.w,u.h
    local z=max(w/2,h)
    local t=a.ambient
    u:box("vale",w*.5,h*.5,z*2,z)
    u:box("shade",w*.32,h*.5,w*.75,h,"081B21",.7)
    if not a.settings.still then
        for i=1,36 do
            local x=(i*394+math.sin(t*.39+i*49)*23+w*.37)%w
            local y=h-((i*89.3+t*(2.31+i%7))%(h*.76))
            local size=6+i%7
            u:box("glow",x,y,size,size,"FFE3AE",.274+.237*math.sin(i*9+t*1.16))
        end
    end
    local cx=max(w*.257,u.pad+249)
    local cy=h*.5
    local active=a.latest
    local offset=active and -31 or 0
    local color="FFEAC1"
    u:box("crest",cx,cy-196+offset,201,70,B.gold)
    u:text("PILGRIMS",cx+2,cy-96+offset,96,"08202A","serif",nil,512,.79)
    u:text("PILGRIMS",cx,cy-100+offset,96,color,"serif",nil,512)
    u:box("ornament",cx,cy-32+offset,372,24,B.gold)
    local y=cy+58+offset
    if active then
        B.button(a,"continue",cx,y,364,76,"Continue","play","gold")
        local stamp=active.name.."  ·  "..active.date
        u:text(stamp,cx,y+63,20,B.text,"bold",nil,440)
        y=y+127
    end
    B.button(a,"new",cx,y,364,active and 69 or 79,"New settlement",active and nil or "next",active and nil or "gold")
    if active then B.button(a,"slots",cx,y+81,364,65,"Settlements","stores") end
    if not active then B.button(a,"guide",cx,y+97,364,70,"Field guide","book") end
    B.button(a,"settings",w-u.pad-35,h-u.bottom-42,69,67,false,"gear")
    if active then B.button(a,"guide",w-u.pad-121,h-u.bottom-42,69,67,false,"help") end
end
function M.new(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,"Choose a valley",1070,648,"compass","NEW SETTLEMENT")
    local split=w*.533
    B.small(u,x+27,y+108,"LANDSCAPE")
    for i,region in ipairs(D.climates) do
        local yy=y+182+(i-1)*113
        local chosen=i==a.region
        local key="climate:"..i
        B.card(u,x+split/2+4,yy,split-35,103,chosen and B.mid or B.base,chosen and B.gold or B.edge,.99)
        u:icon(climates[i],x+76,yy,85)
        u:text(region.name,x+136,yy-24,24,chosen and B.light or B.text,"bold","left")
        u:wrap(region.note,x+136,yy+4,split-167,19,B.sub,"regular","left",2,22)
        u:hit(key,x+split*.5,yy,split-24,109)
    end
    local width=w-split-54
    local lx=x+split+16
    local mid=lx+width*.5
    B.small(u,lx,y+108,"SETTLEMENT")
    u:text(G.name(a.seed),lx,y+158,33,B.text,"serif","left",width-95)
    u:text("Map "..a.seed,lx,y+199,20,B.sub,"regular","left")
    B.button(a,"roll",lx+width-37,y+169,73,66,false,"loop")
    B.line(u,mid,y+242,width)
    B.small(u,lx,y+283,"CHALLENGE")
    B.tabs(a,{"Sheltered","Settler","Exile"},"difficulty",a.mode,mid,y+340,width,65)
    u:wrap(D.modes[a.mode].note,lx,y+411,width,22,B.sub,"regular","left",3,28)
    u:text("12 settlers   ·   8 beds   ·   Spring",mid,y+h-146,21,B.gold,"bold",nil,width)
    B.button(a,"found",mid,y+h-75,width,77,"Settle here","flag","gold")
    B.done(a)
end
function M.slots(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,a.replace and "Choose a save to replace" or "Settlements",809,600,"stores")
    for i=1,3 do
        local row=a.slots[i]
        local yy=y+166+(i-1)*155
        local id="slot:"..i
        B.card(u,cx,yy,w-48,136,B.base,B.edge)
        u:icon(row and climates[row.region] or "plus",x+105,yy,row and 107 or 55,row and "FFFFFF" or B.dull)
        u:text(row and row.name or "Empty valley",x+184,yy-24,30,B.text,"serif","left",w-409)
        u:text(row and (row.date.."  ·  "..row.people.." settlers") or "Begin a new settlement",x+184,yy+19,22,B.sub,"regular","left",w-402)
        B.button(a,id,x+w-126,yy,151,65,a.replace and "Replace" or row and "Open" or "Start",nil,a.replace and "red" or "green")
    end
    B.done(a)
end
function M.settings(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,"Settings",805,596,"gear")
    local opts={{"music","Music","Original acoustic score."},{"sounds","Sound effects","Village ambience and actions."},
        {"still","Reduce motion","Quiet weather, transitions and particles."},{"advice","Charter tip","Show the next goal above the valley."}}
    for i,opt in ipairs(opts) do
        local yy=y+139+(i-1)*103
        u:text(opt[2],x+37,yy-15,25,B.text,"bold","left")
        u:text(opt[3],x+37,yy+17,21,B.sub,"regular","left",w-250)
        B.button(a,"toggle:"..opt[1],x+w-111,yy,147,64,a.settings[opt[1]] and "On" or "Off",nil,a.settings[opt[1]] and "green" or nil)
        if i<4 then B.line(u,cx,yy+53,w-73) end
    end
    B.button(a,"credits",cx,y+h-54,236,62,"Credits","scroll","plain")
    B.done(a)
end
function M.menu(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,s.name,676,609,"hall","PAUSED")
    u:text(C.date(s).."   ·   "..D.climates[s.region].name,cx,y+120,22,B.sub)
    B.button(a,"back",cx,y+195,w-72,74,"Return to village","play","gold")
    B.button(a,"save",cx,y+284,w-72,69,"Save now","stores")
    B.button(a,"guide",cx-w*.228,y+367,w*.427,69,"Field guide","book")
    B.button(a,"settings",cx+w*.228,y+367,w*.427,69,"Settings","gear")
    B.button(a,"title",cx,y+455,w-72,69,"Save & return to title","home")
    u:text("Autosave   ·   Slot "..a.slot.."   ·   Map "..s.seed,cx,y+548,20,B.dull)
    B.done(a)
end
function M.credits(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,"Pilgrims",730,536,"hall")
    u:box("crest",cx,y+155,198,69,B.gold)
    u:text("A settlement in the high country",cx,y+243,31,B.light,"serif")
    u:text("Built with Defold  ·  Architecture and figures in Blender",cx,y+311,22,B.sub)
    u:text("Painted scenery and inventory icons with ImageGen",cx,y+350,22,B.sub)
    u:text("Original score and ambience with Sound",cx,y+389,22,B.sub)
    u:text("Spectral and Atkinson Hyperlegible  ·  SIL Open Font License",cx,y+428,20,B.sub)
    u:text("Version "..sys.get_config_string("project.version","1.0"),cx,y+484,19,B.dull)
    B.done(a)
end
function M.confirm(a)
    local q=a.confirm
    local u=a.ui
    local x,y,w,h,cx=B.start(a,q.name,706,360,q.icon)
    u:wrap(q.note,cx,y+130,w-85,24,B.text,"regular","center",4,31)
    B.button(a,"back",cx-w*.229,y+h-65,w*.422,72,"Cancel")
    B.button(a,"confirm",cx+w*.229,y+h-65,w*.422,72,q.action,nil,q.positive and "gold" or "red")
    B.done(a)
end
function M.over(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,"The last hearth",712,506,"cabin")
    u:icon("cabin_snow",cx,y+166,137)
    u:text(s.over,cx,y+271,25,B.light,"serif",nil,w-60)
    u:text(C.date(s).."  ·  Peak population "..s.high,cx,y+320,21,B.sub)
    local cause=s.last_death=="exposure" and "Keep firewood and coats in reserve before the first frost." or "Check days of food and protect a winter source of meals."
    u:wrap(cause,cx,y+361,w-84,20,B.sub,"regular","center",2)
    if G.realm.summary(s).living>0 then B.button(a,"roads",cx-163,y+h-56,303,68,"Visit a town","chart","gold")
    else B.button(a,"retry",cx-163,y+h-56,303,68,"Try this valley",nil,"gold") end
    B.button(a,"title",cx+163,y+h-56,303,68,"Return to title")
    B.done(a)
end
return M
