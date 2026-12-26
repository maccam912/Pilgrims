"""The high valleys. Natural sites, guild buildings and late village workshops."""
from buildings import *

COPPER=['317078','4E9987','3B8882','387A73','529689']
CLAY=['C15737','D3764A','9D4525','CE7251','E19058']
OCEAN=['779FAE','529CBA','357FA4','3D6D89','6E99A9']
GLAZE=['126467','147073','1D8A88','88D5C0']
KILN=['A74B30','C2613F','CD6041','DE815A','BE552E']

def ground(rx,ry,col):
    for i in range(26):
        a=i*pi*2/26
        r=rand(.43,.87)
        blob(rx*cos(a)*r,ry*sin(a)*r,.12,rx*.376,ry*.39,.25,choice(col),.23,1,a)
def ingots(x,y,z,k=5,palette=KILN,scale=1):
    old=shift(x,y,z,scale=scale)
    for j in range(k):
        for i in range(2+j%2):
            box(i*.52-.26*(1+j%2),0,.115+j*.232,.491,1.21,.229,SNOW if winter() and j==k-1 else choice(palette))
    restore(old)
def ice_crystal(x,y,z,r,h):
    prev=shift(x,y,z,rot=rand(-pi,pi))
    col=choice(['CBEDF0','AECDD4','DDFBFD','A6D7F1','D1F9EA'])
    slope=rand(-.63,.64)
    pole((0,0,0),(slope,0,h*.78),r,col,5,r*.88)
    pole((slope,0,h*.78),(slope*1.28,0,h),r*.881,'E8F4FC',5,.02)
    restore(prev)
def rocks(kind):
    stone=kind=='coppervein'
    ground(1.95,1.85,STONE)
    for j in range(19):
        x,y=rand(-1.6,1.4),rand(-1.54,1.44)
        h=rand(.65,1.28)*max(.32,1.5-.47*hypot(x,y))
        blob(x,y,h*.54,.65,.63,h*.59,choice(['4F525A','655D63','50484B','736968']),.25,1,rand(0,pi))
        if stone:
            blob(x+.1,y-.17,h*.87,.43,.4,.38,choice(['CC613B','F38845','53B4A3','679C86','E2894F']),.31,1,rand(0,pi))
    if not stone:
        for i in range(23):
            x,y=rand(-1.43,1.32),rand(-1.48,1.28)
            ice_crystal(x,y,.4,rand(.12,.38),rand(.8,2.1)*max(.61,1.78-.6*hypot(x,y)))
    if winter():
        for _ in range(14):
            blob(rand(.68,1.89),rand(-1.86,1.45),.33,.51,.47,.26,SNOW)
def claybank():
    ground(2.14,1.79,CLAY)
    for i in range(3):
        for j in range(5-i):
            x=j*.87-1.65+i*.42
            y=.54+i*.25
            blob(x,y,.31+.42*i,.92,.84,.61,choice(CLAY),.2,1,rand(0,1))
            if winter() and i==2:blob(x,y,.65+.41*i,.94,.92,.29,SNOW)
    for i in range(5):
        blob(rand(-1.53,1.56),rand(-1.44,-.41),.31,.43,.36,.35,choice(['BE5537','D17848','F9B585']))
def pool(salt=False):
    ground(2,1.79,['BCA898','B5A48F','E0D6C2'] if salt else STONE)
    for j in range(26):
        a=j*2*pi/26
        r=rand(1.79,1.98)
        color=choice(['F8EED7','EFE4DB','D0C3B5'] if salt else STONE)
        x,y=cos(a)*r,sin(a)*r
        h=rand(.34,.69)
        blob(x,y,.3,.48,.47,h,color)
        if winter():blob(x,y,h+.19,.44,.51,.22,SNOW)
        if j in [0,6,8,12] and not salt:plant(x,y,.68,.32)
    cyl(0,0,.315,1.87,.2,'94CDAF' if salt else '32ABA8',26)
    cyl(0,0,.42,1.4,.03,'81AD97' if salt else '177D8B',16)
    for j in range(8):
        blob(rand(-1.02,1.01),rand(-1.01,1.04),.455,.22,.059,.04,choice(['DAFFF3','ADEDDE']))
    if salt:
        for j in range(10):
            x,y=rand(-1.62,1.62),rand(-1.48,-.57)
            blob(x,y,.6,.541,.372,rand(.41,.81),'FCF3E1')
    else:
        for j in range(7):
            t=rand(0,pi)
            blob(1.57*cos(t),1.57*sin(t),.45,.54,.58,rand(.65,1.3),choice(STONE))
def crocus():
    ground(2.21,1.96,LEAF if not winter() else [SNOW,'E2EBF5'])
    for i in range(39):
        x,y=rand(-1.68,1.62),rand(-1.72,1.61)
        h=rand(.42,1.09)
        for j in [-1,1]:
            pole((x,y,.1),(x+.28*j,y,h*.95),.086,choice(LEAF),5,.039)
        if winter() and i%3:continue
        cyl(x,y,h,.068,.45,choice(['9132A3','BE59DA','7841B8','A85FDD']),6,.25)
        cyl(x,y,h+.223,.064,.14,'FBC64D',5)

