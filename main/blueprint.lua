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
    return {id=id,k=k}
end
function M.same(s,q)
    local p=s.blueprint
    return p and p.id==q.id and p.k==q.k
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
    elseif not ok and not missing then a:toast(why,true)
    elseif key=="pin_site" then
        local valid,note=W.allowed(s,q.id,q.k)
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
        a.tool=q.id;a.sel=q.k;a.repeatBuild=false;a.radius=D.building[q.id].radius
        if q.id=="bridge" and W.allowed(s,q.id,q.k) then require("view.bridge").frame(a,q.k)
        else F.center(a,q.k) end
    end
end
return M
