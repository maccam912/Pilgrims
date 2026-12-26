-- The council opens one regional plan when chapter three is complete.
return function(D,def)
    D.monuments={}
    local function landmark(key,name,materials,work,desc,terrain)
        local id=#D.monuments+1
        D.monuments[id]=key
        def(key,name,0,0,0,work,0,"",desc,{unique=true,monument=id,terrain=terrain})
        D.building[key].cost=materials
    end
    landmark("milehouse","Surveyors’ court",{stone=132,folio=38,chart=44,gear=21},116,
        "The first map belongs to everyone. Outbound caravans from this town travel 30% faster.")
    landmark("greentower","Crown of leaves",{log=220,plank=88,glass=32,canvas=42},113,
        "A seed exchange among the treetops. Foresters’ new plantings and cut stands regrow twice as quickly.")
    landmark("boiler","Steam cistern",{copper=130,brick=150,gear=33,glass=48},134,
        "A network of hot pipes under the town cuts household fuel demand by 32%.")
    landmark("watergate","Reed locks",{stone=160,plank=126,steel=54,gear=36},132,
        "Place on the bank. Locks protect all river work from spring floods. Shipwrights turn out boats 30% faster.","bank")
    landmark("waxhall","Beekeepers’ vault",{brick=142,jar=92,honey=96,glass=40},121,
        "Wax-lined containers end the extra summer spoilage and halve remaining losses. A public supply depot.")
    D.building.waxhall.store=true
    landmark("greatanvil","Choir forge",{steel=148,copper=85,brick=123,tools=56},146,
        "The forge hardens tools with a new alloy. All tools last twice as long.")
    landmark("dyehouse","Dyers’ arcade",{cloth=135,canvas=92,saffron=61,jar=76},140,
        "Long cloth shades keep fields safe in dry spells. The saffron harvest is 35% quicker.")
    landmark("starscope","Night observatory",{quartz=112,glass=118,lens=42,gear=36},153,
        "Calibrated lenses sharpen all precision crafts. Lenses, clocks and charts are made 50% faster.")
    landmark("floodmill","Tide mill",{stone=149,barrel=79,steel=80,gear=62},137,
        "Place on the bank. The mill draws fish during the ebb, doubling the autumn and winter catch.","bank")
    landmark("scriptorium","House of memory",{folio=104,paper=176,ink=88,clock=11},144,
        "Written apprenticeships double the speed of learning a new job. Keepers add five knowledge every season.")
    landmark("windwall","Storm cloister",{stone=240,brick=170,lantern=42,canvas=61},167,
        "Build on the far bank. The windbreak ends the extra heating burden and shelters homes for a further 18% fuel saving.","far")
    landmark("vaultedspring","Sun pavilion",{glass=222,steel=140,gear=61,saffron=52},172,
        "A seed bank, filters and ash screens keep the fields productive through falling ash.")
    landmark("sundial","Glacier sun",{glass=217,lens=68,clock=24,lantern=110},191,
        "A bank of mirrors warms the valley. Homes need 40% less fuel. Blizzards cease to slow work.")
end
