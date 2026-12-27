-- Read one year at a time. Selecting a season filters the reasons on
-- the right, while the target on the left always covers the whole year.
local B=require("view.widgets")
local G=require("sim.game")
local D,C,P=G.data,G.core,G.prosperity
local floor,min=math.floor,math.min
local function status(r,now)
    if not now then
        if r.met then return "One prosperous year earned",B.green end
        return C.units(r.need,"day").." short of the goal",B.red
    end
    if r.met then return "Goal met  ·  Counts next spring",B.green end
    if r.possible then
        return "Need "..r.need.." of the next "..C.units(r.left,"day"),B.gold
    end
    return "Too few days left  ·  Try again in spring",B.red
end

local function calendar(a,x,y,w,r)
    local u=a.ui
    local bar=w-188
    local step=bar/D.season_length
    for i,t in ipairs(r.seasons) do
        local key="tally:"..i
        local yy=y+(i-1)*70
        local active=i==a.focus
        B.card(u,x+w/2,yy,w,61,(active or B.down(a,key)) and B.mid or B.base,active and B.gold or B.edge)
        u:text(D.seasons[i],x+14,yy,20,B.text,"bold","left",87)
        for j=1,D.season_length do
            local day=(i-1)*D.season_length+j
            local flag=r.marks[day]
            local future=day>r.elapsed
            local col=future and B.edge or flag==0 and B.green or flag and B.red or B.dull
            local height=future and 6 or flag==0 and 27 or flag and 17 or 10
            u:rect(x+104+step*(j-.5),yy,step-2,height,col,1,2)
        end
        local count=t.known>0 and (t.good.." / "..t.known) or "—"
        u:text(count,x+w-13,yy,19,t.known>0 and B.text or B.dull,"bold","right",66)
        if t.known+t.missing>0 then u:hit(key,x+w/2,yy,w,64) end
    end
end

local function targets(a,x,y,w,r)
    local s,u=a.s,a.ui
    local n,beds=#s.people,C.beds(s)
    local pct=floor(P.coverage*100).."%"
    local rows={
        {"people","At least "..P.population.." residents",n.." residents","policy"},
        {"cabin","A bed for each resident",beds.." beds for "..n,"housing"},
        {"food",pct.." of food needs",floor(s.fed*100).."% supplied","outlook:1"},
        {"firewood",pct.." of heating needs",floor(s.warm*100).."% supplied","outlook:2"},
        {"heart",P.morale.."% morale",floor(s.mood).."% morale","mood"}
    }
    if beds<n then
        local site=G.story.charter.housing(s)
        rows[2][4]=site and "look:"..site.k or "browse:cabin"
    end
    local selected=a.focus and D.seasons[a.focus] or "All seasons"
    B.small(u,x+7,y,selected:upper().."   ·   DAILY TARGET")
    u:text("DAYS SHORT",x+w-43,y,18,B.gold,"bold","right")
    for i,row in ipairs(rows) do
        local yy=y+60+(i-1)*79
        local count=r.missed[i]
        u:rect(x+w/2,yy,w,71,B.down(a,row[4]) and B.mid or B.base,1,10)
        u:icon(row[1],x+39,yy,54)
        u:text(row[2],x+82,yy-14,22,B.text,"bold","left",w-197)
        u:text("Now   ·   "..row[3],x+82,yy+15,19,B.sub,"regular","left",w-197)
        u:text(r.known==0 and "—" or count,x+w-61,yy,26,
            r.known==0 and B.dull or count>0 and B.red or B.green,"bold","right")
        u:icon("next",x+w-22,yy,21,B.gold)
        u:hit(row[4],x+w/2,yy,w,73)
    end
end

return function(a,goal)
    local u,s=a.ui,a.s
    local p=s.chapterwork
    local title=goal and ("CHAPTER "..a.topic.n.."   ·   "..goal.n.." / "..goal.need)
        or p.years.." earned"
    local x,y,w,h,cx=B.start(a,"Prosperous years",1082,676,"sun",title)
    local choices={"Year "..C.year(s).."  ·  Now"}
    for i=1,#(p.yearbook or {}) do choices[i+1]="Year "..(C.year(s)-i) end
    if #choices==1 then
        u:text(C.date(s),cx,y+118,25,B.gold,"bold")
        B.line(u,cx,y+149,w-68)
    else B.tabs(a,choices,"tab",a.tab,cx,y+119,w-60,58) end
    local r=P.report(s,a.tab-1,a.focus)
    local left=x+32
    local width=(w-106)*.466
    local mid=left+width/2
    local right=left+width+42
    u:rect(right-21,y+398,1.5,463,B.edge)
    local days=r.met and (r.good.." good days   ·   Goal "..P.target) or (r.good.." / "..P.target.." good days")
    u:text(days,mid,y+190,34,B.light,"serif",nil,width-10)
    B.progress(u,mid,y+227,width-18,16,min(1,r.good/P.target),r.possible and B.green or B.rust)
    local label,col=status(r,a.tab==1)
    u:text(label,mid,y+267,21,col,"bold",nil,width-6)
    calendar(a,left,y+332,width,r)
    targets(a,right,y+182,x+w-right-32,r)
    local note=a.focus and "Tap the selected season again to show the year." or "Tap a season to see why days fell short."
    if r.elapsed==0 then note="Each full day adds a mark here."
    elseif r.known==0 then note="This save has no daily records for that period."
    elseif not a.focus and r.good==r.elapsed then
        note=a.tab==1 and "Every day so far met all five targets." or "Every day met all five targets."
    end
    u:wrap(note,mid,y+611,width,21,B.sub,"regular","center",2,25)
    local info="A day can miss several targets. Tap a row to check on the town."
    if r.unknown>0 then
        info="No breakdown for "..C.units(r.unknown,"earlier day")..". The year total includes them."
    end
    u:wrap(info,(right+x+w-32)/2,y+611,x+w-right-42,21,B.sub,"regular","center",2,25)
    B.done(a)
end
