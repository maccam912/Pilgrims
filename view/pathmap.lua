-- The Path book is a paused snapshot. Draw its roads in one texture, so
-- a town with thousands of path tiles costs no more GUI nodes than a hamlet.
local G=require("sim.game")
local W,C=G.world,G.core
local B=require("view.widgets")
local M={}
local min,max,floor=math.min,math.max,math.floor
local size=384
local colors={"FFCB47","97F58D"}
local names={"Paths","Footprints"}
local function rgba(c)
    return string.char(tonumber(c:sub(1,2),16),tonumber(c:sub(3,4),16),tonumber(c:sub(5,6),16),255)
end
local ink={}
for i,c in ipairs(colors) do ink[i]=rgba(c) end
for k,c in pairs({water="236F85",ford="72D5ED",wood="243E31",rock="636964",land="46644A",
        grass="4B6A4F",roof="A36543",house="C48255",hall="F4AF72",shade="263D33"}) do
    ink[k]=rgba(c)
end
local function collect(s,r)
    local p={groups={{},{}},cells={}}
    local x1,x2,y1,y2=0,0,0,0
    local function add(k,i)
        local x,y=W.xy(k)
        x1=min(x1,x);x2=max(x2,x);y1=min(y1,y);y2=max(y2,y)
        local list=p.groups[i]
        list[#list+1]=k
        p.cells[k]=i
        p.selected=p.selected or k
    end
    for _,v in ipairs(r.formed) do add(v.k,1) end
    for _,v in ipairs(r.tracks) do add(v.k,2) end
    if p.cells[r.highlight] then p.selected=r.highlight end
    local need=max(x2-x1,y2-y1)+5
    for _,n in ipairs({16,24,32,48,64,96,128}) do
        p.n=n
        if n>=need then break end
    end
    p.x=floor((x1+x2)/2);p.y=floor((y1+y2)/2)
    r.network=p
    return p
end
local function offset(center,n)
    return C.clamp(center-floor(n/2),-W.R,W.R+1-n)
end
-- Draw the same actual links as the valley. Half of each diagonal lives
-- in either tile. Plain terrain is still filled a whole run at a time.
local function texture(s,p)
    local n=p.zoom and 12 or p.n
    local x,y=p.x,p.y
    if p.zoom then x,y=W.xy(p.zoom) end
    local x0,y0=offset(x,n),offset(y,n)
    local step=size/n
    local rows={}
    for j=y0+n-1,y0,-1 do
        local row={}
        for py=1,step do row[py]={} end
        for i=x0,x0+n-1 do
            local k=W.key(i,j)
            local t,b=s.map.tiles[k],s.map.build[k]
            local col=ink[p.cells[k]] or s.map.bridges[k] and ink.ford
            local base=t.wet and ink.water or b and ink.shade or t.kind=="tree" and ink.wood or
                t.kind=="ridge" and ink.rock or t.flavor>.5 and ink.grass or ink.land
            local fill=col or b and (k==W.center and ink.hall or G.data.building[b.type].beds and ink.house or ink.roof)
            local plain=base:rep(step)
            if not fill then
                for py=1,step do table.insert(row[py],plain) end
            else
                local links={}
                if col then
                    for _,d in ipairs(W.directions) do
                        links[d]=W.link(s,k,k+d)>0 or s.map.bridges[k] and s.map.bridges[k+d] and math.abs(d)==1
                    end
                end
                local radius=max(.6,step*(p.cells[k]==2 and .14 or .22))
                for py=1,step do
                    local line={}
                    local v=(step+1)/2-py
                    local dy=v>0 and W.N or -W.N
                    for px=1,step do
                        local u=px-(step+1)/2
                        local dx=u>0 and 1 or -1
                        local ax,ay=math.abs(u),math.abs(v)
                        local painted=ax<=radius and ay<=radius or links[dx] and ay<=radius or
                            links[dy] and ax<=radius or links[dx+dy] and math.abs(ax-ay)<=radius
                        line[px]=painted and fill or base
                    end
                    table.insert(row[py],table.concat(line))
                end
            end
        end
        for py=1,step do rows[#rows+1]=table.concat(row[py]) end
    end
    p.left=x0;p.top=y0;p.width=n;p.dirty=false
    return table.concat(rows)
end
local function select_tile(p,key)
    p.selected=key
    if p.zoom then p.zoom=key;p.dirty=true end
end
function M.act(a,action,n,x,y)
    local p=a.topic.network
    if action=="path_zoom" then
        if p.zoom then p.zoom=nil else p.zoom=p.selected or W.center end
        p.dirty=true
    elseif action=="path_group" then
        local list=p.groups[n]
        if #list==0 then return end
        for i,k in ipairs(list) do
            if k==p.selected then return select_tile(p,list[i%#list+1]) end
        end
        select_tile(p,list[1])
    else
        local px=(x-p.mx)/p.step+p.left-.5
        local py=(y-p.my)/p.step+p.top-.5
        local closest,limit=nil,max(.6,(24/p.step)^2)
        local range=math.ceil(math.sqrt(limit))
        for j=max(p.top,floor(py)-range),min(p.top+p.width-1,floor(py)+range) do
            for i=max(p.left,floor(px)-range),min(p.left+p.width-1,floor(px)+range) do
                local k=W.key(i,j)
                local d=(i-px)^2+(j-py)^2
                if p.cells[k] and d<=limit then closest=k;limit=d end
            end
        end
        if closest then select_tile(p,closest) else a:toast("Tap a path or a coloured square") end
    end
end
function M.draw(a,x,y,w,h)
    local u,s,r=a.ui,a.s,a.topic
    local p=r.network or collect(s,r)
    if not p.version or a.pathTexture~=p.version or p.dirty then
        local data=texture(s,p)
        if not a.pathTexture then
            local ok,why=gui.new_texture("pathmap",size,size,"rgba",data,true)
            assert(ok,tostring(why))
        else gui.set_texture_data("pathmap",size,size,"rgba",data,true) end
        a.pathTexture=(a.pathTexture or 0)+1
        p.version=a.pathTexture
    end
    local d=min(w*.535,h-122)
    local left,top=x+26,y+101
    p.mx=left;p.my=top+u.dy;p.step=d/p.width
    B.card(u,left+d/2,top+d/2,d+9,d+9,B.dark,B.brass)
    u:box("pathmap",left+d/2,top+d/2,d,d)
    u:hit("path_pick",left+d/2,top+d/2,d,d)
    local l=left+d+25
    local width=x+w-24-l
    local mid=l+width/2
    local key=p.selected
    u:text("Path network",l,top+13,30,B.light,"serif","left",width-108)
    u:text(C.units(r.laid,"tile"),l+width,top+13,21,B.sub,"bold","right",107)
    for i,list in ipairs(p.groups) do
        local cy=top+65+(i-1)*55
        B.card(u,mid,cy,width,50,key and p.cells[key]==i and B.mid or B.base,B.edge)
        u:rect(l+28,cy,30,30,"294532",1,5)
        u:rect(l+28,cy,20,20,colors[i],1,3)
        u:text(names[i],l+55,cy,22,B.text,"bold","left",width-159)
        u:text(#list,l+width-45,cy,21,B.sub,"bold","right",58)
        if #list>0 then
            u:icon("next",l+width-20,cy,21,B.gold)
            u:hit("path_group:"..i,mid,cy,width,54)
        end
    end
    local by=y+h-59
    if key then
        local tx,ty=W.xy(key)
        local px,py=left+(tx-p.left+.5)*p.step,top+(ty-p.top+.5)*p.step
        local a1=max(16,p.step)
        for _,color in ipairs({"16271F","FFFFFF"}) do
            local line=color=="FFFFFF" and 2 or 5
            for _,v in ipairs({-1,1}) do
                u:rect(px+v*a1/2,py,line,a1+line,color)
                u:rect(px,py+v*a1/2,a1+line,line,color)
            end
        end
        local date=W.formed(s,key)
        local label=date and "Formed "..C.date({day=date}) or p.cells[key]==1 and "Old path" or "Worn grass"
        u:text(floor(W.bonus(s,s.tracks[key])*100+.5).."% faster",mid,by-211,28,B.green,"bold",nil,width)
        u:text((s.map.tiles[key].far and "Far bank" or "Home bank").."   ·   "..tx..", "..ty,mid,by-164,25,B.text,"bold",nil,width)
        u:text(label,mid,by-129,21,B.sub,"regular",nil,width)
        u:text("Tap a path or browse by colour.",mid,by-72,20,B.sub,"regular",nil,width)
        B.button(a,"path_zoom",l+width*.225,by,width*.45,65,p.zoom and "All paths" or "Zoom",p.zoom and "minus" or "plus")
        B.button(a,"look:"..key,l+width*.74,by,width*.52,65,"Find","target","green")
    else
        u:wrap("Busy routes become paths as people walk them. Come back after a few days to see the first tracks.",mid,by-157,width-28,23,B.sub,"regular","center",4,29)
    end
end
return M