SITES={
    'claybank':claybank,'coppervein':lambda:rocks('coppervein'),'crystal':lambda:rocks('crystal'),
    'hotspring':pool,'brine':lambda:pool(True),'crocus':crocus
}
WORKS={}

def vase(x,y,z=0,s=1,palette=GLAZE):
    o=shift(x,y,z,scale=s)
    col=choice(palette)
    cyl(0,0,.23,.25,.46,col,12,.43)
    cyl(0,0,.535,.43,.16,col,12,.415)
    cyl(0,0,.72,.415,.21,col,12,.227)
    cyl(0,0,.885,.23,.14,col,12,.26)
    cyl(0,0,.98,.299,.08,choice([IVORY,GOLD]),12)
    cyl(0,0,1.023,.235,.03,DARK,12)
    cyl(0,0,.54,.44,.084,IVORY,12)
    for i in [-1,1]:
        pole((i*.37,0,.47),(i*.562,0,.749),.069,col)
        pole((i*.562,0,.749),(i*.24,0,.84),.069,col)
    restore(o)

def wagon(x,y,z=0,s=1,cargo=True):
    o=shift(x,y,z,scale=s)
    box(0,0,.81,1.82,2.318,.24,WOOD[0])
    for i in range(3):
        for side in [-1,1]:
            box(side*.845,0,1.03+i*.231,.165,2.439,.21,choice(WOOD))
            box(0,1.13*side,1.03+i*.231,1.64,.17,.21,choice(WOOD))
    for sign in [-1,1]:
        box(sign*.56,-1.88,.711,.144,2.423,.16,TIMBER,(-.16,0,0))
        wheel(1.103*sign,.1,.77,.721,12,.098,False)
        pole((sign*1.193,.1,.77),(sign*1.291,.1,.77),.13,GOLD)
    if cargo:
        crate(-.21,-.413,.94,.85,['864533','A86943','C4884A'])
        sack(.331,-.15,1.09,IVORY,1.32)
        barrel(-.26,.62,.921,.991)
    restore(o)
def bank_pit(what):
    if what=='clay': claybank()
    else: rocks(what)
    old=shift(-.372,.321,0,scale=.93)
    for y in [0,1.7]:
        for x in [-1.88,1.89]:
            box(x,y,1.614,.251,.25,3.34,TIMBER)
            beam((x,y,2.22),(x*.47,y,3.283),.215,'946339')
        box(0,y,3.323,4.522,.226,.281,'895533')
    if what=='clay':
        roof(4.17,1.701,3.48,1.063,THATCH,y=.86)
        for k in range(3):
            box(-.58,.39*k,1.979,.19,1.54,.18,choice(WOOD))
    else:
        h=5.912 if what=='coppervein' else 4.598
        for x in [-1,1]:
            beam((1.9*x,0,3.46),(.91*x,.511,h),.29,TIMBER)
            beam((1.9*x,1.75,3.46),(.91*x,.511,h),.29,TIMBER)
        box(0,.51,h,2.573,.27,.32,choice(WOOD))
        if what=='coppervein':
            wheel(.99,.48,h-.676,.81,12,.252,False)
            roof(2.1,1.232,h+.22,.74,COPPER,y=.46)
        else:
            flag(.79,.29,h,1.085,'5AABE0')
            pole((-1,0,h),(1,0,h),.251,STRAP)
        pole((.84,.521,h-.3),(.84,-.41,1.36),.05,THATCH[2])
        pole((.84,.521,h-.3),(.84,2,.946),.05,THATCH[2])
    restore(old)
    wagon(1.21,-.756,s=.671)
    if what=='clay':ingots(-1.34,-1.83,0,5,CLAY,.831)
    elif what=='coppervein':crate(-1.01,-1.74,.01,1.21,['2B9488','CC6D3B'])
    else:
        for j in range(7):ice_crystal(rand(-1.72,-.53),rand(-1.869,-1.33),0,.24,rand(1.04,2.297))
def claypit():bank_pit('clay')
def brickworks():
    base=shift(-.43,.41)
    foot(0,0,3.641,3.43)
    for i in range(10):
        z=.47+i*.262
        box(0,0,z,3.581,3.43,.274,'A84B2D')
        for j in range(5):
            x=j*.69-1.386
            box(1.816,x,z,.152,.662,.243,choice(KILN))
            box(x,-1.71,z,.648,.154,.243,choice(KILN))
    box(0,0,3.078,4.07,3.789,.24,STRAP)
    for x in [-.881,.882]:
        for i in range(12):
            cyl(x,.53,3.22+i*.29,.75-i*.025,.29,choice(KILN),9,.725-i*.025)
            if i in [1,10,11]:cyl(x,.53,3.29+i*.29,.827-i*.025,.129,STRAP,9)
        cyl(x,.53,6.611,.44,.08,DARK,9)
        box(x,-1.871,1.033,1.23,.197,1.44,STRAP)
        box(x,-1.971,.924,.98,.177,1.07,'48231B')
        for j in range(12):blob(x+rand(-.36,.36),-2.056,.628+rand(0,.359),.16,.09,.226,choice([EMBER,GLASS]))
    if winter():box(0,0,3.24,4,3.72,.169,SNOW)
    restore(base)
    ingots(1.911,-.81,.021,5,KILN,.937)
    ingots(1.92,.61,0,8,KILN,.968)
    ingots(-1.72,-2.24,0,3,KILN,.767)
