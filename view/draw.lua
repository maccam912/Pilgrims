-- A retained pool behind a small immediate drawing API. Coordinates throughout the
-- view are logical pixels from the top left; the engine may run at any aspect ratio.
local sprites=require("view.sprites")
local bindings=require("view.bindings")
local M={sprites=sprites,bindings=bindings}
local portraits={}
for i=1,24 do
    for j=1,4 do
        local id="portrait_"..i.."_"..j
        portraits[id]=true;sprites[id]={156,156,0,0}
    end
end
local v3,v4=vmath.vector3,vmath.vector4
local min,max,floor=math.min,math.max,math.floor
local white="FFFFFF"
local colors={}
local color4=v4(1)
local function color(code,alpha)
    local t=colors[code]
    if not t then
        t={tonumber(code:sub(1,2),16)/255,tonumber(code:sub(3,4),16)/255,tonumber(code:sub(5,6),16)/255}
        colors[code]=t
    end
    color4.x,color4.y,color4.z,color4.w=t[1],t[2],t[3],alpha
    return color4
end
local metrics={}
local metric_count=0
local fonts={regular=46,bold=46,serif=80}
local face={}
local pivot={left=gui.PIVOT_W,right=gui.PIVOT_E,center=gui.PIVOT_CENTER}
local function measure(label,font)
    local key=font..label
    local n=metrics[key]
    if n then return n end
    local font_resource=face[font] or gui.get_font_resource(font)
    face[font]=font_resource
    n=resource.get_text_metrics(font_resource,label).width
    if metric_count>3000 then metrics={}; metric_count=0 end
    metric_count=metric_count+1; metrics[key]=n
    return n
end
function M.width(label,size,font)
    font=font or "regular"
    return measure(tostring(label),font)*size/fonts[font]
end
local Pool={}
Pool.__index=Pool
function M.new()
    return setmetatable({slots={},ground={},groundPrev=0,n=0,prev=0,dx=0,dy=0,opacity=1,hits={},diag={}},Pool)
end
function Pool:begin()
    local ww,hh=window.get_size()
    if ww<1 or hh<1 then return false end
    self.ww=ww;self.hh=hh
    local density=min(ww/1140,hh/720)
    self.w=ww/density; self.h=hh/density
    self.sx=1280/self.w; self.sy=720/self.h
    self.n=0;self.hits={};self.dx=0;self.dy=0;self.opacity=1
    self.underlay=true;self.capped=nil
    local safe=window.get_safe_area() or {}
    self.pad=max(17,(safe.inset_left or 0)/density+7,(safe.inset_right or 0)/density+7)
    self.top=max(12,(safe.inset_top or 0)/density+5)
    self.bottom=max(12,(safe.inset_bottom or 0)/density+6)
    return true
end
local function hide(slots,now,prev)
    for i=now+1,prev do
        local s=slots[i]
        gui.set_enabled(s.last.node,false); s.active=false
    end
end
-- Keeping scenery separate avoids stranding a disabled text node in every
-- world slot as the player pans and the number of drawn trees changes.
function Pool:overlay()
    hide(self.ground,self.n,self.groundPrev)
    self.groundPrev=self.n
    self.underlay=false
end
function Pool:finish()
    hide(self.slots,self.n-self.groundPrev,self.prev)
    self.prev=self.n-self.groundPrev
end
local function take(self,kind)
    self.n=self.n+1
    local slots=self.underlay and self.ground or self.slots
    local i=self.underlay and self.n or self.n-self.groundPrev
    local s=slots[i]
    if not s then s={}; slots[i]=s end
    local q=s[kind]
    if not q then
        local n
        if kind=="text" then n=gui.new_text_node(v3(),"")
        else
            n=gui.new_box_node(v3(),v3(1,1,0))
            gui.set_size_mode(n,gui.SIZE_MODE_MANUAL)
        end
        gui.set_adjust_mode(n,gui.ADJUST_STRETCH)
        gui.set_layer(n,self.underlay and "landscape" or "interface")
        if s.last then gui.move_above(n,s.last.node) end
        q={node=n}; s[kind]=q
    end
    if not s.active or s.last~=q then
        if s.last and s.last~=q then gui.set_enabled(s.last.node,false) end
        gui.set_enabled(q.node,true)
        s.last=q; s.active=true
    end
    return q
end
local function position(self,q,x,y)
    x=(x+self.dx)*self.sx
    y=720-(y+self.dy)*self.sy
    if q.x~=x or q.y~=y then gui.set_position(q.node,v3(x,y,0));q.x=x;q.y=y end
end
local function tint(self,q,c,a)
    c=c or white
    a=(a or 1)*self.opacity
    local light=self.daylight
    if c~=q.col or a~=q.alpha or light~=q.light then
        local v=color(c,a)
        if light then v.x,v.y,v.z=v.x*light.r,v.y*light.g,v.z*light.b end
        gui.set_color(q.node,v);q.col=c;q.alpha=a;q.light=light
    end
end
local function scale(q,x,y)
    if q.sx~=x or q.sy~=y then gui.set_scale(q.node,v3(x,y,1));q.sx=x;q.sy=y end
