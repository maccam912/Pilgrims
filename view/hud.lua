local B=require("view.widgets")
local V=require("sim.wards")
local Survey=require("view.survey")
local Valley=require("view.valley")
local G=require("sim.game")
local W,C,D,E,S=G.world,G.core,G.data,G.work,G.story
local H={}
local Jobs=require("view.occupations")
local Draw=require("view.draw")
local min,max,floor,ceil=math.min,math.max,math.floor,math.ceil
local function inspector_width(u) return min(432,u.w*.37) end

function H.banner_space(a)
    local u=a.ui
    if a.page then return u.w/2,u.w-2*u.pad end
    if a.sel and not a.tool then
        local right=u.w-inspector_width(u)-16
        return right/2,right-2*u.pad
    end
    return u.w/2,u.w-2*(u.pad+108)
end

function H.news(a)
    local u,rows=a.ui,a.bulletin
    local width=280
    for _,row in ipairs(rows) do width=max(width,Draw.width(row.text,22,"bold")+96) end
    local x,limit=H.banner_space(a)
    width=min(width,limit)
    local y=u.h-u.bottom-145
    local extra=(#rows-1)*40
    u.opacity=min(1,a.flash*4.2)
    B.card(u,x,y-extra/2,width,62+extra,B.dark,B.brass,.98,12)
    for i,row in ipairs(rows) do
        local yy=y-extra+(i-1)*40
        u:icon(row.icon,x-width/2+39,yy,36)
        u:text(row.text,x-width/2+70,yy,22,B.light,"bold","left",width-92)
    end
    u.opacity=1
end

function H.top(a)
    local s,u=a.s,a.ui
    local w=u.w-u.pad*2
    local y=u.top+38
    local wide=w>=1240
    local dw=wide and 236 or 206
    local dd=wide and 226 or 208
    local weather=({"leaf","sun","autumn","snow"})[C.season(s)]
    local glyph=s.weather==1 and "rain" or (s.weather==7 or s.weather==11) and "wind" or s.weather>=8 and "snow" or weather
    local x=u.pad
    B.card(u,x+dw*.5,y,dw,76,B.ink,B.brass,.973,14)
    u:icon(glyph,x+37,y,41,s.temp<2 and "245677" or B.gold)
    u:text(D.seasons[C.season(s)].."  "..(s.day%24+1),x+72,y-15,24,B.text,"bold","left",dw-80)
    u:text("Year "..C.year(s).."  ·  "..s.temp.."°C",x+72,y+14,20,B.sub,"regular","left",dw-81)
    u:hit("calendar",x+dw/2,y,dw,77)
    x=x+dw+12
    local list={
        {"people",#s.people.."/"..C.beds(s),"work",#s.people>C.beds(s)},
        {"food",floor(C.food(s)),"food",C.days(s)<9},
        {"firewood",floor(s.stock.firewood),"stock:firewood",s.stock.firewood<25},
        {"log",floor(s.stock.log),"stock:log",s.stock.log<10},
        {"stone",floor(s.stock.stone),"stock:stone",s.stock.stone<3},
        {"tools",floor(s.stock.tools),"stock:tools",s.stock.tools<2},
        {"heart",floor(s.mood).." %","mood",s.mood<36}
    }
    local inner=w-dw-dd-24
    B.card(u,x+inner/2,y,inner,76,B.ink,B.edge,.97,14)
    u:hit("resource_panel",x+inner/2,y,inner,77,"noop")
    local frac=(inner-14)/7.42
    for i,v in ipairs(list) do
        local width=frac*(i==1 and 1.29 or i==7 and 1.13 or 1)
        local cx=x+width*.5+7
        if i>1 then u:rect(x+7,y,1.4,41,B.edge,.72) end
        local color=v[4] and B.red or B.text
        if frac>=89 then
            local icon=min(46,frac*.435)
            u:icon(v[1],x+17+icon/2,y,icon)
            u:text(v[2],x+width-4,y+1,26,color,"bold","right",width-icon-26)
        else
            u:icon(v[1],cx,y-14,36)
            u:text(v[2],cx,y+20,21,color,"bold","center",width-7)
        end
        u:hit(v[3],cx,y,width-1,76)
        x=x+width
    end
    x=u.w-u.pad-dd
    B.card(u,x+dd/2,y,dd,76,B.ink,B.edge,.97,14)
    local pause=a.speed==0
    B.button(a,"pause",x+38,y,62,62,false,pause and "play" or "pause",pause and "gold" or "plain")
    B.button(a,"speed",x+dd/2+1,y,dd-145,62,(pause and a.before or a.speed).."×",nil,"plain")
    u:rect(x+dd-73,y,1.5,43,B.edge,.71)
    B.button(a,"menu",x+dd-37,y,62,62,false,"menu","plain")
end
local function advisor(a)
    local s,u=a.s,a.ui
    local y=u.top+116
    local x=u.pad
    local c=S.chapter(s)
    if c and a.settings.advice then
        local width=math.min(418,u.w*.34)
        B.card(u,x+width*.5,y,width,59,B.ink,"8C744B",.94)
        u:icon(c.icon,x+33,y,48)
        u:text(c.tip,x+63,y,21,B.light,"bold","left",width-103)
        u:icon("next",x+width-22,y,22,B.gold)
        u:hit("charter",x+width*.5,y,width,63)
    elseif not c and a.settings.advice then
        local current=G.projects.chapter(s)
        local width=math.min(372,u.w*.314)
        B.card(u,x+width*.5,y,width,59,B.ink,"8C744B",.94)
        local key,icon,name,count="roads","chart","Lantern Roads",s.realm.founded.." / 13"
        local q=s.realm.journey
        if current then
            key,icon,name,count="projects",current.icon,current.name,(s.chapterwork.stage+1).." / 6"
        elseif q then
            local trip=G.crossing.trips[q.trip]
            key,icon,name,count="resume_relay","lantern",trip.name,#q.route.." / "..trip.stops
        elseif s.realm.founded==#G.realm.lands then
            key,icon,name,count="high","lantern","High council",G.crossing.invited(s,4).." / 13"
        end
        u:icon(icon,x+31,y,40)
        u:text(name,x+62,y,21,B.light,"bold","left",width-139)
        u:text(count,x+width-18,y,19,B.gold,"bold","right")
        u:hit(key,x+width*.5,y,width,62)
        if key~="roads" then B.button(a,"roads",x+width+44,y,67,59,false,"chart") end
    end
    if s.research then
        local t=D.tech[s.research.id]
        local progress=C.research_progress(s,a.part)
        local width=min(378,u.w*.34)
        local yy=a.settings.advice and y+70 or y
        B.card(u,x+width/2,yy,width,65,B.ink,B.brass,.97)
        u:icon("book",x+33,yy,45)
        u:text(t.name,x+63,yy-10,21,B.text,"bold","left",width-158)
        u:text(a.speed==0 and "Paused" or floor(progress*100).."%",x+width-20,yy-10,19,B.gold,"bold","right")
        B.progress(u,x+width/2+21,yy+12,width-84,12,progress,B.green)
        u:hit("examine:"..t.id,x+width/2,yy,width,65)
    end
    local warnings=a.warnings or {}
    local item=warnings[1]
    if item then
        local more=#warnings>1
        local width=more and 312 or 272
        local r=u.w-u.pad
        u:box("key_wax",r-width*.5,y,width,57,nil,.987,12)
        u:icon(item.icon,r-width+28,y,34)
        u:text(item.text,r-width+56,y,21,"FFE3C2","bold","left",width-(more and 121 or 76))
        if more then
            u:rect(r-54,y,1.5,29,B.bronze,.65)
            u:text("+"..(#warnings-1),r-32,y,19,B.cream,"bold",nil,35)
        end
        u:hit("warnings",r-width*.5,y,width,63)
    end
    local q=s.almanac.front
    if q then
        local v=G.almanac.turns.byid[q.id]
        local yy=item and y+67 or y
        local r=u.w-u.pad
        local width=math.min(370,u.w*.32)
        local wait=s.day<q.start
        B.card(u,r-width*.5,yy,width,58,B.ink,wait and B.gold or B.edge,.96)
        u:icon(v.icon,r-width+34,yy,41)
        u:text(v.title,r-width+66,yy,20,B.light,"bold","left",width-168)
        u:text((wait and "In " or "")..(wait and q.start-s.day or q.finish-s.day).." d",r-18,yy,19,wait and B.gold or B.aqua,"bold","right",88)
        u:hit("almanac:1",r-width*.5,yy,width,61)
    end
    if a.speed==0 then
        u:box("key_wax",u.w/2,y-8,71,64,nil,.96,12)
        u:icon("pause",u.w/2,y-8,34,B.cream)
        u:hit("pause",u.w/2,y-8,81,64)
    end
end
local commands={{"build","tool_build",85},{"mark","axe",76},{"road","tool_road",82},{"work","people",78},
    {"stores","tool_stores",82},{"council","tool_council",82},{"trade","tool_trade",83},{"map","tool_map",85}}
local function toolbar(a)
    local u=a.ui
    local y=u.h-u.bottom-48
    local width=min(988,u.w-2*u.pad-14)
    local seg=(width-30)/#commands
    local x=u.w/2-width/2+15
    u:box("panel_oak",u.w/2,y+4,width+4,97,"481C07",.82,19)
    u:box("panel_oak",u.w/2,y,width,99,nil,1,19)
    u:hit("toolbar",u.w/2,y,width,99,"noop")
    for i,row in ipairs(commands) do
        local cx=x+seg*(i-.5)
        if i>1 then
            u:rect(cx-seg*.5,y,2,57,"321609",.91)
            u:rect(cx-seg*.5+2,y,1.5,57,B.bronze,.57)
            u:box("lozenge",cx-seg*.5+1,y,8,12,B.bronze,.83)
        end
        local down=B.down(a,row[1])
        local size=row[3]*(down and .9 or 1)
        local py=y+(down and 3 or -1)
        u:box("glow",cx,py,seg*1.23,118,"FFC65B",down and .93 or .32)
        if row[2]=="axe" or row[2]=="people" then u:icon(row[2],cx,py,size)
        else u:stamp(row[2],cx,py,size) end
        if row[1]=="build" and a.s.blueprint then
            local p=a.s.blueprint
            local ready=E.available(a.s,p.id) and W.allowed(a.s,p.id,p.k)
            u:box("coinback",cx+31,y-23,41,41,ready and "A0D26D" or B.cream)
            u:icon(ready and "check" or "flag",cx+31,y-23,28,ready and B.green or B.gold)
        end
        if row[1]=="work" and a.s.promise then
            local q=a.s.promise
            local d=G.keepsakes.books[q.skill]
            local v=G.keepsakes.story(a.s,q.skill,q.path)
            local days,n,ready=G.keepsakes.progress(a.s)
            u:box("coinback",cx+31,y-23,43,43,ready and "A0D26D" or B.cream)
            u:icon(d.icon,cx+31,y-23,38)
            B.progress(u,cx,y+35,84,10,(min(1,days/d.days)+min(1,n/v.need))*.5,"A3DF69")
        end
        if row[1]=="stores" and a.s.workorder then
            local q=a.s.workorder
            u:box("coinback",cx+32,y-23,42,42,B.cream)
            u:icon(q.id,cx+32,y-23,35)
            B.progress(u,cx,y+35,84,10,q.done/q.amount,"A3DF69")
        end
        u:hit(row[1],cx,y,seg-2,94)
        if row[1]=="work" and a.s.promise then
            local q=a.s.promise
            u:hit("keepsake:"..q.skill,cx+31,y-23,54,54,nil,nil,G.keepsakes.books[q.skill].name)
        end
    end
end
local function tools(a)
    local u,s=a.ui,a.s
    local w=min(1030,u.w-2*u.pad)
    local h=106
    local y=u.h-u.bottom-h/2
    local x=(u.w-w)/2
    local id=a.tool
    B.card(u,x+w*.5,y,w,h,B.ink,B.brass,.982,14)
    u:hit("placement",x+w/2,y,w,h,"noop")
    B.button(a,"cancel",x+45,y,60,69,false,"x","plain")
    if id=="survey" then Survey.bar(a,x,y,w)
    elseif id=="mark" or id=="road" then
        local harvest=id=="mark"
        local n=#s.orders
        if harvest then
            local t=a.touch and a.touch.harvest
            local note="Tap or brush trees, rocks and ruins. Start on a mark to erase."
            if t then
                note=t.count==0 and (t.reason or "Brush over trees, rocks or ruins.")
                    or (t.mark and "Mark " or "Unmark ")..C.units(t.count,"tile").." on release"
            end
            u:icon("axe",x+117,y,68)
            u:text("Gather resources",x+172,y-19,28,B.light,"serif","left")
            u:text(note,x+172,y+19,21,B.sub,"regular","left",w-415)
            u:text(n.." marked",x+w-259,y-18,22,B.gold,"bold","right")
        else
            local undo=a.strokes or s.lastPath and next(s.lastPath)
            local t=a.touch and a.touch.stroke
            local note=t and ((t.lay and "Lay " or "Lift ")..C.units(t.count,"tile").." on release")
                or "Draw on land. Drag from a path to erase."
            B.button(a,"pathbook",x+195,y-16,210,53,"Path book","tool_road")
            u:text(note,x+96,y+27,21,B.sub,"regular","left",w-(undo and 657 or 536))
            B.button(a,"survey",x+w-321,y,186,69,"Connect","target","green")
            if undo then B.button(a,a.strokes and "brush_undo" or "survey_undo",x+w-485,y,115,69,"Undo") end
        end
        u:stamp("tool_sign",x+w-111,y,B.down(a,"finish") and 75 or 89)
        u:hit("finish",x+w-111,y,174,88)
    else
        local d=D.building[id]
        u:figure(B.source(id,a.methods.field or "roots"),x+114,y,79)
        local missing,shortfall
        local ok,text=false,"Tap a clear tile"
        if d.site and not a.sel then text="Find "..W.land.sites[d.site].name:lower()
        elseif not a.sel then
            if id=="fish" then text="Tap a bank. Keep piers over 4 tiles apart."
            elseif id=="forester" then
                text=a.methods.forester==2 and "Choose open ground with room to plant" or "Build near unmarked trees"
            elseif d.terrain=="bank" then text="Tap a highlighted bank tile"
            elseif id=="bridge" then text="Tap the river to preview both landings"
            elseif d.terrain=="wood" then text="Choose a tile near trees"
            elseif d.terrain=="ore" or d.terrain=="stone" then text="Tap near a matching outcrop" end
        else
            ok,text=W.allowed(s,id,a.sel,a.methods[id])
            if ok and id=="bridge" then
                text="Spans "..C.units(#W.span(s,a.sel).tiles,"river tile").."\nOne order for both banks"
            elseif ok and a.coverage then
                local r=a.coverage
                local first=r.residents==0 and "No residents in reach" or C.units(r.residents,"resident").." in reach"
                local gain=r.added==0 and (r.residents>0 and "All already served" or "Try near homes")
                    or r.added.." new  ·  +"..r.points.." morale"
                if text=="Clear tree" then first=C.units(r.residents,"resident").." · Clear tree" end
                text=first.."\n"..gain
            elseif ok and d.beds then
                local market=W.service(s,a.sel,"market")
                local well=W.service(s,a.sel,"well")
                local access=market and well and "Well and market nearby" or well and "Well nearby"
                    or market and "Market nearby" or "No well or market nearby"
                text=text=="Open ground" and access or text.."\n"..access
            elseif ok and (id=="mine" or id=="quarry" or d.terrain=="wood") then
                local _,cost=W.depot(s,a.sel)
                text=text..string.format("\n%.1f days to storage",cost/D.ticks)
            end
            if ok then
                local can,why,item=E.available(s,id)
                if not can then
                    ok=false;missing=item
                    if item and text~="Open ground" then shortfall=why else text=why end
                end
            end
        end
        -- Leave room for both the site forecast and a material shortage.
        local costWidth=min(236,max(154,w-794))
        local left,width=x+202+costWidth,w-497-costWidth
        if d.recipes and #d.recipes>1 and not text:find("\n") and (ok or not a.sel) then
            local method=d.recipes[G.supply.initial(id,a.methods[id])].label
            text=text=="Open ground" and method or method.."\n"..text
        end
        local lead=text:match("^(.-) · ")
        if lead and not text:find("\n") and Draw.width(lead,22,"bold")<=width and Draw.width(text,22,"bold")>width then
            text=text:gsub(" · ","\n",1)
        end
        local title=id=="field" and D.item[a.methods.field or "roots"].name.." field" or d.name
        u:text(title,x+166,y-20,29,B.light,"serif","left",costWidth)
        B.cost(u,d.cost,x+166,y+19,costWidth,31,s)
        u:rect(left-20,y,1.5,70,B.edge,.81)
        local color=ok and B.green or shortfall and B.text or a.sel and B.red or B.sub
        u:wrap(text,left,y-(shortfall and 25 or 12),width,22,color,"bold","left",2,25)
        if shortfall then u:text(shortfall,left,y+25,20,B.red,"bold","left",width) end
        if id=="hamlet" then B.button(a,"hamlet_map",x+w-236,y,60,66,false,"tool_map","select")
        elseif d.site then B.button(a,"next_site",x+w-236,y,60,66,false,"compass","select")
        else B.button(a,"repeat",x+w-236,y,60,66,false,"loop",a.repeatBuild and "select" or "plain") end
        if ok and not a.camera.goal and not Valley.site_visible(a) then
            B.button(a,"frame_site",x+w-111,y,185,69,"View site","target","green")
        elseif missing then
            B.button(a,"materials",x+w-111,y,185,69,"Materials",missing,"green")
        else
            B.button(a,"place",x+w-111,y,185,69,"Build","check",ok and "gold" or "muted")
        end
    end
end
local tasks={tree="cut logs",stone="gather stone",ore="dig iron ore",ridge="carve steps",ruin="search the ruin"}
local function order_panel(a,o,x,y,w,h)
    local s,u=a.s,a.ui
    local cx=x+w*.5
    local p
    for _,worker in ipairs(s.people) do
        if worker.job==-o.k and not worker.away then p=worker;break end
    end
    local action,caption,icon,arg
    if p then
        u:icon(G.homes.portrait(s,p),x+68,y+165,87)
        u:text(p.name,x+121,y+148,25,B.text,"serif","left",w-148)
        u:text(p.drop and "Finishing a delivery" or Jobs.current(s,p),x+121,y+184,21,B.sub,"regular","left",w-148)
        action,caption,icon="watch:"..p.id,"Follow","target"
    else
        local note
        note,action,caption,icon,arg=G.outlook.crew_advice(s,tasks[o.kind],o)
        if action=="look:"..o.k then action,caption,icon="work","Jobs","people" end
        u:wrap(note,x+23,y+126,w-46,22,B.sub,"regular","left",4,27)
    end
    local done=1-o.remaining/E.gather_days(o.kind)
    local phase=o.kind=="ridge" and "Carving steps" or o.pave and "Clearing the path" or o.kind=="ruin" and "Searching" or "Gathering"
    u:text(phase.."  ·  "..floor(done*100).."%",cx,y+264,23,B.text,"bold","center",w-46)
    B.progress(u,cx,y+302,w-55,17,done,B.green)
    B.button(a,"mark_one",cx-w*.228,y+h-55,w*.432,67,"Cancel order",false,"red")
    B.button(a,action,cx+w*.223,y+h-55,w*.436,67,caption,icon,"green",arg)
end
local function inspector(a)
    local u,s,k=a.ui,a.s,a.sel
    local b=s.map.build[k]
    local t=s.map.tiles[k]
    local w=inspector_width(u)
    local order=s.map.queue[k]
    local h=b and min(u.h-119,555) or order and 431 or 318
    local pathTile=not b and not order and (s.roads[k] or (s.tracks[k] or 0)>=W.faint_marks or G.paths.kept(s,k))
    if pathTile then h=h+73 end
    local x=u.w-u.pad-w
    local y=u.top+94
    local cx=x+w/2
    B.card(u,cx,y+h/2,w,h,B.ink,B.brass,.978,16)
    u:hit("inspector",cx,y+h/2,w,h,"noop")
    B.button(a,"cancel",x+w-39,y+38,56,59,false,"x","plain")
    if not b then
        if t.site then
            local spec=W.land.sites[t.site]
            u:icon(t.site,x+58,y+53,75)
            u:text(spec.name,x+107,y+44,30,B.text,"serif","left",w-164)
            u:text(W.distance(k,W.center).." tiles from the hall",x+108,y+78,18,B.gold,"bold","left")
            u:wrap(spec.text,x+23,y+125,w-46,21,B.sub,"regular","left",4,26)
            B.button(a,"survey_to",x+57,y+h-52,72,67,false,"path")
            B.button(a,"at_site:"..spec.works,cx+43,y+h-52,w-126,67,D.building[spec.works].name,spec.works,"gold")
            return
        end
        local ids={tree="fir1",stone="boulder",ore="ironstone",ridge="ridge",ruin="ruin",sapling="fir2",water="fish"}
        local msgs={tree={"Woodland","Clearing woodland reduces forage and game nearby. A forester can plant new trees."},
            stone={"Stone outcrop","Gather the stone once or keep it to supply a nearby quarry."},
            ore={"Iron outcrop","Dig up the ore once or keep it to supply a nearby iron mine."},
            ridge=s.roads[k] and {"Carved pass","Steps cross this ridge. A quarry can still use the cliffs. Drag from a path to remove them."} or
            {"Rocky ridge","A quarry can work these cliffs. Learn Cobbled paths to cut steps for one tool."},
            ruin={"Trail ruin","A gathering party can search the ruins for a cache and knowledge."},
            water={"River","Choose a bank for fishing and sawmills. A single bridge will span the channel."},
            sapling={"Sapling","This young tree will mature in "..C.units((t.grows or s.day)-s.day,"day").."."}}
        local info=msgs[t.kind] or {t.bank and "Riverbank" or "Meadow","Open land. Tap Build to choose a structure for this spot."}
        local marks=s.tracks[k] or 0
        local track=not t.kind and (marks>=W.faint_marks or marks<0)
        if not t.kind then
            if s.roads[k] then
                local day=W.formed(s,k)
                local origin=day and "Foot traffic formed this path on "..C.date({day=day}).."."
                    or "Busy routes become paths on their own."
                info={s.tech.roads and "Cobbled path" or "Dirt path",origin.." Lift the path to keep the ground clear."}
            elseif marks<0 then
                info={"Kept clear","Foot traffic and surveys leave this tile clear. Allow paths again or draw one here by hand."}
            elseif track then
                info={"Worn grass","If people keep walking here, a faster path will form. Unused tracks fade away."}
            end
        end
        if order and order.pave then
            info={"Path on order"}
        end
        local protected=not order and W.protected(s,k)
        local pinned=not protected and (t.kind=="ore" or t.kind=="stone") and W.pinned_outcrop(s)==k
        if protected then info[2]="The last outcrop for the "..D.building[protected.type].name:lower()..". Its workers will keep gathering here." end
        if pinned then info[2]="Your pinned "..D.building[s.blueprint.id].name:lower().." needs this last outcrop. If you gather it, you'll need a new site." end
        u:icon(ids[t.kind] or (s.roads[k] or track) and "path" or "leaf",x+58,y+53,68,not ids[t.kind] and B.green or nil)
        u:text(info[1],x+107,y+44,30,B.text,"serif","left",w-164)
        local detail=t.wet and C.units(#W.span(s,k).tiles,"tile").." across" or select(2,W.survey(s,k,"field"))
        if t.kind=="ruin" then detail=C.units(E.gather_days(t.kind),"worker-day").." to search"
        elseif E.gather_yield(t.kind) then detail="Yields "..C.items(E.gather_yield(t.kind))
        elseif order and order.pave then detail="Cancel to recover 1 tool"
        elseif t.kind=="ridge" and not s.roads[k] then detail="Stone for a nearby quarry"
        elseif track and marks>=W.path_marks then detail="Forms at dawn"
        elseif track and marks>0 then detail="Path forming   ·   "..math.floor(marks*100/W.path_marks).."%"
        elseif s.roads[k] then detail=math.floor((1-W.road_cost(s))*100+.5).."% less travel time" end
        u:text(detail,x+108,y+78,18,B.gold,"bold","left")
        if order then return order_panel(a,order,x,y,w,h) end
        u:wrap(info[2],x+23,y+127,w-46,22,B.sub,"regular","left",4,28)
        if pathTile then B.button(a,"path_map",cx,y+h-128,w-40,62,"Path map","tool_map","green") end
        if t.wet then
            B.button(a,"build_here",cx,y+h-52,w-40,67,"Plan bridge","bridge","gold")
            return
        end
        local can=E.gather_yield(t.kind)
        if t.kind=="ridge" and not can then
            if marks<0 then
                B.button(a,"toggle_track",cx,y+h-52,w-40,67,"Allow steps","path","gold")
                return
            end
            B.button(a,s.roads[k] and "road" or "survey_to",cx,y+h-52,w-40,67,
                s.roads[k] and "Edit paths" or "Survey steps","path","gold")
            return
        end
        if protected then
            B.button(a,"look:"..protected.k,cx,y+h-52,w-40,67,"Visit worksite",protected.type,"gold")
            return
        end
        if pinned then
            B.button(a,"mark_one",cx-w*.236,y+h-52,w*.44,67,"Gather","axe")
            B.button(a,"blueprint",cx+w*.222,y+h-52,w*.45,67,"Pinned site","flag","gold")
            return
        end
        if track or s.roads[k] then
            B.button(a,s.roads[k] and "lift_path" or "toggle_track",cx-w*.23,y+h-52,w*.44,67,
                s.roads[k] and "Lift path" or marks<0 and "Allow path" or "Keep clear")
            B.button(a,"build_here",cx+w*.23,y+h-52,w*.44,67,"Build here","build","gold")
            return
        end
        B.button(a,can and "mark_one" or "build_here",cx,y+h-52,w-40,67,
            can and (t.kind=="ruin" and "Search ruin" or "Gather") or "Build here",
            can and "axe" or "build","gold")
        return
    end
    local d=D.building[b.type]
    local outpost=b.type=="hamlet"
    u:figure(outpost and G.hamlets.figure(b) or B.source(b.type,b.crop),x+67,y+70,99)
    local title=outpost and G.hamlets.name(s,b) or b.type=="field" and D.item[b.crop].name.." field" or d.name
    u:text(title,x+130,y+52,31,B.text,"serif","left",w-186)
    local wait,missing,reserved,need=E.block(s,b)
    local state=not b.done and "Construction" or wait or (d.jobs>0 and (b.staff>0 and "Working" or "Needs workers") or d.beds and (b.residents or 0).." / "..d.beds.." beds filled" or "In service")
    if outpost then state=G.hamlets.status(s,b) end
    if d.ward then state=V.status(s,b,C) end
    local span=b.type=="bridge" and W.span(s,b.k)
    local desc=C.building_description(s,b.type)
    local forestry,advice=G.supply.forester(s,b,wait)
    if forestry then state,desc=forestry,advice end
    if not b.done and d.recipes and #d.recipes>1 then
        state="Building  ·  "..d.recipes[b.recipe].label
    end
    if b.type=="field" then
        local sow=G.crops.sowing_days(s,b)
        if sow==0 or b.harvest>=1 or s.day%96>=72 then
            desc="Farmers will return in spring. Choose the next crop here or set a rotation in the Farm book."
        elseif sow then
            desc="Finish sowing by Summer 12. "..(b.sown>0 and "Changing the crop now affects next spring." or "Once sowing starts, this year’s crop is set.")
        elseif b.growth<1 then
            desc="Farmers can work elsewhere while the crop grows. They’ll return for the harvest."
        else
            desc="Pick the crop before the first frost in "..C.units(72-s.day%96,"day")..". Leave room in storage."
        end
    end
    local delivery=outpost and b.journey
    local stopped=delivery and not s.map.roadsHome[b.k]
    local campus=b.done and (b.type=="school" or b.type=="college")
    if campus then
        desc=b.type=="school" and "A school adds two seats. Teachers earn knowledge and help children practise a trade."
            or "A college adds four seats. Each seminar uses one folio and gives students 10 practice."
    end
    if reserved then
        desc=floor(s.stock[reserved]).." in store. Lower the reserve from "..C.reserve(s,reserved).." to "..
            floor(s.stock[reserved]-need).." to free "..C.amount(reserved,need).."."
    end
    if delivery then
        desc=stopped and "The cart will resume its trip when the path reopens. Check for unfinished work or a missing link."
            or "The cart travels four tiles a day. Payment arrives when it reaches the settlers' hall."
    end
    if not b.done and d.beds and b.staff==0 then
        state="No crew"
        desc=b.priority and "Other urgent sites and starred jobs can take every builder. Check jobs or reserve more hands in Policies."
            or "Make urgent to move this home ahead of ordinary construction. Reserve more hands in Policies."
    end
    local obstacle,visit,connection
    if span then
        state=(b.done and "Open" or "Building").."   ·   "..C.units(#span.tiles,"river tile")
        desc=b.done and "People and freight can cross here. A path to the far bank can speed up deliveries."
            or "Builders work from the home bank. The crossing opens when the last planks are in place."
        if b.done then
            for _,k in ipairs({span.near,span.far}) do
                local t=s.map.tiles[k]
                local side=k==span.near and "home" or "far"
                if t.kind=="ruin" then
                    obstacle,visit=k,"Find ruins"
                    desc="People can cross. Search the ruins on the "..side.." bank to make room for a cart path."
                    break
                elseif t.kind=="sapling" then
                    obstacle,visit=k,"Find sapling"
                    desc="People can cross. The sapling on the "..side.." bank can be cleared in "..C.units((t.grows or s.day)-s.day,"day").."."
                    break
                elseif G.paths.kept(s,k) then
                    obstacle,visit=k,"View landing"
                    desc="The "..side.." landing is kept clear. Allow paths there before planning a route for carts."
                    break
                elseif W.site_landing(s,k) then
                    desc="A path across this landing keeps the "..W.land.sites[s.map.tiles[k].site].name:lower().." available for future work."
                end
            end
            if not obstacle then
                -- Recheck on a changed road network, not every rendered frame.
                local cache=a.bridgePath
                if not cache or cache.k~=b.k or cache.revision~=s.map.revision or cache.orders~=#s.orders then
                    cache={k=b.k,revision=s.map.revision,orders=#s.orders,
                        plan=G.paths.plan(s,W.center,span.far,true,b.k)}
                    a.bridgePath=cache
                end
                local p=cache.plan
                if p and p.add==0 then
                    local count=G.paths.waiting(s,p)
                    if count>0 then
                        connection="Check path work"
                        desc=C.units(count,"unfinished job").." on the path from the hall to the far bank."
                    else
                        local walked,roads=G.paths.existing(s,p)
                        connection="View hall path"
                        desc="The hall has a path across this bridge."
                        if walked>0 then desc=desc.." Foot traffic formed "..walked.." of "..roads.." path tiles." end
                    end
                end
            end
        end
    end
    local service=E.services[b.type]
    local serving=(d.ward or service) and V.active(s,b)
    local waiting=stopped or not serving and (wait or (not b.done or d.jobs>0) and b.staff==0)
    local product=b.done and E.product(s,b)
    local action,icon
    if reserved then
        action,icon="instructions:"..reserved,reserved
    elseif missing and G.supply.sources[missing] then
        action,icon="supply:"..missing,missing
    elseif wait=="Food storage full" then
        action,icon="food","food"
    elseif product and wait=="Stock target met" then
        action,icon="stock:"..product,product
    elseif wait=="Rock exhausted" then
        action,icon="find_rock:"..b.type,"target"
        state="Exhausted · Find site"
    end
    if action then
        local width=w-151
        B.card(u,x+128+width/2,y+97,width,44,B.base,B.edge)
        u:icon(icon,x+153,y+97,32)
        u:text(state,x+176,y+97,21,missing and B.red or B.gold,"bold","left",width-84)
        u:icon("next",x+w-43,y+97,19,B.gold)
        u:hit(action,x+128+width/2,y+97,width,55)
    else
        u:text(state,x+131,y+91,21,waiting and B.gold or B.green,"bold","left",w-158)
    end
    B.line(u,cx,y+128,w-39)
    u:wrap(desc,x+23,y+158,w-46,21,B.sub,"regular","left",3,25)
    local base=y+245
    if not b.done then
        u:text(b.staff>0 and C.units(b.staff,"builder").." assigned" or "Waiting for builders",cx,base+12,24,b.staff>0 and B.text or B.gold,"bold")
        B.progress(u,cx,base+52,w-70,18,1-b.remaining/b.work)
        u:text(C.units(ceil(b.remaining),"worker-day").." left",cx,base+87,21,B.sub)
        if b.type=="field" or d.recipes and #d.recipes>1 then
            local first=b.type=="field" and D.item[b.crop].name or d.recipes[b.recipe].label
            B.button(a,"recipe",cx-36,base+160,w-118,61,first,"loop","green")
            B.button(a,"priority",x+w-55,base+160,61,61,false,"star",b.priority and "gold" or nil)
        else
            B.button(a,"priority",cx,base+160,w-48,61,b.priority and "Urgent" or "Make urgent","star",b.priority and "select" or nil)
        end
    elseif span then
        B.button(a,"look:"..span.far,cx,base+33,w-48,64,"View far bank","target")
        if obstacle then
            B.button(a,"look:"..obstacle,cx,base+126,w-48,64,visit,visit=="Find ruins" and "ruin" or "target","green")
        else
            B.button(a,"survey_to",cx,base+126,w-48,64,connection or "Plan path from hall","path","green",span.far)
        end
    elseif outpost then
        if delivery then
            u:text(G.hamlets.offer(s,b).title,cx,base+18,24,B.text,"serif","center",w-54)
            B.progress(u,cx,base+50,w-60,14,b.journey,stopped and B.gold or B.green)
            B.button(a,"cart_view:"..b.source,cx,base+111,w-54,67,stopped and "Check route" or "Follow cart",
                stopped and "tool_road" or "cart","green")
        else
            u:figure(G.hamlets.figure(b),cx,base+77,151)
        end
        u:text(C.units(G.hamlets.houses(s,b),"resident").."    ·    "..C.units(b.sales[1]+b.sales[2],"delivery","deliveries"),cx,base+174,21,B.text,"bold")
    elseif d.jobs>0 then
        B.button(a,"less",x+54,base+19,65,61,false,"minus")
        B.button(a,"more",x+w-54,base+19,65,61,false,"plus")
        local assignment=b.want.." / "..d.jobs.." assigned"
        local working=wait and b.staff>0 and C.units(b.staff,"worker").." on shift" or b.staff.." working"
        if d.ward or service then
            assignment=b.want==0 and "Renewal off" or "Renewal on"
            working=serving and d.role.." released" or b.staff>0 and d.role.." working" or "No "..d.role:lower().." on duty"
        end
        u:text(assignment,cx,base+6,24,B.text,"bold",nil,w-184)
        u:text(working,cx,base+34,19,B.sub)
        local r=E.recipe(s,b)
        if r then B.progress(u,cx,base+60,w-56,9,E.progress(s,b),B.gold) end
        if d.ward then
            local _,why=V.survey(s,k,b.type,W)
            u:text(why,cx,base+78,21,B.gold,"bold",nil,w-39)
        elseif service then
            local cost=C.amount(service.good,1).." every "..C.units(service.days,"day")
            u:text(cost,cx,base+87,21,B.text,"bold",nil,w-39)
        elseif r then
            if forestry then
                u:text("No logs this shift",cx,base+91,21,B.sub)
            elseif next(r.need) then
                B.cost(u,r.need,cx-100,base+91,159,34,s,true)
                u:icon("arrow",cx-7,base+91,27,B.gold)
                B.cost(u,r.out,cx+91,base+91,150,34,nil,true)
            elseif next(r.out) then
                local _,note=W.survey(s,k,b.type)
                local source=note~="" and note or "Per load"
                u:text(source,x+21,base+91,20,B.sub,"regular","left",w-181)
                B.cost(u,r.out,x+w-92,base+91,145,33,nil,true)
            else u:text("Grow a fresh stand of trees",cx,base+91,21,B.sub) end
        elseif campus then
            local seminar=b.type=="college" and b.want>0 and (b.until_day or 0)>s.day
            local label=seminar and "Next seminar in "..C.units(b.until_day-s.day,"day")
                or (b.type=="college" and "Seminar" or "Lesson").."   "..floor(E.progress(s,b)*100).."%"
            u:text(label,cx,base+73,21,B.text,"bold",nil,w-52)
            B.progress(u,cx,base+100,w-60,12,seminar and 1-(b.until_day-s.day)/6 or E.progress(s,b),B.green)
        elseif b.type=="field" or b.type=="orchard" then
            local status=b.type=="orchard" and (s.day%96<48 and "Tending" or "Picking") or b.sown<1 and "Sowing" or b.growth<1 and "Growing" or "Harvesting"
            local f=b.type=="orchard" and (s.day%96<48 and b.care/9 or b.harvest) or b.sown<1 and b.sown or b.growth<1 and b.growth or b.harvest
            local label=status.."  "..floor(f*100).."%"
            if G.crops.sowing_days(s,b)==0 then
                label="Sowing missed";f=0
            elseif b.harvest>=1 or s.day%96>=72 then
                label="Picked "..G.crops.picked(b)
                f=b.harvest
            end
            u:text(label,x+24,base+85,21,B.text,"bold","left",w-211)
            B.progress(u,x+w-108,base+85,164,14,f)
        else u:text("Each shift serves the village",cx,base+90,21,B.sub) end
        local change=b.type=="field" or d.recipes and #d.recipes>1
        if d.ward then
            B.button(a,"ward:"..k,cx-36,base+159,w-118,62,"Services · Lv "..V.level(b),"scroll","green")
        elseif service then
            local id=service.good
            local label=D.item[id].name.."   ·   "..floor(C.spare(s,id)).." free"
            B.button(a,"supply:"..id,cx-36,base+159,w-118,62,label,id,"green")
        elseif campus then
            local n,seats=G.training.class(s)
            B.button(a,n>0 and "class_list" or "training:Wood",cx-36,base+159,w-118,62,
                "Training   "..n.." / "..seats,"school","green")
        elseif change then
            local label=b.type=="field" and D.item[G.crops.prepare(s,b)[1]].name or d.recipes[b.recipe].label
            if b.type=="field" and not G.crops.open(s,b) then label="Next spring  ·  "..label end
            B.button(a,"recipe",cx-36,base+159,w-118,62,label,"loop","green")
        else
            local _,cost=W.depot(s,k)
            u:text(string.format("Depot walk   %.1f days",cost/12),x+22,base+159,21,B.sub,"regular","left",w-118)
        end
        B.button(a,"priority",x+w-53,base+159,63,62,false,"star",b.priority and "gold" or nil)
    elseif a.coverage then
        local r=a.coverage
        u:figure(b.type,cx,base+25,102)
        u:text(C.units(r.residents,"resident").." in reach",cx,base+93,24,B.text,"bold",nil,w-40)
        local label=r.added==0 and "All also served elsewhere" or r.added.." rely on this "..d.name:lower()
        if r.residents==0 then label="Build homes nearby" end
        u:text(label,cx,base+130,21,B.sub,"regular",nil,w-40)
        u:text("Morale from this "..d.name:lower().."   +"..r.points,cx,base+169,22,B.green,"bold",nil,w-40)
    elseif d.beds then
        local i=0
        local residents=b.residents or 0
        for _,p in ipairs(s.people) do
            if p.home==k then
                local count=math.min(4,residents)
                local w1=(w-47)/count
                local yy=base+54+(residents>4 and math.floor(i/4)*77-24 or 0)
                u:icon(G.homes.portrait(s,p),x+24+w1*(i%4+.5),yy,math.min(76,w1-4))
                u:hit("person:"..p.id,x+24+w1*(i%4+.5),yy,w1,71)
                i=i+1
            end
        end
        if i==0 then u:text("Beds available",cx,base+60,22,B.sub) end
        B.button(a,"members:"..k,cx,base+174,w-48,59,"Household","people","green")
    else
        u:icon(b.type,cx,base+89,146)
    end
    local footer=y+h-51
    B.line(u,cx,footer-48,w-40)
    if b.type=="hall" then B.button(a,"council",cx,footer,w-41,64,"Council","book","gold")
    elseif delivery then B.button(a,"hamlet:"..b.source,cx,footer,w-41,64,"Hamlet","hamlet","green")
    elseif b.type=="camp" and s.trip then B.button(a,"trails",cx,footer,w-41,64,"Expedition","compass","green")
    elseif d.monument and b.done then B.button(a,"landmark",cx,footer,w-41,64,"Landmark","scroll","gold")
    elseif (b.type=="bridge" or b.type=="beacon") and b.done then B.button(a,"charter",cx,footer,w-41,64,"Charter","scroll","gold")
    else
        local act=d.ward and "districts" or b.type=="trade" and "trade" or b.type=="camp" and "trails" or b.type=="school" and "knowledge" or d.jobs>0 and "work" or "stores"
        local text=({trade="Trade",trails="Trails",knowledge="Learn",work="Jobs",stores="Stores",districts="Districts"})[act]
        B.button(a,"remove",cx-w*.208,footer,w*.488,62,b.done and "Dismantle" or "Cancel build",nil,"red")
        if not b.done and d.beds then
            B.button(a,"policy",cx+w*.258,footer,w*.391,62,"Policies","hall","green")
        elseif outpost then
            B.button(a,"hamlet:"..b.source,cx+w*.258,footer,w*.391,62,"Hamlet","hamlet","green")
        elseif b.done and (b.type=="field" or b.type=="orchard") then
            B.button(a,"farms",cx+w*.258,footer,w*.391,62,"Farm book",product,"green",b.k)
        elseif product then B.button(a,"supply:"..product,cx+w*.258,footer,w*.391,62,"Supply",product,"green",b.k)
        else B.button(a,act,cx+w*.258,footer,w*.391,62,text,nil,nil,act=="work" and b.k or nil) end
    end
end
function H.draw(a)
    local u=a.ui
    H.top(a)
    if a.tool then tools(a)
    elseif a.sel then inspector(a)
    else
        advisor(a);toolbar(a)
        local s=a.s
        local p=a.follow and C.getperson(s,a.follow)
        if p and not p.away and a.flash==0 then
            local x,y=u.w*.5,u.h-u.bottom-155
            local skill=G.keepsakes.place(s,p.id)
            local dest=a.destination
            local b=s.map.build[p.job]
            local order=p.job and p.job<0 and s.map.queue[-p.job]
            local k=dest and dest.k or p.drop or p.visit or b and b.k or order and order.k
            if b and b.type=="bridge" and k==W.span(s,b.k).near then k=b.k end
            B.card(u,x,y,706,87,B.ink)
            u:icon(G.homes.portrait(s,p),x-302,y,79)
            u:text(p.name,x-248,y-16,25,B.text,"serif","left",303)
            u:text(Jobs.current(s,p),x-248,y+17,20,B.sub,"regular","left",303)
            u:hit("person:"..p.id,x-146,y,410,88)
            if k then
                local label=dest and C.units(dest.count,"tile") or order and order.k==k and "Order" or "Site"
                B.button(a,"look:"..k,x+141,y,150,61,label,"target","green")
            end
            if skill then
                u:icon(G.keepsakes.books[skill].icon,x+250,y,61)
                u:hit("keepsake:"..skill,x+250,y,65,76,nil,nil,G.keepsakes.books[skill].name)
            end
            B.button(a,"unwatch",x+315,y,59,62,false,"x","plain")
        end
        if #s.map.hamlets>0 then
            local center=Valley.tile(a,u.w/2,u.h/2)
            local hall=s.map.build[a.tracking]
            if not hall then
                for _,b in ipairs(s.map.hamlets) do if W.within(b.k,center,9) then hall=b;break end end
            end
            if hall and a.tracking and hall.journey and a.flash==0 then
                local x,y=u.w*.5,u.h-u.bottom-155
                local path=s.map.roadsHome[hall.k]
                local _,_,_,_,_,pos=G.hamlets.track(s,hall,a.part)
                B.card(u,x,y,648,87,B.ink)
                u:icon("cart",x-271,y,76)
                u:text(G.hamlets.name(s,hall),x-221,y-16,25,B.text,"serif","left",246)
                u:text(G.hamlets.offer(s,hall).title,x-221,y+17,20,B.sub,"regular","left",246)
                u:text(G.hamlets.status(s,hall),x+140,y-15,22,B.green,"bold","center",208)
                B.progress(u,x+140,y+18,192,14,pos and pos/(#path-1) or hall.journey,B.green)
                u:hit("hamlet:"..hall.source,x-37,y,570,87)
                B.button(a,"unwatch",x+284,y,59,62,false,"x","plain")
            elseif hall then
                local x,y=u.w-u.pad-48,u.h-u.bottom-162
                u:stamp("seal_oak",x,y,91)
                u:icon("hamlet",x,y-2,65)
                u:hit("hamlet:"..hall.source,x,y,96,98,nil,nil,G.hamlets.name(s,hall))
            end
        end
    end
    if not a.sel or a.tool then
        local x=u.pad+33; local y=u.h-u.bottom-157
        for i,ic in ipairs({"eye","plus","minus","home"}) do
            local yy=y+(i-4)*71
            local key=i==1 and "cutaway" or "nav:"..ic
            local size=B.down(a,key) and 63 or 69
            u:stamp(i==1 and a.cutaway and "seal_pine" or "seal_oak",x,yy,size)
            u:icon(ic,x,yy,size*.51,B.cream)
            u:hit(key,x,yy,70,70)
        end
    end
end
return H