def pottery():
    prev=shift(-.44,.637)
    lodge(3.57,3.12,2.786,1.784,COPPER,'DEC182',True,'496554')
    chimney(-1,.69,4.76,.73)
    restore(prev)
    o=shift(.71,-1.91,0,scale=.88)
    awning(3.29,1.46,2.013,['DA873B','FFF1B9'])
    box(0,0,.414,3.28,1.337,.833,WOOD[1])
    for i in range(4):vase(-1.141+i*.76,-.178,.841,.795)
    restore(o)
    vase(1.997,.952,.01,1.57)
    vase(2.23,-.171,.01,1.08)
    vase(1.953,1.98,.01,.881)
def saltpan():
    for i in [0,1]:
        for j in [0,1]:
            x,y=2.431*i-1.21,2.43*j-1.21
            for k in [-1,1]:
                box(x+1.103*k,y,.308,.173,2.34,.612,choice(WOOD))
                box(x,y+1.113*k,.308,2.351,.171,.611,choice(WOOD))
            box(x,y,.242,2.195,2.196,.47,choice(['8DC7BE','BDD8D1','69BCB4']))
            if i!=j:
                for t in range(7):
                    blob(x+rand(-.55,.55),y+rand(-.46,.54),.48,.564,.536,rand(.343,.871),'F5EED6')
    for i in range(3):sack(-2.05+i*.828,-2.29,0,IVORY,1.328)
    old=shift(-1.13,1.473,0)
    scaffold(2.28,1.8,2.178,False)
    roof(2.28,1.88,2.18,1.021,SLATE)
    restore(old)
    flag(-1.921,1.111,3.031,1.361,'F7EECC')
def cooper():
    old=shift(-.429,.713)
    scaffold(3.784,3.16,2.611)
    roof(3.91,3.198,2.689,1.65,THATCH)
    for y in [-.575,.694]:
        for x in [-1,0,1]:barrel(x,y,0,1.056)
    restore(old)
    for x,y,s in [(-1.653,-1.664,1.48),(1.552,-1.74,1.39),(.313,-1.75,1.17),(2.194,.635,1.62),(2.12,1.945,1.13)]:
        barrel(x,y,0,s)
    barrel(2.136,1.056,1.472,.91)
    wheel(-.73,-1.95,.696,.65,12,.084,False)
def preserve():
    lodge(4.04,3.416,2.884,2.338,SAGE,'D99863',True,'7A3632')
    chimney(.814,.872,5.16)
    for z in [1.051,1.781]:
        box(2.327,-.137,z,.51,3.211,.172,TIMBER)
        for j in range(5):vase(2.399,-1.314+j*.576,z+.083,.504,['75A463','998B34','B03B34'])
    for y in [-1.406,1.202]:box(2.599,y,1.18,.126,.12,2.33,TIMBER)
    barrel(-1.408,-2.271,0,1.12,['B1BAAD','FEEDC6'])
    crate(1.213,-2.274,0,1.178,['A35A31','879A3A','CB4935'])
def copperpit():bank_pit('coppervein')
def crystalpit():bank_pit('crystal')
def steelworks():
    o=shift(-.89,.231)
    furnace(0,0,1.143,'795345')
    for i in range(13):
        r=1.324-i*.051
        cyl(0,0,1.401+i*.397,r,.392,choice(['7C4935','8A4C36','BB6946']),10,r-.051)
        if i in [1,4,9,12]:cyl(0,0,1.534+i*.397,r+.114,.182,STRAP,10)
    cyl(0,0,6.379,.622,.06,DARK,10)
    for side in [-1,1]:
        pole((side*1.51,.07,0),(side*1.51,.07,4.63),.193,STRAP)
        pole((side*1.58,.07,4.574),(side*.71,.07,4.97),.192,STRAP)
    restore(o)
    prev=shift(1.53,.904)
    scaffold(1.571,2.852,2.971)
    roof(1.655,2.925,2.975,1.092,SLATE)
    for y in [-.6,.55]:ingots(0,y,0,7,SLATE,.74)
    restore(prev)
    ingots(1.47,-1.619,0,4,['BBBDC2','73899B','A8A4A1'],1.024)
def gear(x,y,z,r=1,a=0):
    old=shift(x,y,z,rot=a,scale=r)
    for i in range(12):
        theta=i*pi/6
        box(0,.93*cos(theta),.93*sin(theta),.221,.27,.172,'C68026',(theta,0,0))
        box(0,.784*cos(theta),.784*sin(theta),.26,.224,.425,GOLD,(theta,0,0))
        if i%2==0:beam((0,0,0),(0,.78*cos(theta),.78*sin(theta)),.183,'CE893A')
    pole((-.3,0,0),(.32,0,0),.277,TIMBER)
    pole((-.324,0,0),(.34,0,0),.139,GOLD)
    restore(old)
