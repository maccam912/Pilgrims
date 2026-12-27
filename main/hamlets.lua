local G=require("sim.game")
local H,C,D,W,E=G.hamlets,G.core,G.data,G.world,G.work
local F=require("view.valley")
local L=H.land
local M={commands={pin_outpost=true,hamlet_type=true,pick_patron=true,hamlet=true,hamlet_map=true,local_make=true,local_road=true,
    stake=true,patron=true,cart_view=true,settlers=true,move_family=true,local_home=true}}
local function proposal(a,id,k)
    local ok,why,missing=E.available(a.s,id)
    if not ok and not missing then
        local tech=D.building[id].tech
        if tech and not a.s.tech[tech] then
            a:open("discovery");a.focus=tech
        else a:toast(why,true) end
        return
    end
    if not k then return a:toast("Make room near the hall",true) end
    a:clear();a.tool=id;a.sel=k;a.radius=D.building[id].radius
    a.repeatBuild=false
    F.center(a,k)
end
local function sign(a,b,n)
    if b.journey then return a:toast("The cart is away",true) end
    local name=n==0 and "End agreement?" or H.offer(a.s,b,n).title
    local note
    if n==0 then
        note="Return packed goods to stores. The hamlet keeps its delivery record. Its teaching stops until you sign again."
    else
        local q=H.offer(a.s,b,n)
        local what={}
        for _,t in ipairs(q.needs) do what[t.id]=t.n end
        note="Ship "..C.items(what).." each year from new local output, even above stock targets. Keep reserves and 12 days of food. Only the current patron teaches."
        if b.patron then note=note.." Return the previous load to stores." end
    end
    a:ask(name,note,n==0 and "Stop" or "Sign","scroll",function()
        a:back()
        a:result(H.sign(a.s,b,n));a:changed()
    end)
end
function M.act(a,action,n)
    local s=a.s
    if action=="pick_patron" then a.tab=n
    elseif action=="pin_outpost" then a.outsite=n
    elseif action=="hamlet_type" then
        local id=W.land.types[n]
        a.outsite=L.sites(s,W,id)[1]
    elseif action=="hamlet_map" then
        if a.stack[#a.stack] and a.stack[#a.stack].page=="map" then a:back()
        else a:open("map") end
        a.tab=4
    elseif action=="hamlet" or action=="settlers" then
        a.outsite=n
        a:open(action)
        a.focus=n
        local b=s.map.claimed[n]
        if b and b.patron then a.tab=b.patron end
    elseif action=="stake" then
        local k,why=L.site(s,n,W)
        if not k then return a:toast(why,true) end
        proposal(a,"hamlet",k)
    else
        local b=s.map.claimed[action=="cart_view" and n or a.focus]
        if not b then return end
        if action=="local_make" then
            local need=H.offer(s,b,a.tab).needs[n]
            local maker=H.maker(s,b,need)
            if maker then a:inspect(maker.k)
            else
                local id=need.maker or W.land.sites[s.map.tiles[b.source].site].works
                proposal(a,id,H.spot(s,b,id))
            end
        elseif action=="local_home" then
            local id=({"cabin","house","rowhouse"})[n]
            proposal(a,id,H.spot(s,b,id))
        elseif action=="move_family" then
            local person,note=H.invite(s,b,true)
            a:result(person~=nil,note)
            if person then a:changed() end
        elseif action=="local_road" or action=="cart_view" then
            local _,_,_,_,k=H.track(s,b)
            if k then
                a:clear();a.cutaway=false;F.center(a,k);a.tracking=b.k
                if not a.bulletin and not a.bad then a.flash=0 end
            else
                a:clear();a.tool="survey";a.origin=W.center
                a:plan_path(b.k);F.center(a,b.k);a:open("survey_map")
            end
        elseif action=="patron" then sign(a,b,n) end
    end
end
return M
