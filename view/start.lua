local G=require("sim.game")
local B=require("view.widgets")
local D,C=G.data,G.core
local M={}
local min,max,floor=math.min,math.max,math.floor
M.title=require("view.journal").title
local function cover(a,id,region,cx,cy,w,h,selected)
    local u=a.ui
    local chosen=selected or B.down(a,id)
    local lift=chosen and -5 or 0
    local yy=cy+lift
    u:box("panel_oak",cx,yy+4,w,h,nil,1,21)
    u:rect(cx,yy,w-9,h-10,chosen and "FFDB6A" or "B78B57",1,5)
    local inset=chosen and 17 or 13
    u:box("climate_"..region,cx,yy,w-inset,h-inset,chosen and "FFFFFF" or "E3D4C7")
    u:box("card_fade",cx,yy+h/2-63-inset*.5,w-inset,126)
    u:text(D.climates[region].name,cx,yy+h/2-40,26,B.cream,"serif","center",w-26)
    if chosen then
        u:stamp("seal_wax",cx+w/2-32,yy+32,51)
        u:icon("check",cx+w/2-32,yy+32,33,B.cream)
    end
    u:hit(id,cx,yy,w,h)
end
function M.new(a)
    local u=a.ui
    local slot=a.topic and a.topic.slot
    local x,y,w,h,cx=B.start(a,"Choose a valley",1140,678,"compass",slot and "Journal "..slot)
    local split=w*.668
    local step=(split-37)/4
    local left=x+23
    local mid=x+split*.5+5
    for i=1,4 do
        cover(a,"climate:"..i,i,left+step*(i-.5),y+293,step-7,361,i==a.region)
    end
    u:wrap(D.climates[a.region].note,mid,y+521,split-92,23,B.sub,"regular","center",3,28)
    B.line(u,mid,y+579,split-69)
    for i,r in ipairs({{"people","12"},{"cabin","8 beds"},{"leaf","Spring"}}) do
        local px=mid+(i-2)*(split-62)/3
        u:icon(r[1],px-35,y+620,53,r[1]=="leaf" and B.green or nil)
        u:text(r[2],px+2,y+620,22,B.text,"bold","left")
    end
    u:rect(x+split+6,y+h*.555,2,h-137,B.edge,.78)
    local width=w-split-57
    local lx=x+split+29
    local rx=lx+width*.5
    u:text(G.name(a.seed),lx,y+129,37,B.text,"serif","left",width-78)
    u:text("Map "..a.seed,lx,y+172,20,B.sub,"regular","left")
    B.button(a,"roll",lx+width-34,y+145,68,63,false,"loop")
    B.line(u,rx,y+210,width)
    B.small(u,lx,y+243,"CHALLENGE")
    for i,r in ipairs(D.modes) do
        local yy=y+297+(i-1)*72
        local key="difficulty:"..i
        if a.mode==i or B.down(a,key) then
            u:box("key_pine",rx,yy,width,64,nil,1,13)
            u:icon("check",lx+width-34,yy,31,B.cream)
        end
        u:icon(({"house","cabin","fir2_snow"})[i],lx+41,yy,57)
        u:text(r.name,lx+86,yy,24,a.mode==i and B.cream or B.text,"bold","left",width-141)
        u:hit(key,rx,yy,width,67)
    end
    u:wrap(D.modes[a.mode].note,lx+7,y+505,width-14,21,B.sub,"regular","left",3,25)
    B.button(a,"found",rx,y+h-62,width,74,"Settle here","flag","gold")
    B.done(a)
end
function M.slots(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,a.replace and "Choose a journal to replace" or "Settlements",974,629,"seal_saves")
    local step=(w-42)/3
    for i=1,3 do
        local row=a.slots[i]
        local id="slot:"..i
        local mx=x+21+step*(i-.5)
        local width=step-14
        u:box("panel_oak",mx,y+355,width,488,nil,1,19)
        if row then
            u:box("landscape_"..row.region,mx,y+243,width-19,237)
            u:box("card_fade",mx,y+301,width-19,123)
            if row.display then u:icon(row.display[1],mx,y+287,146) end
        else
            u:box("panel_page",mx,y+243,width-22,238,nil,.94,18)
            u:icon("compass",mx,y+243,133,nil,.79)
        end
        u:text(row and row.name or "New settlement",mx,y+398,31,B.cream,"serif",nil,width-33)
        if row then
            u:text(row.date,mx,y+441,21,B.cream,"bold",nil,width-31)
            u:icon("people",mx-66,y+481,36)
            u:text(row.people,mx-39,y+481,21,B.cream,"bold","left")
            u:icon("hall",mx+28,y+481,42)
            u:text(row.towns or 1,mx+56,y+481,21,B.cream,"bold","left")
        end
        if a.replace then B.button(a,id,mx,y+541,width-53,63,"Replace",nil,"red")
        else
            u:stamp(row and "seal_play" or "seal_new",mx,y+545,B.down(a,id) and 69 or 76)
            u:hit(id,mx,y+355,width,487,nil,nil,row and "Open "..row.name or "New settlement")
        end
    end
    B.done(a)
