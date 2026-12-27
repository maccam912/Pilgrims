local G,P=require("sim.game"),require("tests.play")
local C,D,E,T,W=G.core,G.data,G.work,G.training,G.world
local s=G.new()
local p,q=s.people[1],s.people[2]
local function place(id)
    local yes,reason,b=E.place(s,id,P.site(s,id),true)
    assert(yes,reason)
    E.assign(s)
    return b
end
for id,d in pairs(D.building) do if d.jobs>0 then assert(T.trades[D.roles[id]],id) end end
-- Keep the other duties out of the way during this focused school test.
for _,key in ipairs(D.stock_order) do s.stock[key]=400 end
s.ideas=60
s.policy.arrivals=false
assert(not T.enrol(s,p,"Food"))
assert(not T.prefer(s,p,"Cooking"))
assert(not T.prefer(s,s.people[12],"Wood"))
local school=place("school")
s.stock.tools=12
local smith=place("smith")
assert(T.prefer(s,p,"Craft"));E.assign(s);assert(p.job==smith.k)
assert(T.prefer(s,p,"Food"))
local coins,flour,ideas=s.stock.coin,s.stock.flour,s.ideas
assert(T.enrol(s,p,"Food"))
assert(s.stock.coin==coins-24 and s.stock.flour==flour-6 and s.ideas==ideas-2)
assert(not T.enrol(s,p,"Food") and not T.prefer(s,p,"Care"))
assert(T.enrol(s,q,"Wood"))
assert(not T.enrol(s,s.people[3],"Wild"))
assert(T.withdraw(s,q))
assert(not T.withdraw(s,q) and s.stock.coin==coins-48)
assert(T.enrol(s,q,"Wood"))
assert(#T.roster(s,"Care",2)==2)
-- School and college have different ceilings. A later lesson must
-- never erase the skills a child has already learned elsewhere.
s.people[11].practice=74.5
s.people[12].practice=79
P.run(s,7)
assert(s.people[11].practice==75 and s.people[12].practice==79)
local start=T.level(p,"Food")
assert(p.course and p.course.lessons>0 and start>=4)
assert(E.remove(s,school.k));E.assign(s)
local used,seats,open=T.class(s)
assert(used==2 and seats==0 and open==0)
P.run(s,6)
assert(p.course and T.level(p,"Food")==start)
s=G.restore(G.pack(s));p=C.getperson(s,p.id)
local college=place("college")
s.people[12].practice=98
P.run(s,55)
assert(s.people[11].practice==96 and s.people[12].practice==98)
assert(not p.course and T.skilled(p,"Food"))
assert(not q.course and T.skilled(q,"Wood"))
assert(T.count(s,"Food")>0 and p.certificates.Food.town==s.name)
assert(not T.enrol(s,p,"Food") and p.calling=="Food")
local level=T.level(p,"Food")
T.work(s,p,"Food",1);T.work(s,p,"Wood",15);T.work(s,p,"Wood",10)
assert(p.skill=="Wood" and T.level(p,"Food")>=level and T.skilled(p))
T.work(s,p,"Food",.5)
assert(p.skill=="Food" and T.level(p,"Wood")>=14)
q.practice=96;q.skill="Wild"
assert(T.mentor(s,"Wild",p))
assert(T.prefer(s,p,nil))
print("Tuition, jobs, time away, school loss, college, mentors and career changes passed",s.graduates)
-- Each status shown in the family record must match the next lesson.
do
    local town=G.new(7346)
    local parent,child=town.people[2],town.people[12]
    local skill,home=child.family_skill,child.home
    local function lesson(expected,gain)
        local status,n,cap,teacher=T.family_status(town,child)
        assert(status==expected and n==T.level(child,skill),expected)
        if teacher then
            assert(teacher==parent and cap==math.min(48,T.level(parent,skill)))
        else assert(status=="missing") end
        T.family(town)
        assert(T.level(child,skill)==n+gain,expected)
    end
    parent.practice=2
    lesson("ready",1.5)
    parent.sick=1;lesson("sick",0);parent.sick=0
    parent.away=true;lesson("away",0);parent.away=nil
    child.home=0;lesson("unhoused",0)
    child.home=W.center;lesson("apart",0);child.home=home
    local lineage=child.parent
    child.parent="former resident";lesson("missing",0);child.parent=lineage
    lesson("ready",.5)
    lesson("caught_up",0)
    parent.practice=90
    for i=1,30 do lesson("ready",1.5) end
    lesson("ready",1)
    lesson("complete",0)
    assert(T.level(child,skill)==48)
    town.day=C.comes_of_age(child)
    assert(not T.family_status(town,child))
end
print("Family practice limits, seasonal progress and reasons for missed lessons passed")
-- A Care preference used to pull an apprentice into the only teaching
-- post. Keep the seat useful even when the apprentice was the teacher.
do
    local v=G.new(27033,2,2)
    v.ideas=6;v.stock.herbs=8
    local ok,_,b=E.place(v,"school",P.site(v,"school"),true)
    assert(ok)
    b.priority=true
    E.assign(v)
    local student
    for _,person in ipairs(v.people) do if person.job==b.k then student=person end end
    assert(student and T.enrol(v,student,"Care"))
    E.assign(v)
    assert(student.job~=b.k and b.staff==1 and not T.lesson_status(v,student))
    P.run(v,6)
    assert(student.course and student.course.lessons>0)
    for _,person in ipairs(v.people) do person.away=person~=student end
    E.assign(v)
    local status,_,school=T.lesson_status(v,student)
    assert(status=="Only teacher" and school==b)
    local lessons=student.course.lessons
    T.teach(v,b,student)
    assert(student.course.lessons==lessons)
    assert(E.staff(v,b,-1));E.assign(v)
    assert(T.lesson_status(v,student)=="Lessons paused")
    print("Student, substitute teacher, staff shortage and school pause passed")
end
-- Return to a campaign short of food masters and supply expertise directly.
if arg[1] then
    s=require("tests.import")(arg[1])
    if s.province~=11 then assert(G.realm.visit(s,11)) end
    local y=s.day
    local n=T.count(s,"Food")
    local roster=T.roster(s,"Food",1)
    for i=1,5 do
        local worker=roster[i].p
        assert(T.enrol(s,worker,"Food"))
        print(worker.name,T.level(worker,"Food"))
    end
    for i=1,96 do
        P.run(s,1,function() return 0 end)
        if (s.graduates or 0)>=5 then break end
    end
    local rows=G.projects.conditions(s)
    print("West Crag",n,T.count(s,"Food"),"masters after",s.day-y,"days",s.graduates or 0,"graduates",rows[3].n,"/",rows[3].need,"bread")
    assert(rows[5].ok and s.graduates>=5)
end
