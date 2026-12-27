-- Navigation between the family chest, individual stories and residents.
local G=require("sim.game")
local K,C=G.keepsakes,G.core
local M={commands={keepsakes=true,keepsake=true,my_keepsake=true,hearth=true,inscription=true,nominees=true,
    nominate=true,promise=true,release_maker=true,seal=true,pass_on=true,withdraw_heir=true,book_help=true,
    watch=true,unwatch=true,show_work=true}}
local function owner(a)
    local s,skill=a.s,a.focus
    local r=K.get(s,skill)
    local q=s.promise
    if r then a.tab=r.path;a.person=r.holder
    elseif q and q.skill==skill then a.tab=q.path;a.person=q.maker end
end
local function detail(a,skill,id)
    -- A profile opened from this entry should have a short route back.
    for i=#a.stack,1,-1 do
        local row=a.stack[i]
        if row.page=="keepsake" and row.focus==skill then
            while #a.stack>=i do a:back() end
            if id then a.person=id end
            owner(a)
            return
        end
    end
    a:open("keepsake")
    a.focus=skill;a.person=id
    owner(a)
end
local function submit(a,ok,msg)
    if a:result(ok,msg) then
        a:changed()
        owner(a)
    end
end
function M.act(a,cmd,n,val)
    local s=a.s
    local skill=a.focus
    if cmd=="watch" then
        local p=C.getperson(s,n)
        if p and p.away and s.trip then return a:action("trails") end
        if not p or p.away then return a:toast("Away on the trail",true) end
        a:clear()
        -- A prior successful order shouldn't hide the Follow controls.
        if not a.bulletin and not a.bad then a.flash=0 end
        a.follow=n;a.cutaway=false;a.camera.dx=0;a.camera.dy=0
        return
    elseif cmd=="unwatch" then a.follow=nil;a.tracking=nil;a.camera.goal=nil;return
    elseif cmd=="keepsakes" then a:open("work");a.tab=6;return
    elseif cmd=="keepsake" then detail(a,val);return
    elseif cmd=="my_keepsake" then
        local p=C.getperson(s,n)
        local choice=K.place(s,n)
        if not choice and not C.adult(s,p) then return a:action("keepsakes") end
        detail(a,choice or p.calling or p.skill,n)
        return
    elseif cmd=="book_help" then a:open("book_help");return
    elseif cmd=="hearth" then a.tab=n;a.index=1;return
    elseif cmd=="inscription" then a:open("inscription");return
    elseif cmd=="show_work" then
        for _,b in ipairs(s.buildings) do
            if G.data.roles[b.type]==skill and b.done then a:open("work");a.focus=skill;return end
        end
        a:action("browse:"..K.books[skill].site)
        return
    end
    local d=K.books[skill]
    local r=K.get(s,skill)
    local q=s.promise and s.promise.skill==skill and s.promise
    if cmd=="nominees" then
        local path=a.tab
        a:open("nominees")
        a.tab=path
        a.topic=K.candidates(s,skill,path)
    elseif cmd=="nominate" then
        if not r and not q then
            a:back();a.person=n
        elseif r and r.holder then
            local p=C.getperson(s,n)
            a:ask("Name "..p.name.."?", "The "..d.name:lower().." will go to "..p.name.." if its keeper dies or leaves. A child can take it at age 12. You can change this choice later.","Name heir",d.icon,function()
                a:back();a:back();submit(a,K.choose(s,skill,n))
            end)
            a.confirm.positive=true
        else
            a:back();submit(a,K.choose(s,skill,n))
        end
    elseif cmd=="promise" then
        submit(a,K.begin(s,skill,a.tab,a.person))
    elseif cmd=="release_maker" then
        a:ask("Put this work aside?", "You will lose the progress on both tasks. No materials have been spent. Anyone can start again.","Put aside",d.icon,function()
            a:back();submit(a,K.stop(s))
        end)
    elseif cmd=="seal" then
        local v=K.story(s,skill,q.path)
        local ok,id=C.can(s,v.cost)
        if not ok then return a:action("supply:"..id) end
        a:ask("Finish the "..d.name:lower().."?", "Use "..C.items(v.cost," and ")..". "..q.name.." will keep it at home. "..v.effect..". This choice lasts for all future keepers.","Finish",d.icon,function()
            a:back();submit(a,K.seal(s))
        end)
        a.confirm.positive=true
    elseif cmd=="pass_on" then
        local ok,note=K.ready(s,skill)
        if not ok then return a:toast(note,true) end
        local p=C.getperson(s,r.heir)
        a:ask("Pass it to "..p.name.."?", "The "..d.name:lower().." will move to their home and help their neighbours. Each keeper holds it just once.","Pass it on",d.icon,function()
            a:back();submit(a,K.pass(s,skill))
        end)
        a.confirm.positive=true
    elseif cmd=="withdraw_heir" then
        local p=C.getperson(s,r.heir)
        a:ask("Release "..p.name.."?", "You can name a new heir. If a keeper dies without a named heir, a close relative here may inherit.","Release","locket",function()
            a:back();submit(a,K.withdraw(s,skill))
        end)
    end
end
return M
