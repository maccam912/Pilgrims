local Draw=require("view.draw")
local G=require("sim.game")
local D=G.data
-- Inks on vellum. Header lettering is picked out in gold on dark oak.
local B={
    ink="F4DBAC", dark="DEC08C", panel="FAE5B3", base="EACE96", mid="DBAB60", edge="A57842",
    text="342015",paper="442818",sub="53361F",dull="664727",gold="863307",brass="97602C",
    light="722607",deep="311807",green="29511E",leaf="BED09A",aqua="195450",red="8F190A",rust="9A3320",
    cream="FFF0C8",bronze="F5C87B",oak="381C0B"
}
local floor,min,max=math.floor,math.min,math.max
local fields={roots="rootsplot",grain="field",flax="flaxplot"}
function B.depot_walk(s,k)
    local W=G.world
    local _,cost=W.depot(s,k)
    if cost>=1e6 then return "No route to storage" end
    return string.format("%.1f days to storage",cost/(D.ticks*W.walk_speed))
end
function B.source(kind,id)
    return kind=="field" and fields[id] or kind
end
function B.card(u,x,y,w,h,color,border,alpha,r)
    r=r or 6
    local lifted=color==B.panel or color==B.ink and h>96 or color==B.dark
    if lifted then u:rect(x,y+4,w-2,h+1,"301209",.54*(alpha or 1),r) end
    if color==B.panel or color==B.ink or color==B.dark then
        local big=color==B.panel or h>175 and w>280
        local tex=big and "panel_page" or "leaf_page"
        u:box(tex,x,y,w,h,color==B.dark and "E9C58F" or nil,alpha,big and 22 or 12)
    else
        if border then u:rect(x,y,w,h,border,alpha,min(7,r)) end
        local trim=border and (border==B.gold and 6 or 2.3) or 0
        u:rect(x,y,w-trim,h-trim,color or B.ink,alpha,min(6,r))
    end
end
function B.line(u,x,y,w,col)
    u:rect(x,y,w,1.5,col or B.edge,.65,0)
    if w>110 then u:box("lozenge",x,y,10,6,col or B.brass,.9) end
end
function B.progress(u,x,y,w,h,frac,color)
    u:rect(x,y,w,h,"CEAB71",1,4)
    u:rect(x,y,w-1,h-1,"865C37",.62,4)
    local fill=(w-4)*min(1,max(0,frac or 0))
    if fill>.4 then
        local col=color==B.green and "38672F" or color==B.brass and "FFE39A" or color or B.gold
        u:rect(x-w/2+2+fill/2,y,fill,h-3,col,1,4)
    end
end
function B.down(a,key)
    return a.touch and a.touch.key==key and not a.touch.dragged
end
local button={gold="key_amber",green="key_pine",red="key_wax",select="key_wax",muted="key_faint"}
local symbols={back="seal_back",gear="seal_options",play="seal_play"}
local compact={finish=true,more=true,less=true,nav=true,cutaway=true,next_site=true,["repeat"]=true,menu=true,another=true}
local function inkFor(icon,ink)
    if icon and (Draw.bindings[icon] or Draw.sprites[icon] or Draw.sprites["i_"..icon]) then return "FFFFFF" end
    return ink
end
function B.button(a,key,x,y,w,h,label,icon,tone,arg)
    local u=a.ui
    local press=B.down(a,key)
    local plain=tone=="plain" or tone=="tab"
    local header=u.heading and math.abs(y-u.heading)<20
    local fg=plain and (header and B.cream or B.sub) or tone=="gold" and B.deep or tone=="muted" and B.dull or B.cream
    local dy=press and 2 or 0
    local text=label
    if icon and (compact[key] or key:match("^light:") or label=="View" and icon=="target" or key=="back" and (label=="Back" or label=="Cancel" or label=="Done")) then
        label=false
    end
    local mark=icon and (icon~="back" or key=="back") and not label and symbols[icon] and w<=h*1.35 and tone~="muted"
    if mark then
        u:stamp(symbols[icon],x,y+dy,min(w,h)*(press and .87 or .96))
    else
        if not plain then
            u:rect(x,y+3,w-2,h,"3E1F0F",.56,8)
            u:box(button[tone] or "key_oak",x,y+dy,w,h,nil,1,math.min(13,h*.231,w*.226))
        end
        if press then u:rect(x,y+dy,w-3,h-4,"FFFFFF",.146,8) end
        local ink=inkFor(icon,fg)
        if label then
            local size=min(25,max(19,h*.356))
            local tw=Draw.width(label,size,"bold")
            local iw=icon and min(h*.64,w*.29,44) or 0
            local available=w-20-iw-(icon and 6 or 0)
            local shift=icon and (iw+7)/2 or 0
            if icon then u:icon(icon,x-(min(tw,available)+7)/2,y+dy,iw,ink) end
            u:text(label,x+shift,y+dy,size,fg,"bold","center",available)
        elseif icon then
            u:icon(icon,x,y+dy,min(w,h)*(Draw.bindings[icon] and .913 or .589),ink)
        end
    end
    u:hit(key,x,y,w+2,max(h,52),key,arg,not label and text or nil)
