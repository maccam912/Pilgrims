-- Seven objects. Their names and short inscriptions stay with them after
-- their makers are gone. Home promises count days. Trade promises count only
-- fresh local deliveries, with a different commission in each new valley.
local K={order={"Wild","Wood","Stone","Soil","Food","Craft","Care"},books={},locales={}}
local function item(skill,name,icon,winters,days,site,help)
    K.books[skill]={skill=skill,name=name,icon=icon,winters=winters,days=days,site=site,help=help}
end
local function home(skill,title,letter,days,condition,effect,cost,line)
    K.books[skill][1]={title=title,letter=letter,need=days,condition=condition,effect=effect,cost=cost,line=line}
end
local function shop(skill,title,letter,good,quantity,cost,line,place)
    local rate=place and 21 or 16
    local v={title=title,letter=letter,need=quantity,good=good,cost=cost,line=line,
        skill=skill,boost=rate,effect=skill.." work is "..rate.."% faster"}
    if place then K.locales[place]=v else K.books[skill][2]=v end
end

item("Wild","Painted decoy","decoy",0,10,"fish","Fish, hunt or gather on the near bank.")
home("Wild","A duck at the door","I walked the bank twice before I found the path home. Let me paint a little teal to mark the turning.",
    24,"Live within 6 tiles of the river","Neighbours walk 18% faster",{log=3,berries=4},
    "The duck points down the footpath. Even in thick mist the children find their way.")
shop("Wild","The quiet end of the pool","The ducks know which pools keep their fish in a frost. I want a decoy for our longest nets.",
    "smoked",44,{log=4,hide=2},"Nobody speaks above a whisper on the old landing.")

item("Wood","Beech plane","plane",1,14,"forester","Cut timber, plant trees or saw planks.")
home("Wood","A whistling door","There’s a gap in our door that sings whenever the north wind blows. I think I can give us a quiet winter.",
    24,"Stay housed and warm below 9°C","Homes burn 25% less firewood",{log=8,stone=4},
    "The door closed so softly that the baby slept through the first gale.")
shop("Wood","One long shaving","We waste half the morning fitting boards twice. Lend me a blade and I’ll make a plane for the whole yard.",
    "plank",96,{plank=6,tools=1},"The first shaving hung from the rafters until it turned as brown as the beams.")

item("Stone","Plumb bob","plumb",2,16,"quarry","Work a quarry, a mine or a clay pit.")
home("Stone","The leaning stair","My cup slides to the far edge of the table. Let me set out a stone house with a true floor.",
    36,"Live in a stone house or terrace","Neighbours build 26% faster",{stone=14,plank=4},
    "At supper someone rolled a pea down the table. It stopped where it landed.")
shop("Stone","The sinking shaft","The deeper we go the harder it is to keep a shaft straight. We need a weight that won’t swing in a draught.",
    "tools",42,{ore=6,hide=4},"There’s a red line down the wall, straight as a spear in the earth.")

item("Soil","Seed jar","seedpot",4,18,"field","Tend fields, sheep, orchards or bees.")
home("Soil","Four handfuls","I saved a handful of everything we ate at harvest. Give me a place by the well and I’ll plant a kitchen garden.",
    42,"Live near a well with 4 food kinds","Neighbours need 13% less food",{grain=18,roots=24},
    "Every supper on this lane begins with a visit to the garden.")
shop("Soil","The blue field","I’ve tied a blue thread around the tallest flax. Let’s keep its seed apart for the weavers next spring.",
    "cloth",74,{cloth=12,clay=6},"In the last light of summer, the fields look like a second river.")

item("Food","Sun stamp","stamp",6,20,"mill","Mill, bake, smoke, brew or preserve.")
home("Food","A place at the board","The market children come by at dawn. If I mark a loaf with the sun they’ll know I’m ready to teach them.",
    48,"Live by a market with 5 food kinds","Neighbours learn 45% faster at work",{bread=27,honey=9},
    "The first thing every apprentice learns is how to turn a loaf without burning a thumb.")
shop("Food","Bread for the road","Every village cuts its own measure. A stamp would show travellers that a loaf from here lasts a whole day.",
    "bread",212,{bread=40,firewood=16},"At every pass the traders ask for the loaves bearing a rising sun.")