end
local function meter(a,id,name,x,y)
    local u=a.ui
    local level=a.settings[id] and a.settings[id.."_level"] or 0
    u:box("key_oak",x,y,292,57,nil,1,12)
    for j=1,5 do
        local px=x+(j-3)*55
        local key="listen:"..id..":"..j
        local high=13+5*j
        u:rect(px,y+2,39,high+5,"321906",.78,4)
        u:box(j<=level and "key_amber" or "key_faint",px,y+(B.down(a,key) and 2 or 0),37,high,
            j>level and "AA896E" or nil,1,6)
        u:hit(key,px,y,55,72,nil,nil,name.."  ·  "..j.." / 5")
    end
end
function M.settings(a)
    local u=a.ui
    local x,y,w,h,cx=B.start(a,"Settings",914,635,"seal_options")
    local song=require("main.acoustics").titles[a.song]
    local opts={{"music","Music",song or "Acoustic score","notes",B.gold},
        {"ambience","Surroundings","Weather and village life","fir2"},
        {"sounds","Actions","Taps and notifications","tool_build"},
        {"still","Reduce motion","Quiet weather, transitions and particles.","wind",B.aqua},
        {"advice","Charter tip","Show the next goal above the valley.","scroll"}}
    for i,opt in ipairs(opts) do
        local yy=y+143+(i-1)*91
        local enabled=a.settings[opt[1]]
        local btn="toggle:"..opt[1]
        u:icon(opt[4],x+61,yy,i==1 and 49 or 58,opt[5])
        u:text(opt[2],x+107,yy-15,25,B.text,"bold","left")
        u:text(opt[3],x+107,yy+16,20,B.sub,"regular","left",i==1 and w-687 or i<4 and w-620 or w-310)
        if i==1 and enabled then B.button(a,"another",x+w-538,yy,61,60,"Next piece","skip","plain") end
        if i<=3 then meter(a,opt[1],opt[2],x+w-344,yy) end
        u:box(enabled and "key_pine" or "key_faint",x+w-107,yy,132,58,nil,1,12)
        u:stamp(enabled and "seal_pine" or "seal_oak",x+w-(enabled and 73 or 141),yy,67)
        u:icon(enabled and "check" or "x",x+w-(enabled and 73 or 141),yy,38,B.cream)
        u:hit(btn,x+w-107,yy,145,76,nil,nil,opt[2])
        if i<5 then B.line(u,cx,yy+45,w-73) end
    end
    B.line(u,cx,y+h-83,w-73)
    u:text("Lighting",x+107,y+h-45,24,B.text,"bold","left")
    for j,r in ipairs({{"cycle","Day and evening"},{"sun","Daylight"},{"moon","Lamplight"}}) do
        B.button(a,"light:"..j,x+281+(j-1)*84,y+h-45,76,55,r[2],r[1],a.settings.light==j and "green" or "plain")
    end
    B.button(a,"credits",x+w-123,y+h-45,204,59,"Credits","scroll","plain")
    B.done(a)
end
function M.menu(a)
    local s,u=a.s,a.ui
    local x,y,w,h,cx=B.start(a,s.name,682,561,"hall")
    u:text(C.date(s).."   ·   "..D.climates[s.region].name,cx,y+125,24,B.sub,"bold")
    u:box("panel_oak",cx,y+263,w-72,172,nil,1,20)
    local tools={{"back","seal_play",136,"Return to village"},{"save","tool_save",106},
        {"guide","tool_help",105},{"settings","seal_options",98}}
    for i,r in ipairs(tools) do
        local px=cx+(i-2.5)*144
        if i>1 then u:rect(px-72,y+263,1.5,92,B.bronze,.52) end
        u:stamp(r[2],px,y+263,r[3]*(B.down(a,r[1]) and .91 or 1))
        u:hit(r[1],px,y+263,139,142,nil,nil,r[4])
    end
    B.button(a,"title",cx,y+420,w-111,72,"Save & close journal","home")
    u:text("Autosave   ·   Slot "..a.slot.."   ·   Map "..s.seed,cx,y+503,20,B.dull)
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
    u:text("Bitter and Alegreya  ·  SIL Open Font License",cx,y+428,20,B.sub)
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
    local living=G.realm.summary(s).living
    local x,y,w,h,cx=B.start(a,living>0 and "A silent hearth" or "The last hearth",746,524,"cabin",s.name)
    u:icon("cabin_snow",cx,y+166,137)
    u:text(s.over,cx,y+271,25,B.light,"serif",nil,w-60)
    u:text(C.date(s).."  ·  Peak population "..s.high,cx,y+320,21,B.sub)
    local advice={exposure="Keep firewood and coats in reserve before the first frost.",
        hunger="Check days of food and protect a winter source of meals.",
        illness="Stock herbs and keep homes near a well to limit illness.",
        ["old age"]="Make room for children and newcomers before a generation grows old."}
    local cause=advice[s.last_death] or "Keep morale up so families stay through the winter."
    if living>0 then
        cause="A relief party of ten can reopen "..s.name..". Your buildings, stores and discoveries will wait."
    elseif s.realm.founded>1 then
        cause="All "..s.realm.founded.." hearths have gone dark. A new journey starts back in "..G.realm.name(s,1).."."
    end
    u:wrap(cause,cx,y+361,w-84,20,B.sub,"regular","center",2)
    if living>0 then B.button(a,"roads",cx-163,y+h-56,303,68,"Find help","chart","gold")
    else B.button(a,"retry",cx-163,y+h-56,303,68,s.realm.founded>1 and "Restart journey" or "Try this valley",nil,"gold") end
    B.button(a,"title",cx+163,y+h-56,303,68,"Return to title")
    B.done(a)
end
return M
