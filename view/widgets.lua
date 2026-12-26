local Draw=require("view.draw")
local G=require("sim.game")
local D=G.data
local B={
    ink="17272B", dark="0E1E23", panel="1B3034", base="233C40", mid="2D484B", edge="54655D",
    text="FFF2D6",paper="EBDCBF",sub="CAD2C4",dull="97AEA9",gold="F4C982",brass="A78555",
    light="FFE6A7",deep="372614",green="A0DFAB",leaf="356556",aqua="87D2C7",red="FFAC86",rust="954B38"
}
local floor,min,max=math.floor,math.min,math.max
function B.card(u,x,y,w,h,color,border,alpha,r)
    r=r or 10
    u:rect(x,y+4,w+2,h+3,"091619",.42*(alpha or 1),r)
    if border then u:rect(x,y,w,h,border,alpha,r) end
    u:rect(x,y,w-(border and 3 or 0),h-(border and 3 or 0),color or B.ink,alpha,r)
end
function B.line(u,x,y,w,col)
    u:rect(x,y,w,1.7,col or B.edge,.75,0)
end
function B.progress(u,x,y,w,h,frac,color)
    u:rect(x,y,w,h,B.dark,.89,4)
    local fill=(w-4)*min(1,max(0,frac or 0))
    if fill>.4 then u:rect(x-w/2+2+fill/2,y,fill,h-4,color or B.gold,1,4) end
end
function B.down(a,key)
    return a.touch and a.touch.key==key and not a.touch.dragged
end
function B.button(a,key,x,y,w,h,label,icon,tone,arg)
    local u=a.ui
    local press=B.down(a,key)
    local muted=tone=="muted"
    local active=tone=="gold"
    local bg=active and "E6AA59" or tone=="green" and B.leaf or tone=="red" and B.rust or
        tone=="select" and "3C5650" or muted and B.base or B.base
    local fg=active and "382818" or muted and B.dull or tone=="select" and B.light or B.text
    local border=active and "FFDF99" or tone=="green" and "87B18A" or tone=="red" and "CC7959" or tone=="select" and B.gold or muted and B.mid or B.edge
    local dy=press and 2 or 0
    if tone~="plain" and tone~="tab" then
        u:rect(x,y+3,w,h,B.dark,.65,10)
        u:rect(x,y+dy,w,h,border,1,10)
        u:rect(x,y+dy,w-3.4,h-3.4,bg,1,10)
        u:rect(x,y-h*.5+3+dy,w-19,1.3,active and "FFEBBA" or B.sub,active and .68 or .168)
    end
    if press then u:rect(x,y+dy,w-3,h-4,"FFFFFF",.135,10) end
    if label then
        local size=min(25,max(19,h*.35))
        local tw=Draw.width(label,size,"bold")
        local iw=icon and min(h*.68,w*.31,44) or 0
        local available=w-21-iw-(icon and 6 or 0)
        local shift=icon and (iw+7)/2 or 0
        if icon then
            u:icon(icon,x-(min(tw,available)+7)/2,y+dy,iw,(Draw.sprites[icon] or Draw.sprites["i_"..icon]) and "FFFFFF" or fg)
        end
        u:text(label,x+shift,y+dy,size,fg,"bold","center",available)
    elseif icon then
        u:icon(icon,x,y+dy,min(w,h)*.569,(Draw.sprites[icon] or Draw.sprites["i_"..icon]) and "FFFFFF" or fg)
    end
    u:hit(key,x,y,w+2,max(h,52),key,arg)
end
function B.tabs(a,labels,prefix,index,x,y,w,h,offset)
    local u=a.ui
    local seg=w/#labels
    for i,name in ipairs(labels) do
        local key=prefix..":"..(i+(offset or 0))
        local selected=i==index
        local cx=x-w/2+(i-.5)*seg
        if selected or B.down(a,key) then
            u:rect(cx,y,seg-6,h-6,selected and B.mid or B.base,1,10)
        end
        if selected then u:rect(cx,y+h/2-2,seg-25,3.5,B.gold,1,4) end
        u:text(name,cx,y,min(23,h*.404),selected and B.gold or B.sub,"bold",nil,seg-14)
        u:hit(key,cx,y,seg-1,h)
    end
end
function B.start(a,title,width,height,icon,opt)
    local u=a.ui
    local w=min(width or 1080,u.w-2*u.pad)
    local h=min(height or 664,u.h-u.top-u.bottom-8)
    local cx,cy=u.w/2,u.h/2
    local x,y=cx-w*.5,cy-h*.5
    u:rect(cx,cy,u.w+4,u.h+4,"0B181B",.61)
    u:hit("outside",cx,cy,u.w,u.h)
    local k=a.settings.still and 1 or min(1,(a.openTime or 1)*6.667)
    u.dy=21*(1-k)^2
    u.opacity=.82+k*.18
    B.card(u,cx,cy,w,h,B.panel,B.brass,1,18)
    u:rect(cx,y+40,w-7,71,B.ink,1,14)
    u:hit("panel",cx,cy,w,h,"noop")
    if icon then u:icon(icon,x+48,y+40,51) end
    u:text(title,x+(icon and 87 or 28),y+38,34,B.text,"serif","left",w*.65)
    if opt then u:text(opt,x+w-99,y+40,19,B.gold,"bold","right",w*.26) end
    if a.page~="event" and a.page~="over" then
        B.button(a,"back",x+w-43,y+40,57,56,false,a.stack and #a.stack>0 and "back" or "x","plain")
    end
    return x,y,w,h,cx,cy
end
function B.done(a)
    local u=a.ui
    u.dy=0;u.opacity=1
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
function B.cost(u,cost,x,y,w,size,s,center)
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
        local color=s and s.stock[r[2]]<cost[r[2]] and B.red or B.text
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
