"""Six civic halls. Each standard carries the colour of the local profession."""
from industry import *

HEARTH='B53D29'
YEW='216552'
OAT='DC9221'
DELFT='28577D'
RUST='9B4130'
INK='744169'
PURPLE=['653B62','713952','9B556B','663E62','91485E']

def standard(x,y,z,hue,h=3.6):
    pole((x,y,z),(x,y,z+h),.076,TIMBER)
    cyl(x,y,z+h+.089,.13,.28,GOLD,7,.02)
    box(x,y,z+h-.192,1.04,.119,.123,TIMBER)
    box(x,y,z+h-.89,.852,.105,1.26,hue)
    box(x,y-.061,z+h-.84,.381,.089,.384,IVORY,(0,pi/4,0))
    for i in [-1,1]:box(x+i*.327,y-.078,z+h-1.269,.047,.038,.98,GOLD)
    for i in range(5):box(x+(i-2)*.171,y,z+h-1.51,.172,.108,.76-.14*abs(i-2),hue)

def cone(x,y,z,r,h,pal,sides=8):
    cyl(x,y,z,r*1.047,.115,TIMBER,sides)
    for j in range(6):
        a=(1-j/6)*r
        b=max(.028,a-r*.196)
        cyl(x,y,z+.12+h/6*(j+.5),a,h/6+.053,SNOW if winter() else pal[j%len(pal)],sides,b)
    cyl(x,y,z+h+.145,.094,.284,GOLD,8,.026)
    blob(x,y,z+h+.331,.149,.151,.158,GOLD,.012)
def roundwing(x,y,r,h,col,tiles):
    cyl(x,y,.448,r+.08,.878,choice(STONE),10)
    cyl(x,y,h*.5+.367,r,h-.71,col,10)
    for j in range(10):
        a=j*pi/5
        box(x+r*cos(a),y+r*sin(a),h*.5+.488,.128,.109,h-.744,TIMBER,(0,0,a))
    for z in [1,h-.14]:cyl(x,y,z,r+.106,.154,TIMBER,10)
    cone(x,y,h,r+.286,r*1.59,tiles,10)

def hearthcourt():
    old=shift(-.38,.416)
    lodge(3.72,3.92,3.9,1.85,TILE,'EAC28C',False)
    for i in [-1,1]:
        window(1.86,i*.87,1.722,.68,.75,1,HEARTH)
        window(1.86,i*.87,3.16,.68,.8,1,HEARTH)
        window(i*1.255,-1.96,1.67,.71,1.161)
    for i in [-1,0,1]:window(i*1.07,-1.966,3.123,.71,.93)
    chimney(-.94,.43,6.4)
    restore(old)
    roundwing(1.59,.84,1.081,4.94,'EFCC9F',TILE)
    flag(1.62,.87,6.811,1.312,HEARTH)
    for z in [2.1,3.81]:
        window(2.63,.841,z,.69,.922,1)
    old=shift(-.48,-2.09)
    awning(2.489,1.324,2.38,[HEARTH,IVORY])
    restore(old)
    standard(1.257,-1.898,0,HEARTH)
    plant(2.184,-1.778,.15,.617,['E99539',HEARTH])
    post_lantern(-1.946,-2.344,2.676,.784)

def woodward():
    old=shift(-.46,.377,rot=pi/2)
    lodge(3.987,3.613,2.92,1.899,SAGE,'B88C60',False,YEW)
    restore(old)
    pine(-1.98,-1.018,6.341,.97)
    pine(-1.427,-1.778,4.235,.823)
    for i in [-1,1]:
        box(1.575,i*.762,2.74,.284,.29,5.287,TIMBER)
        box(.015,i*.762,2.74,.284,.29,5.287,TIMBER)
    box(.804,.049,5.262,2.241,2.313,.278,choice(WOOD))
    belfry(.782,.039,5.352,1.935,1.319,SAGE,False)
    for i in [-1,1]:
        box(.804,.048+i*.946,5.82,2.161,.143,.167,choice(WOOD))
        box(.804+i*.946,.048,5.82,.143,2.161,.167,choice(WOOD))
    flag(.716,.037,7.753,1.477,YEW)
    standard(.207,-2.14,0,YEW)
    logs(1.623,-1.752,.03,5,.19,1.428)
    barrel(-.653,-1.974,.03,.946)
    plant(2.306,1.341,.11,.68,[OAT])