def gearworks():
    lodge(3.861,3.881,3.351,1.77,SLATE,'7C8580',False)
    chimney(-1.14,.739,5.437)
    gear(2.134,.331,1.811,1.238)
    gear(2.147,-1.063,.759,.61)
    gear(.128,-2.01,3.596,.908,-pi/2)
    for i in [-1,1]:window(i*1.317,-1.946,1.775,.562,1.144)
    crate(-1.511,-2.436,0,1.02)
    ingots(1.284,-2.252,0,6,SLATE,.646)
def cartwright():
    o=shift(-.49,.624,0)
    scaffold(3.63,3.14,2.789)
    roof(3.82,3.184,2.804,1.466,BARK)
    for i in [-1,1]:wheel(1.94,i*.712,1.39,.704,12,.106,False)
    restore(o)
    wagon(-.839,-.13,0,.82,False)
    wagon(1.501,-.472,0,.825,False)
    for i in range(4):box(-1.737,-2.321,.083+.156*i,1.794,.61,.138,choice(WOOD))
def station():
    o=shift(-.84,.412)
    lodge(3.1,3.591,3.631,1.83,SLATE,'C68041',True,'5C2D22',False)
    for s in [-1,1]:
        box(s*.592,-1.863,1.41,1.14,.151,2.79,choice(WOOD))
        beam((s*.09,-1.967,.273),(s*1.014,-1.967,2.594),.153,TIMBER)
    restore(o)
    flag(-.894,.371,5.434,1.569,'F5A52F')
    wagon(1.416,.051,0,.921)
    for i in range(3):crate(-1.286+i*.588,-2.093,.054,.678)
    crate(-1.017,-2.085,.56,.633)
def rowhouse():
    for i in [-1,1]:
        o=shift(1.23*i,0)
        lodge(2.445,4.271,4.353,1.793,COPPER if i==1 else SLATE,'BF674C',False,beams=False)
        box(0,0,2.446,2.57,4.422,.193,IVORY)
        for z in [1.364,3.366]:
            for y in [-1.31,0,1.31]:window(1.253,y,z,.75,1.051,1,'3E494C')
        for x in [-.56,.56]:window(x,-2.136,3.347,.636,.99)
        window(0,-2.124,4.916,.46,.612)
        roof(1.63,.21,2.166,.485,SLATE,y=-2.413,over=.14)
        chimney(.534,1.265,6.117,.55)
        restore(o)
        plant(2.101*i,-2.34,0,.447,['FF9641','F84732'])
WORKS.update({f.__name__:f for f in (claypit,brickworks,pottery,saltpan,cooper,preserve,copperpit,steelworks,gearworks,cartwright,station,rowhouse,crystalpit)})

def book(x,y,z,w=.81,d=.64,h=.24,cover=None):
    col=cover or choice(['3D585D','206859','AB452B','7E2A1B','45415E'])
    box(x,y,z+h*.485,w,d,h*.79,'EBDCA8')
    for i in [0,1]:box(x,y,z+h*i,w+.05,d+.053,.035,col)
    box(x,y-d*.5,z+h*.5,w+.05,.07,h,col)
    for i in [-1,1]:box(x+i*w*.364,y-d*.5-.036,z+h*.5,.059,.035,h,GOLD)
def books(x,y,z=0,s=1,k=4):
    old=shift(x,y,z,scale=s)
    for j in range(k):book(rand(-.075,.07),rand(-.063,.08),j*.281)
    restore(old)
def paper(x,y,z,h=.723):
    for j in range(8):
        box(x,y,z+(h/8)*(j+.5),.96,.71,h/8,choice([IVORY,'F1E5D0','E4CB9D']),(0,0,rand(-.059,.06)))
    box(x,y,z+h*.5,.174,.74,h+.025,'9F362F')
def papermill():
    o=shift(-.638,.611)
    lodge(3.311,3.31,2.984,1.379,OCEAN,'EEE3CA',False)
    window(0,-1.661,3.378,.606,.482)
    restore(o)
    wheel(1.609,.713,1.633,1.47,16,.797)
    for x in [-2.15,1.391]:
        cyl(x,-2.167,1.341,.078,2.682,WOOD[3])
    beam((-2.15,-2.167,2.525),(1.391,-2.167,2.52),.079,TIMBER)
    for i in range(4):box(-1.691+i*.861,-2.171,2.04,.683,.062,.974,IVORY,(-.192,0,.09))
    paper(1.765,-1.825,0,1.04)
    paper(-1.31,-1.996,0,1.152)
def pen(x,y,z,s=1):
    o=shift(x,y,z,rot=.38,scale=s)
    beam((0,0,0),(1.319,0,2.424),.078,GOLD)
    for j in range(11):
        t=j/10
        q=.34*(.3+sin(t*pi))
        for side in [-1,1]:
            box(.343+.98*t+.44*q*side,0,.61+1.76*t+.062,q,.079,.21,IVORY if side==1 else 'D2CEC2',(0,-side*.34,0))
    restore(o)