item("Craft","Copper shears","shears",9,26,"tailor","Work at a loom, tailor, smithy or kiln.")
home("Craft","The second sleeve","One sleeve always wears through first. If everyone here has a coat, I’ll show them how to turn a worn cuff.",
    54,"Everyone in the home wears a coat","Neighbours wear tools 25% slower",{coat=3,copper=5},
    "The same shears cut jacket linings, tool wraps and a hundred patches for small knees.")
shop("Craft","A blade for two hands","A good pair of shears meets all the way to the tip. I’ve made a paper pair. Now I need the right steel.",
    "steel",96,{steel=9,copper=6},"The two blades are stamped with a single feather, split neatly along the spine.")

item("Care","Meadow flask","cordial",12,30,"school","Teach, tend the sick or gather herbs.")
home("Care","The night watch","We sat up all night when the little ones had the cough. Would you help me keep a bottle by each bed?",
    60,"Share a home with a child","Neighbours fall ill 33% less often",{herbs=24,honey=18},
    "They still light a lamp in the window when a neighbour needs a second pair of hands.")
shop("Care","Smudged pages","Three of us know the old remedies. By next thaw I want a book that anyone can take from the shelf.",
    "folio",46,{folio=5,herbs=12},"The page about fevers has been mended with strips of linen four times.")

-- The workbench route changes with the valley. The other route always stays
-- available, including in the home valley before the first charter is sealed.
shop("Wood","After the summer gale","The wind felled the straightest larches in one long row. Let’s turn those trunks into wagon beds before the rot sets in.",
    "cart",12,{cart=2,plank=14},"Each wagon still bears a little lightning bolt under the seat.",2)
shop("Stone","A copper bath","When the spring runs low I can see green stone under the water. A weighted cord will tell us where to dig.",
    "copper",86,{copper=12,ore=8},"For a week the bathers came up with green toes.",3)
shop("Wild","Nine little boats","The reed boats need a leader when fog fills the bend. I’d give the first a painted duck for a figurehead.",
    "boat",9,{boat=1,canvas=8},"Eight boats follow a wooden bird around the bend.",4)
shop("Soil","The runaway queen","We caught a swarm under the lip of a seed pot last year. I’ve been waiting all winter to try it again.",
    "honey",170,{honey=28,jar=5},"A yellow stripe on the jar marks the height of the first swarm.",5)
shop("Stone","The missing note","One hammer in the choir falls late. Hang a plumb line by the hearth and I can set the anvil square.",
    "steel",126,{steel=14,tools=4},"Even the night shift can hear the difference.",6)
shop("Craft","The saffron hem","This cloth cost a whole field of flowers. I won’t risk the last cut until we’ve made a pair of finer shears.",
    "canvas",74,{canvas=8,saffron=6},"The first scrap of gold still hangs from one handle.",7)
shop("Craft","The lens cloth","A frayed edge scratched the first lens we polished. I want a clean cut on every cloth before the tarn freezes.",
    "lens",68,{lens=8,cloth=18},"Two circles of blue cloth wrap each lens that goes over the pass.",8)
shop("Wild","A mark above the tide","The tide took our salting racks last autumn. Nail a duck to the post above the highest water and build there.",
    "salted",195,{salted=29,barrel=4},"The sea took the paint, but the mark held.",9)
shop("Care","Ink on the stopper","Every binder has black fingers and a sore throat. Let me copy the old syrup recipe into the cover of each book.",
    "folio",82,{ink=8,tonic=7},"An ink stain on the cork fits a bookbinder’s thumb.",10)
shop("Food","Shelter in the flour loft","In a crosswind the ovens go cold. Stamp the flour sacks with a sun and let us dry them in the loft before baking.",
    "flour",280,{flour=42,firewood=42},"On the coldest morning the flour loft smells like August.",11)
shop("Soil","A pit under ash","I found apple shoots under a layer of grey dust. Let me keep their seeds in a sealed jar until spring.",
    "apple",155,{apple=25,jar=4},"The wind shakes grey dust from the fruit, and the fruit is red beneath.",12)
shop("Care","The last round","My fingers went numb turning the last lamp down. Can we put a warming draught on the lamplighter’s cart?",
    "lantern",57,{lantern=6,tonic=11},"A brass cup now hangs beside every lamp key.",13)

function K.story(s,skill,path)
    local localstory=K.locales[s.province]
    if path==2 and localstory and localstory.skill==skill then return localstory end
    return K.books[skill][path]
end
return K