end
function Pool:box(id,x,y,w,h,col,alpha,slice,angle)
    if w==0 or h<=0 or alpha==0 then return end
    if self.underlay then
        -- A visible roof can have its foundation, road, shadow and smoke
        -- outside the screen. Cull the quads independently of the ground grid.
        local rx,ry=math.abs(w)*.5,h*.5
        if angle then rx,ry=rx+ry,rx+ry end
        if x+self.dx+rx< -1 or y+self.dy+ry< -1 or x+self.dx-rx>self.w+1 or y+self.dy-ry>self.h+1 then return end
        if self.n>=4930 then self.capped=true;return end
    end
    local q=take(self,"box")
    local n=q.node
    position(self,q,x,y)
    local flip=w<0
    if flip then w=-w end
    w=w*self.sx;h=h*self.sy
    local tex=(id=="homecoming" or id=="journal" or id=="terrain" or id=="minimap" or id=="pathmap" or id=="atlas") and id or bindings[id] and "bindings" or portraits[id] and "faces" or "world"
    if q.tex~=tex then
        gui.set_texture(n,tex); q.tex=tex
        if tex=="terrain" then gui.set_material(n,"land")
        elseif q.image=="terrain" then gui.reset_material(n) end
    end
    if q.image~=id then
        if tex=="world" or tex=="bindings" or tex=="faces" then gui.play_flipbook(n,id) end
        q.image=id; q.w=nil
    end
    if q.w~=w or q.h~=h then
        gui.set_size(n,v3(w,h,0)); q.w=w; q.h=h
    end
    if q.slice~=slice then gui.set_slice9(n,v4(slice or 0));q.slice=slice end
    if q.angle~=angle then gui.set_euler(n,v3(0,0,angle or 0));q.angle=angle end
    if q.flip~=flip then scale(q,flip and -1 or 1,1);q.flip=flip end
    tint(self,q,col,alpha)
    return n
end
function Pool:rect(x,y,w,h,col,alpha,radius)
    if w<=0 or h<=0 then return end
    local r=radius or 0
    if r==0 then
        return self:box("round4",x,y,w,h,col,alpha,math.min(4,w*.2,h*.2))
    end
    local t=r<=4 and 4 or r<=10 and 10 or r<=18 and 18 or 32
    self:box("round"..t,x,y,w,h,col,alpha,min(t+1,w*.42,h*.42))
end
function Pool:stamp(id,x,y,width,col,alpha,angle)
    local dim=bindings[id]
    return self:box(id,x,y,width,math.abs(width)*dim[2]/dim[1],col,alpha,nil,angle)
end
function Pool:figure(sprite,x,y,size,col,alpha)
    local a=sprites[sprite] or bindings[sprite]
    if a then
        local d=size/max(a[1],a[2])
        return self:box(sprite,x,y,a[1]*d,a[2]*d,col,alpha)
    end
    return self:box("u_"..sprite,x,y,size,size,col,alpha)
end
function Pool:icon(id,x,y,size,col,alpha)
    if not id then return end
    local item="i_"..id
    return self:figure(sprites[item] and item or id,x,y,size,col,alpha)
end
function Pool:text(label,x,y,size,col,font,align,limit,alpha)
    if label==nil or label=="" or alpha==0 then return end
    label=tostring(label);font=font or "regular";align=align or "center"
    local q=take(self,"text")
    if q.label~=label then gui.set_text(q.node,label); q.label=label end
    if q.font~=font then gui.set_font(q.node,font);q.font=font end
    if q.align~=align then gui.set_pivot(q.node,pivot[align]);q.align=align end
    local d=size/fonts[font]
    if limit then
        local w=measure(label,font)
        if w*d>limit then d=limit/w end
    end
    scale(q,self.sx*d,self.sy*d)
    position(self,q,x,y+size*(font=="serif" and .06 or -.025))
    tint(self,q,col,alpha)
end
function Pool:wrap(label,x,y,width,size,col,font,align,maxlines,leading)
    font=font or "regular"
    local rows={}
    for para in tostring(label):gmatch("[^\n]+") do
        local l=""
        for word in para:gmatch("%S+") do
            local a=l=="" and word or l.." "..word
            if l~="" and M.width(a,size,font)>width then
                rows[#rows+1]=l; l=word
            else l=a end
        end
        rows[#rows+1]=l
    end
    local n=min(#rows,maxlines or 10)
    if n>0 and n<#rows then rows[n]=table.concat(rows," ",n) end
    for i=1,n do
        self:text(rows[i],x,y,size,col,font,align or "left",width)
        y=y+(leading or size*1.19)
    end
    return y
end
function Pool:hit(key,x,y,w,h,action,arg,hint)
    self.hits[#self.hits+1]={key=key,x=x+self.dx,y=y+self.dy,w=w,h=h,action=action or key,arg=arg,hint=hint}
end
function Pool:pick(x,y)
    for i=#self.hits,1,-1 do
        local b=self.hits[i]
        if math.abs(x-b.x)<=b.w/2 and math.abs(y-b.y)<=b.h/2 then return b end
    end
end
return M