def inkshop():
    lodge(3.481,3.122,2.736,2.175,['373748','423D53','3B394E','4F405C'],'DFB588',True,'483751')
    box(1.937,.421,1.089,.85,3.121,.179,TIMBER)
    for i in [-1,1]:box(2.19,.44+i*1.341,.597,.196,.19,1.152,TIMBER)
    for j in range(4):vase(2.149,.402+(j-1.5)*.76,1.14,.714,['432E66','271C48'])
    vase(-1.432,-1.974,0,1.285,['39295D'])
    pen(-1.412,-1.99,1.182,.701)
    paper(1.181,-2.097,0,.621)
    pole((-1.874,.329,.1),(-1.874,.329,4.881),.081,TIMBER)
    flag(-1.881,.337,3.093,1.28,'864B89')
def binder():
    lodge(4.122,3.291,3.061,2.317,['803E4F','AB5056','883548','9E3646'],'F7DEA1',True,'93373E')
    for x in [-1.346,1.346]:
        window(x,-1.649,1.643,.886,1.298)
    o=shift(.56,-1.863,2.762,rot=-.179,scale=1.57)
    book(0,0,0,.98,.651,.26,'256D5B')
    restore(o)
    for y in [-1.266,1.177]:
        box(2.417,y,.92,.667,.15,1.838,TIMBER)
    for z in [.073,.871,1.728]:
        box(2.422,-.059,z,.754,2.593,.12,TIMBER)
    for i in range(11):
        for z in [.473,1.249]:
            box(2.455,-1.062+i*.198,z,.62,.166,.62,choice(['9C4939','375E54','DFAC44','833E35','365366']))
    books(1.219,-2.178,.01,1.135,4)
    books(-1.195,-2.15,.041,.899,3)
def sail(x,y,z,width=1.838,height=1.897,col=IVORY):
    pole((x,y,z),(x,y,z+height+1.038),.078,TIMBER)
    for i in range(8):
        a=i*pi/8
        yp=y-.22*sin(a+.18);zp=z+.464+i*height/8
        box(x,yp,zp,width-.149*cos(a),.059,height/8+.072,col if i!=6 else 'B9492B',(cos(a)*.319,0,.28))
    pole((x-.573*width,y-.163*width,z+height+.428),(x+.573*width,y+.163*width,z+height+.428),.068,TIMBER)
def sailmaker():
    o=shift(-.971,.35)
    lodge(2.831,3.941,3.481,2.234,OCEAN,'EBD19E',True,'8B412F')
    for sign in [-1,1]:box(sign*.924,-1.971,1.872,.361,.169,2.466,'A03A35')
    restore(o)
    sail(1.714,.039,.88,1.778,2.688)
    for i in range(5):
        y=-1.89+i*.62
        pole((.62,y,.372),(2.349,y,.374),.287,choice([IVORY,'8EACB9','ECDDA5']),10)
    barrel(.186,-2.351,0,1.186)
def telescope(x,y,z,scale=1,angle=.17):
    o=shift(x,y,z,angle,scale)
    for i in range(3):
        a=i*2*pi/3
        pole((cos(a)*.81,sin(a)*.81,0),(0,0,1.238),.071,TIMBER)
    pole((-.68,0,.94),(.381,0,1.47),.19,GOLD,10,.261)
    pole((.25,0,1.407),(1.349,0,1.968),.289,'B36A2F',10,.391)
    for i in [.314,.848,1.34]:
        pole((i-.06,0,1.271+.5*i),(i+.071,0,1.328+.5*i),.444 if i>1 else .383,GOLD)
    pole((1.411,0,2.018),(1.489,0,2.046),.37,'629FB4')
    restore(o)
def surveyor():
    cyl(-.419,.147,1.721,1.931,3.435,PLASTER,8,1.759,off=pi/8)
    for k in range(8):
        a=k*pi/4
        old=shift(-.419,.147,rot=a)
        box(.753,-1.693,1.63,.153,.153,3.377,TIMBER)
        if k==0:door(0,-1.761,.119)
        elif k in (1,2,3):window(0,-1.691,1.795,.796,1.352,0,'405866')
        restore(old)
    for z in [.259,2.78,3.116,3.509]:
        cyl(-.419,.147,z,2.057 if z>3 else 1.976,.165,WOOD[0] if z<3 else SLATE[3],8,off=pi/8)
    for i in range(8):
        a=pi/4*i+pi/8
        cyl(-.419+1.956*cos(a),.147+1.956*sin(a),3.965,.081,.962,TIMBER)
    telescope(-.477,.165,3.59,1.509,-.181)
    flag(-1.713,.501,4.116,1.31,'D0A238')
    for i in range(3):
        pole((1.334,-.04+i*.461,.312),(1.841,-.029+i*.436,1.656),.219,IVORY)
    crate(1.896,-1.076,.084,.98)
def hull(x,y,z=0,s=1,finished=False):
    o=shift(x,y,z,scale=s)
    for i in range(10):
        y0=(i-4.5)*.471
        width=1.18*(1-.856*(abs(y0)/2.287)**2)
        t=(abs(y0)/2.3)**2
        box(0,y0,.741+t*.235,width*1.911,.481,.394,choice(WOOD))
        for side in [-1,1]:
            for j in range(3):
                box(side*width*(.779+j*.141),y0,.622+.256*j+t*.38,.17,.57,.281,choice(WOOD),(.231*y0,-side*.335,.36*y0*side))
            box(side*width*1.147,y0,1.331+t*.361,.156,.566,.137,GOLD if finished else TIMBER,(.161*y0,-side*.335,.36*y0*side))
    for j in [-1,0,1]:box(0,j*1.167,1.173,1.901-.356*abs(j),.326,.13,WOOD[4])
    for i in [-1,1]:
        pole((0,i*2.034,.737),(0,i*2.526,2.138),.134,TIMBER)
    if finished:
        sail(.065,0,1.124,2.425,2.933)
        flag(.065,0,4.75,1.36)
    restore(o)