def grange():
    old=shift(-.783,.22)
    lodge(3.27,4.137,3.588,2.07,THATCH,'BB5E34',False)
    for i in range(3):
        box(1.641,-1.2+1.2*i,1.879,.127,.13,3.226,TIMBER)
    for k in [-1,1]:
        window(k*1.022,-2.074,2.198,.47,.867)
    roof(2.141,.553,2.494,.85,THATCH,y=-2.19,over=.131)
    restore(old)
    for j in range(2):
        y=.975-j*1.675
        h=5.48-j*1.638
        cyl(1.641,y,h*.51,.881,h,'E5B975',12)
        for i in range(12):
            a=i*pi/6
            box(1.641+cos(a)*.875,y+sin(a)*.875,h*.5,.041,.056,h,'C88D49',(0,0,a))
        for i in range(4):
            cyl(1.641,y,.31+i*(h-.49)/3,.94,.149,TIMBER,12)
        cone(1.641,y,h,1.041,1.311,TILE,12)
    for i in range(6):sack(.4+i%3*.67,-2.276,.012+(i//3)*.792,choice(THATCH),.815)
    standard(-2.152,-2.226,.04,OAT)
    flag(-.593,.79,5.474,1.654,OAT)

DISTRICTS={f.__name__:f for f in (hearthcourt,woodward,grange)}

def quay():
    # River keep and a light in the fog.
    for i in range(14):
        box(0,(i-6.5)*.373,.347,5.29,.355,.214,SNOW if winter() else choice(WOOD))
    for i in [-1,1]:
        for j in [-1,0,1]:cyl(i*2.393,j*2.28,.489,.193,.978,TIMBER,8)
    old=shift(-.86,.307,.459)
    lodge(3,3.771,2.631,1.595,OCEAN,IVORY,True,DELFT)
    restore(old)
    cyl(.874,1.432,3.371,1.154,6.117,IVORY,10,.788)
    for i in range(3):
        cyl(.874,1.432,1.268+1.813*i,1.154-.105*i,.855,DELFT,10,1.098-.105*i)
    cyl(.874,1.432,6.35,1.131,.189,TIMBER,10)
    cyl(.874,1.432,6.946,.713,1.111,GLASS,8)
    for i in range(8):
        a=i*pi/4
        box(.874+cos(a)*.71,1.432+sin(a)*.71,6.964,.093,.091,1.175,STRAP)
    cone(.874,1.432,7.553,1.044,.888,TILE)
    hull(1.428,-.737,.184,.677,False)
    sail(1.428,-.565,.995,1.39,1.884,'D4EBEC')
    standard(-2.117,-1.915,.471,DELFT,3.2)
    crate(.12,-1.998,.47,.713)
def artificers():
    old=shift(.48,.46)
    lodge(3.56,3.58,3.244,1.519,SLATE,'BD5F3F',False)
    for i in [-1,1]:window(1.78,.81*i,1.894,.867,1.176,1)
    restore(old)
    for i in range(2):
        x=-1.364-i*.561;y=1.471-i*1.719
        height=7.673-i*1.572
        cyl(x,y,height*.5,.704,height,'95462E',10,.496)
        for j in range(3):
            cyl(x,y,height-.44*j,.635,.164,STRAP,10)
        cyl(x,y,height+.03,.511,.189,'41201A',10)
        if winter():cyl(x,y,height+.16,.636,.116,SNOW,10);cyl(x,y,height+.184,.411,.12,'40252B',10)
    furnace(-1.41,-1.355,.861,'8A3F30')
    gear(2.431,.198,3.136,1.312)
    standard(.518,-2.117,0,RUST,3.253)
    ingots(1.844,-2.132,.042,5,['908282','A29997','776B6C'],.791)
    old=shift(.31,.42,4.805)
    box(0,0,.256,1.347,1.378,.46,'824634')
    for i in [-1,1]:
        box(0,i*.709,.228,1.347,.045,.298,EMBER)
    roof(1.617,1.618,.572,.694,SLATE)
    restore(old)
def lyceum():
    old=shift(-.479,.281)
    lodge(3.872,3.959,4.266,2.076,PURPLE,IVORY,False,INK)
    for x in [-1.31,0,1.31]:window(x,-1.981,3.278,.768,1.134)
    for i in [-1,1]:
        window(i*1.276,-1.98,1.56,.72,1.056)
        cyl(i*.761,-2.293,1.462,.162,2.356,'C8AC7B',10)
    roof(2.261,.433,2.648,.911,PURPLE,y=-2.396,over=.13)
    restore(old)
    roundwing(1.436,1.15,1.181,5.717,PLASTER,COPPER)
    for z in [1.78,3.378,4.864]:
        window(2.545,1.147,z,.676,.764,1)
        window(1.446,.004,z,.676,.774)
    flag(1.446,1.16,7.848,1.544,INK)
    books(1.671,-2.239,.112,1.237,4)
    standard(-2.151,-2.054,.076,INK)
    telescope(1.721,-1.126,1.327,.881,-.65)
    box(1.697,-1.14,.689,1.553,1.438,1.264,choice(STONE))
    box(1.697,-1.14,1.328,1.684,1.599,.146,SNOW if winter() else 'B09676')

DISTRICTS.update({f.__name__:f for f in (quay,artificers,lyceum)})
