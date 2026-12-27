local G=require("sim.game")
local C,Q=G.core,G.commons
local M={commands={accounts=true,period=true,point=true,earlier=true,later=true,
    service_year=true,cell=true,crew=true,annual=true,adopt=true}}
function M.sync(a)
    local s=a.s
    local i=a.tab
    a.funding=Q.mode(s,i,C.season(s)%4+1)
    a.service=Q.read(s,i).plan
end
local function select_period(a,n)
    a.focus=C.clamp(n,-1,#a.s.history)
    a.index=1
end
function M.act(a,action,n,x,val)
    local s=a.s
    if action=="accounts" then
        for i=#a.stack,1,-1 do
            local p=a.stack[i]
            if p.page=="accounts" and p.item==val then
                while #a.stack>=i do a:back() end
                return
            end
        end
        -- A grant is paid from today's balance. The past year stops at
        -- the previous season and may include money already spent.
        local grant=a.page=="projects" and val=="coin"
        a:open("accounts")
        a.item=val
        a.focus=not grant and #s.history>=4 and -1 or 0
        a.book=nil
    elseif action=="period" then select_period(a,n==1 and 0 or #s.history>0 and -1 or 0)
    elseif action=="earlier" then select_period(a,a.focus<0 and 1 or a.focus+1)
    elseif action=="later" then select_period(a,math.max(0,a.focus-1))
    elseif action=="point" then
        local p=a.graph
        select_period(a,math.max(0,math.floor((p.right-x)/p.step)))
    elseif action=="service_year" then
        if not Q.available(s,1) then a:open("projects");return end
        local selected=a.page=="commons" and a.tab
        a:open("service_year")
        a.draft=Q.schedule(s);a.yearQuote=nil
        a.tab=C.season(s)%4+1
        a.topic=selected or 1
        if not selected then
            for i=1,#Q.offices do if Q.read(s,i).reason then a.topic=i;break end end
        end
    elseif action=="cell" then
        local i=math.floor((n-1)/4)+1
        if not Q.available(s,i) then
            return a:toast(Q.offices[i].years.." prosperous years needed",true)
        end
        a.tab=(n-1)%4+1
        a.topic=i
    elseif action=="crew" then
        a.draft[a.topic][a.tab]=n
        a.yearQuote=nil
    elseif action=="annual" then
        local row=a.draft[a.topic]
        for j=1,4 do row[j]=row[a.tab] end
        a.yearQuote=nil
    elseif action=="adopt" then
        if a:result(Q.adopt(s,a.draft)) then
            a:changed();a:back()
        end
    end
end
return M