def boatyard():
    hull(.624,0,0,.922)
    for i in [-1,1]:
        beam((-1.693,i*1.258,.073),(2.027,i*1.258,.531),.191,TIMBER)
        box(1.779,i*1.258,.671,.251,.22,1.349,choice(WOOD))
    for i in range(4):box(-1.61,.237,.174+i*.18,1.288,3.994,.177,choice(WOOD))
    old=shift(-1.608,.521)
    scaffold(1.36,3.11,2.559,False)
    roof(1.517,3.163,2.634,1.255,TILE)
    restore(old)
    pole((-1.637,.401,.39),(-1.637,.401,5.122),.158,TIMBER)
    pole((-1.637,.401,4.673),(1.082,.371,4.816),.113,TIMBER)
    pole((1.024,.376,4.784),(1.024,.376,1.205),.046,IVORY)
    barrel(-1.583,-2.081,0,1.153)
def port():
    for j in range(16):box(-1.24,(j-7.5)*.344,.359,2.553,.31,.23,choice(WOOD))
    for i in [-1,1]:
        for j in [-1,1]:cyl(-1.251+i*1.08,j*2.41,.55,.176,1.19,TIMBER)
    old=shift(-1.402,.784,.487)
    lodge(2.136,2.971,2.96,1.348,SLATE,'B66A39',False)
    window(1.081,-.11,1.627,.789,1.271,1)
    restore(old)
    hull(1.291,-.096,.03,.937,True)
    barrel(-1.867,-1.344,.491,1)
    crate(-.919,-1.895,.471,.86)
    sack(-1.832,-2.181,.447,IVORY)
WORKS.update({f.__name__:f for f in (papermill,inkshop,binder,sailmaker,surveyor,boatyard,port)})

def pane(x,y,z,w,h,side=0):
    o=shift(x,y,z,rot=side*pi/2)
    box(0,0,0,w+.127,.142,h+.15,'335C69')
    box(0,-.091,0,w,.081,h,choice(['7FC8C3','73B5C2','ACDCE4','72BDBF']))
    for i in [-.13,.14]:
        box(i*w,-.144,.12*h,w*.068,.013,h*.751,'D6F3F7',(0,.363,0))
    restore(o)
def glassworks():
    for i in range(10):
        r=1.996-i*.052
        cyl(-.61,.14,.231+i*.31,r,.304,choice(['966651','9C6342','82523F']),12,r-.05)
    for k in range(6):
        rad=1.778-k*.173
        cyl(-.61,.14,3.348+k*.321,rad,.359,SNOW if winter() else COPPER[k%len(COPPER)],12,rad-.228)
    for j in range(6):
        cyl(-.61,.14,5.117+j*.365,.635,.368,choice(KILN),10,.606)
    cyl(-.61,.14,7.168,.782,.162,STRAP,10)
    cyl(-.61,.14,7.259,.538,.088,DARK,10)
    furnace(-.404,-1.371,.864,'82523F')
    for j in range(2):
        for x in range(2):vase(1.752+x*.61,-1.563+j*.561,0,.621,GLAZE)
    for j in range(4):pane(1.391+j*.284,.664,1.136,1.957,2.762-j*.323,1)
    barrel(-1.854,-1.874,0,1.269,['87C4CF','E9F2EF'])
def optic():
    old=shift(-.624,.524)
    lodge(3.357,3.596,3.71,1.67,OCEAN,'A0C9C3',False)
    for i in [-1,1]:window(1.673,i*.856,2.48,.887,1.544,1,'385E75')
    restore(old)
    telescope(1.764,-.269,.01,.99,-pi*.467)
    for r,y,col in [(.765,-1.414,GOLD),(.638,-1.481,'39677D'),(.535,-1.537,'9FE2DC')]:
        pole((-.63,y,3.704),(-.63,y-.091,3.704),r,col,16)
    blob(-.823,-1.69,3.915,.186,.069,.154,'F2F9EE')
    pane(-1.642,-1.853,.897,.768,1.591)
    crate(.244,-2.11,0,.902,['92D3E2','CAEDE7'])
def dial(x,y,z,r,rot=0):
    o=shift(x,y,z,rot=rot,scale=r)
    for radius,offset,color in [(1,0,TIMBER),(.91,.13,GOLD),(.84,.234,'FFF0BE')]:
        pole((0,-offset+.091,0),(0,-offset-.071,0),radius,color,20)
    for i in range(12):
        a=i*pi/6
        box(.686*sin(a),-.354,.686*cos(a),.071,.053,.192,TIMBER,(0,a,0))
    for a,L in [(-1.041,.44),(.61,.662)]:
        beam((0,-.439,0),(L*sin(a),-.439,L*cos(a)),.089,'31262B')
    pole((0,-.43,0),(0,-.52,0),.115,'96532C')
    restore(o)
