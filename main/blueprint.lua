-- A single reminder per village. It holds neither land nor supplies.
local G=require("sim.game")
local W,E,D=G.world,G.work,G.data
local F=require("view.valley")
local M={}

local function proposal(a)
    local id,k=a.tool,a.sel
    if a.page=="build" then id,k=a.plan,a.anchor end
    if id=="bridge" and k then
        local span=W.span(a.s,k)
        k=span and span.center
    end
    local recipes=D.building[id].recipes
    return {id=id,k=k,crop=id=="field" and a.methods.field or nil,
        recipe=recipes and #recipes>1 and G.supply.initial(id,a.methods[id]) or nil}
end
function M.same(s,q)
    local p=s.blueprint
    return p and p.id==q.id and p.k==q.k and (p.crop or "roots")==(q.crop or "roots")
        and G.supply.initial(p.id,p.recipe)==G.supply.initial(q.id,q.recipe)
end
-- Check at simulation tick boundaries. At top speed a delivery and the
-- next workshop batch can both fit in the same rendered frame.
function M.pause(a)
    local s=a.s
    local p=s.blueprint
    if not p or not p.pause or not E.available(s,p.id) or not W.allowed(s,p.id,p.k,p.recipe) then return end
    p.pause=nil
    a.before=a.speed
    a.speed=0
    a.part=a.part%1
    a:dirty()
    if a.touch or a.pinch then
        -- Keep the current gesture, including any unfinished brush stroke.
        a:toast("Paused · "..D.building[p.id].name.." ready in Build")
    else
        a:open("materials");a.topic=p
    end
    return true
end
function M.act(a,key)
    local s=a.s
    if key=="materials" or key=="blueprint" then
        local q=key=="materials" and proposal(a) or s.blueprint
        if not q or not D.building[q.id] then return end
        a:open("materials");a.topic=q
        return
    end
    local q=a.topic
    local ok,why,missing=E.available(s,q.id)
    if key=="drop_site" then
        s.blueprint=nil;a:dirty();a:back();a:toast("Site unpinned")
    elseif key=="pause_site" then
        if not M.same(s,q) then return end
        s.blueprint.pause=not s.blueprint.pause or nil
        a:dirty()
    elseif not ok and not missing then a:toast(why,true)
    elseif key=="pin_site" then
        local valid,note=W.allowed(s,q.id,q.k,q.recipe)
        if not valid then return a:toast(note,true) end
        local function pin()
            s.blueprint=q;a:dirty();a:toast("Site pinned to Build")
        end
        if s.blueprint and not M.same(s,q) then
            a:ask("Change pinned site?","Replace the pin for "..D.building[s.blueprint.id].name.." with this "..D.building[q.id].name..". No resources will be spent.","Change pin","flag",function()
                a:back();pin()
            end)
            a.confirm.positive=true
        else pin() end
    elseif key=="visit_site" then
        if not q.k then a:back();a:action("prepare");return end
        a:clear();a:pick_plan(q.id)
        a.methods={[q.id]=q.crop or q.recipe}
        a.tool=q.id;a.sel=q.k;a.repeatBuild=false;a.radius=D.building[q.id].radius
        if q.id=="bridge" and W.allowed(s,q.id,q.k,q.recipe) then require("view.bridge").frame(a,q.k)
        else F.center(a,q.k) end
    end
end
return M