end
function B.tabs(a,labels,prefix,index,x,y,w,h,offset)
    local u=a.ui
    local header=u.heading and math.abs(y-u.heading)<20
    local seg=w/#labels
    for i,name in ipairs(labels) do
        local key=prefix..":"..(i+(offset or 0))
        local selected=i==index
        local cx=x-w/2+(i-.5)*seg
        if selected or B.down(a,key) then
            u:box(selected and "key_wax" or "key_oak",cx,y,seg-6,h-5,nil,1,11)
        elseif i>1 and i~=index+1 then
            u:rect(cx-seg*.5,y,1.45,h*.63,header and B.bronze or B.brass,.69)
        end
        u:text(name,cx,y,min(23,h*.404),(selected or header or B.down(a,key)) and B.cream or B.sub,"bold",nil,seg-15)
        u:hit(key,cx,y,seg-1,h)
    end
end
function B.start(a,title,width,height,icon,opt)
    local u=a.ui
    local w=min(width or 1080,u.w-2*u.pad)
    local h=min(height or 664,u.h-u.top-u.bottom-8)
    local cx,cy=u.w/2,u.h/2
    local x,y=cx-w*.5,cy-h*.5
    u:rect(cx,cy,u.w+4,u.h+4,"1D0E08",.63)
    u:hit("outside",cx,cy,u.w,u.h)
    local k=a.settings.still and 1 or min(1,(a.openTime or 1)*6.667)
    u.dy=21*(1-k)^2
    u.opacity=.82+k*.18
    u.heading=y+40
    u:box("panel_oak",cx,cy+2,w+12,h+15,nil,1,22)
    B.card(u,cx,cy,w,h,B.panel,B.brass,1,18)
    u:box("band",cx,y+40,w-2,78,nil,1,14)
    u:hit("panel",cx,cy,w,h,"noop")
    if icon then u:icon(icon,x+48,y+40,Draw.bindings[icon] and 60 or 51,inkFor(icon,B.cream)) end
    u:text(title,x+(icon and 87 or 28),y+38,35,B.cream,"serif","left",w*.65)
    if opt then u:text(opt,x+w-99,y+40,19,B.bronze,"bold","right",w*.26) end
    if a.page~="event" and a.page~="over" then
        B.button(a,"back",x+w-43,y+40,57,56,false,a.stack and #a.stack>0 and "back" or "x","plain")
    end
    return x,y,w,h,cx,cy
end
function B.done(a)
    local u=a.ui
    u.dy=0;u.opacity=1;u.heading=nil
end
function B.pages(a,count,per,x,y,wide)
    local u=a.ui
    local n=max(1,math.ceil(count/per))
    a.index=max(1,min(n,a.index or 1));a.maxpage=n
    if n>1 then
        B.button(a,"prev",x-wide/2+34,y,66,55,false,"back",a.index==1 and "muted" or "plain")
        u:text(a.index.." / "..n,x,y,22,B.sub,"bold","center",wide-136)
        B.button(a,"next",x+wide/2-34,y,66,55,false,"next",a.index==n and "muted" or "plain")
    end
    return (a.index-1)*per+1,min(count,per*a.index)
end
function B.cost(u,cost,x,y,w,size,s,center,respect)
    local bits={}
    size=size or 26
    local total=0
    for _,id in ipairs(D.stock_order) do
        if cost[id] and cost[id]>0 then
            local label=tostring(cost[id])
            local len=Draw.width(label,size*.77,"bold")+size+12
            bits[#bits+1]={label,id,len};total=total+len
        end
    end
    if total==0 then return end
    local rate=min(1,w/total)
    x=x-(center and total*rate*.5 or 0)
    for _,r in ipairs(bits) do
        local have=s and (s.stock[r[2]]-(respect and G.core.work_reserve(s,r[2]) or 0))
        local color=have and have+1e-6<cost[r[2]] and B.red or B.text
        u:icon(r[2],x+size*rate*.5,y,size*rate)
        u:text(r[1],x+(size+4)*rate,y,size*.77*rate,color,"bold","left")
        x=x+r[3]*rate
    end
end
function B.choices(u,x,y,label,value,width)
    u:text(label,x,y,21,B.sub,"regular","left",width*.56)
    u:text(value,x+width,y,22,B.text,"bold","right",width*.46)
end
function B.small(u,x,y,label,col,limit)
    u:text(label,x,y,18,col or B.gold,"bold","left",limit)
end
return B