def clockmaker():
    lodge(3.739,3.394,3.346,2.409,['39405C','4B526A','343953','4D576B'],'EFBE7C',False)
    dial(0,-1.811,3.848,.915)
    gear(1.94,.286,2.12,.821)
    gear(1.943,-.746,1.293,.61)
    for side in [1,-1]:
        window(side*1.245,-1.728,1.661,.662,1.374)
    post_lantern(2.214,-1.317,2.52,.701)
    books(-1.212,-2.202,0,1.14,5)
    chimney(-.941,.747,5.342)
def hanging(x,y,z,s):
    o=shift(x,y,z,scale=s)
    cyl(0,0,.1,.443,.19,STRAP,6)
    cyl(0,0,.712,.569,1.176,'!FCA237',6,.553)
    for j in range(6):
        a=j*pi/3
        cyl(.565*cos(a),.565*sin(a),.742,.059,1.213,TIMBER,6)
    cyl(0,0,1.417,.769,.47,'237772',6,.298)
    cyl(0,0,1.782,.189,.28,GOLD,8)
    restore(o)
def post_lantern(x,y,h,s=1):
    cyl(x,y,h/2,.131,h,TIMBER,8)
    cyl(x,y,.392,.264,.786,SLATE[1],8,.184)
    hanging(x,y,h,s)
def streetlamp():
    # A mortised crossbar with a wrought hook and a copper storm lantern.
    cyl(0,0,.211,.31,.42,SLATE[1],8,.258)
    box(0,0,1.366,.215,.215,2.727,TIMBER)
    for h in [.546,2.636]:box(0,0,h,.251,.254,.114,STRAP)
    beam((0,0,1.794),(.548,0,2.36),.109,TIMBER)
    box(.326,0,2.386,1.417,.16,.177,'784024')
    if winter():box(.326,0,2.513,1.41,.186,.08,SNOW)
    pole((.849,0,2.346),(.849,0,2.05),.047,STRAP)
    hanging(.855,0,1.139,.584)
WORKS["streetlamp"]=streetlamp
def lanternwright():
    old=shift(-.676,.491)
    lodge(3.351,3.52,2.934,2.011,COPPER,'CF743B',False)
    restore(old)
    for y in [-.983,.799,1.918]:box(2.174,y,1.283,.173,.273,2.572,TIMBER)
    box(1.689,.481,2.668,1.446,3.624,.218,TIMBER)
    for j in range(3):
        x,y=2.33,-.497+j*.956
        pole((x,y,1.884),(x,y,2.633),.056,STRAP)
        hanging(x,y,1.263,.575)
    post_lantern(-1.87,-1.92,2.905,.852)
    barrel(.531,-1.865,0,.892,['7D462F','B56949'])
    hanging(.541,-1.896,.906,.596)
def lamp():
    o=shift(-.54,.381)
    lodge(3.664,3.283,2.741,1.461,['374663','45667E','3D526C'],'DCC894',True,'8D3322')
    restore(o)
    for x,y,z,s in [(-1.949,-1.738,2.618,.842),(1.115,-1.781,2.618,.842),(1.919,.473,4.429,1.053)]:
        post_lantern(x,y,z,s)
    for i in range(3):hanging(-.653+i*.557,-2.137,.111,.487)
    beam((-1.963,-1.751,2.546),(1.109,-1.748,2.546),.165,TIMBER)
def garden():
    for i in range(5):
        x=-1.97+i*.994
        box(x,0,.126,.841,4.421,.261,'845330' if not winter() else SNOW)
        for j in range(10):
            y=j*.444-1.961
            for k in [-1,1]:
                a=x+k*.196
                h=rand(.443,.86)
                blob(a,y,.349,.2,.23,.27,choice(LEAF))
                if winter():continue
                cyl(a,y,h,.097,.344,choice(['B466D6','9958CC','C056A7','D082E6']),6,.18)
                blob(a,y,h+.161,.066,.079,.084,'F7CD53')
    o=shift(-1.116,1.371)
    scaffold(2.356,1.84,2.114)
    roof(2.515,1.976,2.147,1.04,['9D4863','AF4D5C','A54A79','8C4159'])
    restore(o)
    fence(4.975,4.734,.661)
    crate(1.484,-2.141,0,.91,['A059B4','CA6137'])
