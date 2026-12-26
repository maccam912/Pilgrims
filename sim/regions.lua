-- Positions on the hand-painted atlas, in hundredths of its interior.
-- All climates remain viable for a small independent settlement. Specialties
-- change the cost of self-sufficiency and give neighbours reasons to trade.
local R={}
R.lands={
    {name="The home valley",x=49,y=50,ring=0,icon="hall",color="F7D382",gift="school",
     motto="Where the trail begins",text="Hearth smoke rises under the first beacon. The home council keeps a seat for every town on the road.",
     purpose="Help other settlements take root.",goods="folio",trade="tools",cargo="tools",bonus={}},
    {name="Larchwake",x=29,y=37,ring=1,icon="forester",color="92D0AA",region=1,gift="forester",
     motto="A wood worth keeping",text="Carpenters follow the scent of cedar along the ridge. In the dense shade there is barely room for a field.",
     purpose="Timber work +40%. Poor farmland. Summer gales.",goods="plank",trade="grain",cargo="cart",
     bonus={forester=1.4,sawyer=1.4,cartwright=1.4,cooper=1.4},trees=.24,farm=.73,site="claybank",sweep=-.23,bend=1.7},
    {name="Cinder Beck",x=68,y=39,ring=1,icon="hotspring",color="F0A178",region=2,gift="bath",
     motto="Fire beneath the frost",text="Steam rises from copper-stained stones. Snow lies deep in the gullies. There are few trees for the furnaces.",
     purpose="Copper +70%. Warm springs, little timber, cold winters.",goods="copper",trade="log",cargo="gear",
     bonus={copperpit=1.7,bath=1.4,wintergarden=1.36},trees=-.21,mines=.28,cold=-2,site="hotspring",sweep=.28,bend=2.7},
    {name="Nine Reeds",x=50,y=72,ring=1,icon="boat",color="79C7E7",region=4,gift="fish",
     motto="The river makes the road",text="A flotilla of reed boats can carry food further than any wagon. Cold spring floods keep the saws and mills quiet.",
     purpose="Fishing +35%. Ships +60%. Bank work slows in spring.",goods="boat",trade="tools",cargo="salted",
     bonus={fish=1.35,boatyard=1.6,port=1.4},farm=1.18,site="brine",sweep=-.18,bend=7.9,width=1.73},
    {name="Honeycomb Hill",x=12,y=54,ring=2,icon="hives",color="EAC666",region=3,gift="hives",
     motto="A hundred small harvests",text="Pale blossom runs the length of these hills. Travellers spend freely for mead. Heat spoils unprotected stores.",
     purpose="Rich soils. Hives +75%. Summer stores spoil twice as fast.",goods="honey",trade="salt",cargo="ale",
     bonus={hives=1.75,brewery=1.47},trees=.04,farm=1.31,site="crocus",sweep=.12,bend=2.3,cold=1},
    {name="Iron Choir",x=48,y=26,ring=2,icon="steelworks",color="C7B7B9",region=2,gift="smith",
     motto="Hammer answering hammer",text="Every blow rings twice among the cliffs. Loose rock blunts even the sharpest tools and some slopes never see sun.",
     purpose="Ore and steel +55%. Tools wear 45% faster.",goods="steel",trade="coal",cargo="steel",
     bonus={mine=1.55,steelworks=1.55,smith=1.17},mines=.48,farm=.83,site="coppervein",sweep=-.05,bend=4},
    {name="Goldthread",x=78,y=61,ring=2,icon="saffron",color="EDA4CC",region=3,gift="weave",
     motto="Silk in the dust",text="Embroiders gather in the few shaded squares after sunset. The fields live or die by their wells.",
     purpose="Weaving and saffron +65%. Dry years. Wells protect fields.",goods="saffron",trade="roots",cargo="canvas",
     bonus={garden=1.65,weave=1.65,sailmaker=1.65},trees=-.1,farm=.96,site="crocus",sweep=.31,bend=4.2,cold=2},
    {name="Glass Tarn",x=29,y=15,ring=3,icon="crystal",color="A3DCF0",region=2,gift="kiln",
     motto="The sky in a lens",text="Winter light splinters on the blue stone. Long clear nights favour star charts. The lake freezes before the harvest.",
     purpose="Optics +80%. Early frost. Fishing slows in autumn.",goods="lens",trade="coal",cargo="lens",
     bonus={crystalpit=1.8,glassworks=1.8,optic=1.8,surveyor=1.3},cold=-3,mines=.18,site="crystal",sweep=.28,bend=4.7},
    {name="Grey Shoals",x=25,y=80,ring=3,icon="brine",color="BCDBCD",region=4,gift="preserve",
     motto="Keep what the tide gives",text="A white crust forms on the peat. Currents carry the spring run of fish up to the cliffs, then change without warning.",
     purpose="Salt work +90%. Fish run in spring. Thin autumn catches.",goods="salted",trade="barrel",cargo="salt",
     bonus={saltpan=1.9,preserve=1.9},farm=.77,trees=-.07,site="brine",sweep=-.36,bend=5.5,width=1.71},
    {name="Vellum Vale",x=87,y=33,ring=3,icon="binder",color="C0D97A",region=1,gift="school",
     motto="A house of many voices",text="The woods hide a chain of scriptoriums. Their students walk down from the hills with a book and a stubborn cough.",
     purpose="Books, paper and ink +60%. Higher illness risk.",goods="folio",trade="herbs",cargo="chart",
     bonus={papermill=1.6,binder=1.6,inkshop=1.6,school=1.4},trees=.2,farm=.88,site="claybank",sweep=.07,bend=6.6},
    {name="West Crag",x=11,y=22,ring=4,icon="mill",color="B6C6D7",region=2,gift="mill",
     motto="Wings above the pass",text="The wind turns a millstone even in still weather. A winter gust can lift the tiles off a roof. Fuel is dear.",
     purpose="Milling +100%. Quarries +70%. Heating costs 30% more.",goods="flour",trade="firewood",cargo="brick",
     bonus={mill=2,quarry=1.7,brickworks=1.43},trees=-.13,mines=.53,cold=-2,site="claybank",sweep=.17,bend=2.2},
    {name="Ash Orchard",x=74,y=85,ring=4,icon="orchard",color="E4976C",region=3,gift="orchard",
     motto="New roots in old fires",text="Fruit grows heavy on black earth. Summers of falling ash can choke the plants. A glasshouse will pay for itself here.",
     purpose="Apples +80%. Summer ash slows outdoor crops.",goods="apple",trade="glass",cargo="tonic",
     bonus={apothecary=1.6,wintergarden=1.52},trees=-.17,mines=.13,site="hotspring",sweep=-.32,bend=4.6,cold=2},
    {name="White Cairn",x=69,y=12,ring=4,icon="clocktower",color="E0EBFF",region=2,gift="cutter",
     motto="Last light in the north",text="Nobody lives beyond the glacier. The workbench is warm and the night is clear enough to see a lantern a valley away.",
     purpose="Clocks and lanterns +95%. Deep frost, short summers.",goods="clock",trade="coat",cargo="lantern",
     bonus={clockmaker=1.95,lanternwright=1.95},trees=-.16,mines=.28,farm=.77,site="crystal",sweep=-.11,bend=4.3,cold=-6}
}
R.links={{1,2},{1,3},{1,4},{2,5},{2,6},{3,6},{3,7},{4,5},{4,7},{5,9},{6,8},{7,10},{8,11},{9,12},{10,13},{8,13},{11,5},{12,7}}
function R.spec(s) return R.lands[s.province or 1] end
function R.rate(s,b)
    local id=s.province
    if not id or id==1 then return 1 end
    local rate=R.lands[id].bonus[b.type] or 1
    local day=s.day%96
    if id==4 then
        if s.map.count.watergate then
            if b.type=="boatyard" then rate=rate*1.3 end
        elseif day<19 and (b.type=="fish" or b.type=="papermill" or b.type=="sawyer") then rate=rate*.58 end
    end
    if id==7 and b.type=="garden" and s.map.count.dyehouse then rate=rate*1.35 end
    if id==8 and s.map.count.starscope and (b.type=="clockmaker" or b.type=="optic" or b.type=="surveyor") then rate=rate*1.5 end
    if id==8 and day>=60 and day<72 and b.type=="fish" then rate=rate*.48 end
    if id==9 and b.type=="fish" then rate=rate*(day<24 and 1.9 or day>=48 and (s.map.count.floodmill and 1.28 or .64) or 1) end
    return rate
end
function R.weather(s,d,temp,ix,year)
    local id=s.province
    if id==2 and d>=32 and d<37 then ix=7 end
    if id==7 and d>=28 and d<=40 and year%3~=1 then temp=temp+4;ix=6 end
    if id==8 and d>=60 and d<72 then temp=temp-7;ix=10 end
    if id==11 and d>=79 and d<84 then temp=temp-4;ix=9 end
    if id==12 and d>=29 and d<45 and year%2==1 then ix=11 end
    return temp,ix
end
return R