def wintergarden():
    foot(0,0,4.514,4.574,.583)
    for i in [-1,1]:
        for j in range(-2,3):
            pane(2.158*i,j*.864,1.83,.766,2.431,i)
            pane(j*.864,2.161*i,1.83,.766,2.431,1+i)
        box(0,i*2.247,1.626,4.63,.068,.116,'376168')
        box(i*2.266,0,1.626,.083,4.679,.109,'376168')
        for j in range(6):
            cy=(j-2.5)*.763
            box(i*1.181,cy,3.662,2.741,.729,.104,choice(['A0DADD','8BDAE4','87C7D9']),(0,i*.518,0))
            beam((0,cy-.365,4.377),(i*2.353,cy-.365,3.012),.092,'376168')
        for j in range(3):
            t=j/2
            box(i*t*2.353,0,4.377-1.37*t,.135,4.708,.113,'376168')
    gable(0,0,3.043,4.333,4.412,1.243,'AFDBD8')
    door(0,-2.268,.32,1.074,2.096)
    for i in [-1,1]:
        beam((i*2.392,-2.29,3.031),(0,-2.29,4.38),.122,TIMBER)
        box(0,-2.343,2.973,4.69,.166,.142,TIMBER)
        for j in [-1,1]:box(2.234*i,2.211*j,1.671,.19,.19,3.087,TIMBER)
        plant(i*1.447,-2.47,0,.687,['DC342C','DD8C42'])
    for j in range(4):plant(2.42,j*1.021-1.51,0,.51,['F89B37','A23131'])
    chimney(-1.419,1.26,4.452,.585)
WORKS.update({f.__name__:f for f in (glassworks,optic,clockmaker,lanternwright,lamp,garden,wintergarden)})
def bottle(x,y,z,s=1,col='2A8A73'):
    o=shift(x,y,z,scale=s)
    cyl(0,0,.332,.327,.664,col,9)
    cyl(0,0,.711,.323,.141,col,9,.156)
    cyl(0,0,.888,.136,.217,col,9)
    cyl(0,0,1.018,.166,.125,GOLD,9)
    cyl(0,0,.372,.342,.219,IVORY,9)
    restore(o)
def apothecary():
    o=shift(-.361,.394)
    lodge(3.616,3.567,2.955,2.057,SAGE,'FFE4B5',True,'1D755A')
    restore(o)
    for j in [-1,1]:
        window(-.365+j*1.247,-1.378,1.551,.664,.961)
    box(1.86,-.128,.67,.833,3.241,1.339,'9F6A3C')
    for j in range(5):
        bottle(1.966,-1.34+j*.607,1.389,rand(.538,.929),choice(['218066','8F4359','4E6081']))
    pole((1.331,-1.491,2.846),(2.235,-1.491,2.846),.074,TIMBER)
    bottle(2.071,-1.596,1.432,1.239)
    for j in range(6):
        plant(1.818-j*.554,-2.244-rand(.02,.317),.017,.559,['9D5DBA','F07486'])
    chimney(-1.131,1.239,4.985,.566)
def college():
    old=shift(-.37,.091)
    lodge(3.912,4.662,4.587,2.047,['4C3561','5D4074','795480','5D3E6B'],'ECA76E',False,False,False,False)
    box(0,0,2.921,4.042,4.761,.233,'E6D2A1')
    for j in range(4):
        y=j*1.082-1.623
        for z in [1.671,3.78]:window(1.966,y,z,.69,1.071,1,'614036')
    for i in [-1,1]:
        for z in [1.74,3.761]:window(i*1.286,-2.348,z,.672,1.14)
        cyl(i*.75,-2.741,1.495,.183,2.81,IVORY,10)
        cyl(i*.75,-2.747,2.841,.244,.249,GOLD)
    door(0,-2.346,.237,1.367,2.375)
    roof(1.907,.511,3.047,.96,TILE,y=-2.547,over=.151)
    window(0,-2.337,5.193,.967,.917)
    chimney(-1.11,1.429,6.514)
    restore(old)
    o=shift(1.932,1.368)
    cyl(0,0,2.365,.948,4.707,'B86745',8)
    belfry(0,0,4.745,1.426,1.388,SLATE,True)
    restore(o)
    flag(1.94,1.37,6.869,1.315,'714194')
    books(1.711,-2.223,.013,1.165,4)
    plant(2.185,-.438,0,.628,['FF6746','EDBB48'])
def clocktower():
    foot(0,0,3.62,3.611,.891)
    box(0,0,2.914,3.216,3.208,4.283,'B35134')
    for i in [-1,1]:
        for j in [-1,1]:
            box(1.573*i,1.574*j,2.996,.381,.375,4.53,'DCA779')
            for k in range(9):box(1.572*i,1.577*j,.853+k*.519,.451,.434,.373,'DFC09A')
    box(0,0,5.902,3.252,3.245,2.694,PLASTER)
    for h in [4.521,7.168]:
        box(0,0,h,3.707,3.717,.267,TIMBER)
        box(0,0,h+.16,3.885,3.868,.169,SNOW if winter() else '7C492D')
    dial(0,-1.681,5.91,1.183)
    dial(1.691,0,5.91,1.183,pi/2)
    for i in [-1,1]:
        window(1.621,i*.641,2.564,.582,2.174,1)
    door(0,-1.717,.274,1.486,2.33)
    roof(1.98,.614,2.776,.985,SLATE,y=-1.892,over=.143)
    for j in range(7):
        r=3.284-j*.42
        cyl(0,0,7.492+j*.291,r,.343,SNOW if winter() else COPPER[j%len(COPPER)],4,r-.482,off=pi/4)
    blob(0,0,9.653,.277,.28,.346,GOLD)
    pole((0,0,9.694),(0,0,10.373),.072,STRAP)
    for s in [-1,1]:post_lantern(s*1.303,-1.969,1.945,.538)
WORKS.update({f.__name__:f for f in (apothecary,college,clocktower)})
