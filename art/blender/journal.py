"""An illuminated mountain valley unfolding from the settlers' journal.

All positions are in model units. The book faces the camera. A -45° rotation
places the town on exactly the same two-to-one grid as the individual models.
Run tools/journal.sh --draft or tools/journal.sh --save.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from buildings import *
from wilds import WILDS
from industry import WORKS
from math import exp
import studio as lib
draft='--draft' in sys.argv
scene=studio(6 if draft else 32)
scene.render.film_transparent=False
scene.render.resolution_x=1280 if draft else 2048
scene.render.resolution_y=scene.render.resolution_x//2
axis=Vector((0,-cos(ELEVATION),sin(ELEVATION)))
scene.camera.location=axis*166 + Vector((0,0,3))
scene.camera.data.clip_end=600
scene.camera.rotation_euler=(-axis).to_track_quat('-Z','Y').to_euler()
scene.camera.data.ortho_scale=144
scene.world.node_tree.nodes["Background"].inputs['Strength'].default_value=.38
bpy.data.lights['September sun'].energy=3.74
bpy.data.lights['September sun'].color=(1,.72,.43)
bpy.data.objects['September sun'].rotation_euler=Vector((.72,-.36,-1)).to_track_quat('-Z','Y').to_euler()
bpy.data.lights['Rim'].color=(.58,.76,1)
bpy.data.lights['Rim'].energy=1.13
def light(name,pos,watts,color,size):
    data=bpy.data.lights.new(name,'POINT')
    data.energy=watts
    data.color=color
    data.shadow_soft_size=size
    obj=bpy.data.objects.new(name,data)
    obj.location=pos
    scene.collection.objects.link(obj)
light('Light on the vellum',(-24,-8,36),18500,(1,.84,.6),16)
light('The window',(26,35,38),21400,(.67,.77,1),19)
def material(code,dark,bright,scale,grain=1,warp=.22,bump=.1,metal=0):
    m=shade(code,bright)
    nodes=m.node_tree.nodes
    link=m.node_tree.links.new
    shader=nodes.get("Principled BSDF")
    shader.inputs["Metallic"].default_value=metal
    shader.inputs["Roughness"].default_value=.72-.42*metal
    tex=nodes.new("ShaderNodeTexCoord")
    noise=nodes.new("ShaderNodeTexNoise")
    mult=nodes.new("ShaderNodeVectorMath")
    mult.operation="MULTIPLY"
    mult.inputs[1].default_value=(scale,scale*grain,scale*grain)
    link(tex.outputs['Object'],mult.inputs[0])
    link(mult.outputs[0],noise.inputs['Vector'])
    noise.inputs["Scale"].default_value=1
    noise.inputs["Detail"].default_value=6
    noise.inputs["Distortion"].default_value=warp
    ramp=nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position=.22
    ramp.color_ramp.elements[1].position=.76
    ramp.color_ramp.elements[0].color=srgb(dark)
    ramp.color_ramp.elements[1].color=srgb(bright)
    link(noise.outputs[0],ramp.inputs[0])
    link(ramp.outputs[0],shader.inputs["Base Color"])
    relief=nodes.new("ShaderNodeBump")
    relief.inputs['Strength'].default_value=bump
    relief.inputs['Distance'].default_value=.11
    link(noise.outputs[0],relief.inputs['Height'])
    link(relief.outputs['Normal'],shader.inputs['Normal'])
for i,(a,b) in enumerate([('2B110B','6C3827'),('311414','7C452E'),('341413','764331'),('230E0D','6D3526')]):
    material('PLANK'+str(i),a,b,.084,16,.35,.021)
material('HIDE','441311','913825',2.11,1.4,1.2,.44)
material('VELLUM','C99559','FFE0A3',.59,1.4,.5,.19)
material('BRASS','AD602C','FFE381',.39,1,.1,.08,.71)
material('HILLS','4E742E','CAC24C',.3,1.5,.72,.26)
material('FERNS','2F512B','849B43',.39,1.5,.72,.29)
material('LAKE','0D7380','69C2C6',.351,3.2,.92,.32)
material('PATH','B16F38','F0BD73',.55,1.25,.37,.22)
def poly(points,paint):
    lib.model.shape(points,[tuple(range(len(points)))],paint)
def arc(a,b,r,col='BRASS',n=7):
    pole(a,b,r,col,n)
def ring(x,y,z,r,thickness,col='BRASS',sides=64):
    pts=[(x+cos(i*2*pi/sides)*r,y+sin(i*2*pi/sides)*r,z) for i in range(sides)]
    for a,b in zip(pts,pts[1:]+[pts[0]]):arc(a,b,thickness,col,6)
def chain(points,col='BRASS',thick=.069):
    for a,b in zip(points,points[1:]):arc(a,b,thick,col)
def stud(x,y,z,r=.28):
    cyl(x,y,z,r,.117,'533024',16)
    cyl(x,y,z+.12,r*.78,.18,'BRASS',14,r*.66)
    cyl(x,y,z+.24,r*.53,.066,'F6CC77',12,r*.3)
def desk():
    m=begin('Carved walnut table')
    for i in range(-8,9):
        idx=randint(0,3)
        box(0,i*10,-1.19,166,9.965,2.31,'PLANK'+str(idx))
        for sign in [-1,1]:
            stud(sign*65,i*10+3,-.11,.31)
    m.finish(.124)
def page(x,y=0):
    a=abs(x)
    return 3.64+1.04*sin(pi*a/44)-1.43*exp(-a*.49)+.115*cos(y*.09)
def paper(span,depth,dz,thick,color,edge,warp=.06):
    n=28
    for s in [-1,1]:
        v=[];polys=[];colors=[]
        for i in range(n+1):
            x=(i/n)**1.6*span*s
            for d in [-1,1]:
                y=depth*d+warp*sin(3.52*i/n)
                h=page(x,y)+dz
                v.extend([(x,y,h-thick),(x,y,h)])
        for i in range(n):
            a=4*i
            for q,f in enumerate([(1,5,7,3),(0,4,5,1),(2,3,7,6)]):
                p=tuple(a+j for j in f)
                polys.append(p if s>0 else p[::-1])
                colors.append(color if q==0 else edge)
        polys.append((n*4,n*4+2,n*4+3,n*4+1)); colors.append(edge)
        lib.model.shape(v,polys,colors)
def page_ink(x,y,d=.04):return (x,y,page(x,-30)+d)
def book():
    m=begin('The open chronicle')
    box(0,0,.54,87,63,.95,'HIDE')
    box(0,0,1.03,86.65,62.94,.22,'BRASS')
    box(0,0,1.26,86.38,62.87,.39,'HIDE')
    box(0,0,1.37,4.96,63.38,1.77,'HIDE')
    for i in range(11):
        dz=-2.15+i*.186
        paper(41.62+rand(-.34,.36),30.05+rand(-.3,.25),dz,.25,'VELLUM',choice(['C59962','DBAF70','BA834E','A7784A','DDB770']))
    paper(41.9,30.32,-.132,.183,'VELLUM','F4CB80')
    paper(41.79,30.26,0,.143,'VELLUM','CAA564')
    for side in [-1,1]:
        for y in [-1,1]:
            x=side*43.47
            v=[(x,y*31.56,1.59),(x-side*7,y*31.56,1.59),(x,y*24.56,1.59)]
            poly(v,'BRASS')
            box(x-side*3.47,31.52*y,.86,6.96,.213,1.6,'BRASS')
            box(x,28*y,.86,.218,6.98,1.6,'BRASS')
            stud(x-side*.72,30.79*y,1.67,.36)
            for t in [27.83,28.28]:
                chain([page_ink(side*(1+i*.51),y*t) for i in range(77)],'95623A',.036)
        for r in [38.97,39.41]:
            chain([(side*r,i,page(side*r,i)+.05) for i in range(-28,29)],'95623A',.043)
    for x in [0,18.8,-29.5]:
        col='882319' if x==0 else 'AF4E22' if x>0 else '305450'
        span=2.44 if not x else 1.62
        z=2.14 if not x else 2.75
        box(x,-28,z,span,5,.104,col)
        for t in [-1,1]:
            v=[(x,-30.45,z),(x+t*span*.5,-30.45,z),(x+t*span*.5,-34.85,.21),(x,-33.92,.21)]
            poly(v,col)
            arc((x+t*span*.41,-30.45,z+.02),(x+t*span*.41,-34.67,.25),.046,'D3A346')
    m.finish(.042)
desk()
book()

def river(y):
    return 3.53*sin(y*.203)+1.21*sin(y*.44)+.153*y
def breadth(y):
    return 2.33+.41*cos(.73*y)+.64*cos(.25*y)
def falloff(x,y):
    return ((x/37.3)**2+((y-1)/24.35)**2)**.5 + .023*sin(.75*x+.411*y)+.024*cos(.474*y-.94*x)
def grass(x,y):
    v=falloff(x,y)
    return 5.06+max(0,v-.54)*(.57+1.83*sin(.376*x-.42*y))+.079*sin(.56*x)*cos(.656*y)
def shore(x,y):
    return abs(x-river(y))-breadth(y)
def surface(x,y):
    if shore(x,y)<0:return 4.89
    return max(4.88,grass(x,y))
def valley():
    m=begin('Meadows and the bend in the river')
    # Contiguous faceted banks sit on a low earthen relief above the paper.
    v=[];fs=[];cl=[];n=130
    for i in range(n+1):
        for j in range(n+1):
            x=(i-n/2)*.595+rand(-.17,.17)
            y=(j-n/2)*.414+rand(-.14,.14)
            f=falloff(x,y)
            rise=max(0,min(1,(1.003-f)*22))
            top=grass(x,y)
            if shore(x,y)<0:top=4.66
            v.append((x,y,(top+rand(-.079,.079))*rise+(1-rise)*(page(x,y)-.3)))
    for i in range(n):
        for j in range(n):
            a=i*(n+1)+j
            x,y,z=v[a]
            f=falloff(x,y)
            if f>1.064: continue
            for p in [(a,a+1,a+n+1),(a+n+1,a+1,a+n+2)]:
                fs.append(p[::-1])
                if f>.971: col=choice(['75462C','896547','907044','9C633B','AD7E4A'])
                elif shore(x,y)<.8:col=choice(['9D8754','A2955E','B59155','8E734A','789341'])
                elif f>.82:col='FERNS'
                else:col='HILLS'
                cl.append(col)
    m.shape(v,fs,cl)
    pts=[]
    for i in range(-59,65):
        y=i*.39
        reach=river(y)
        w=breadth(y)
        z=4.906 if y>-21.84 else 4.906-1.34*min(1,(-21.84-y)*.67)
        pts.append([(reach+j*(w+.09),y,z) for j in [-1,1]])
        if abs(y)<22:
            for side in [-1,1]:
                if rand(0,1)<.48:
                    d=rand(.11,.53)
                    blob(reach+side*(w+.39),y,z+.048,d*1.1,d*.8,d*.89,choice(STONE),.21)
            if rand(0,1)<.8:
                x=reach+rand(-w*.82,w*.82)
                arc((x,y,z+.021),(x+rand(-.68,.68),y+rand(.12,.73),z+.026),rand(.019,.063),choice(['9CCCC2','9AC7B4','D1EDE0','39878D']))
    for a,b in zip(pts,pts[1:]):poly([a[0],a[1],b[1],b[0]],'LAKE')
    # A pool and a cascade at the paper's edge.
    for i in range(15):
        x=-1.921+i*.304
        y=-20.317+.3*cos(i)
        col=choice(['7AB6AB','277B86','368B97','86BFBB','409997'])
        pole((x,y,4.91),(x+.162,y-2.64,4.68),.181,col,7)
        pole((x+.162,y-2.64,4.68),(x+.18,y-3.06,3.24),.182,col,7)
        blob(x+.15,y-3.14,3.27,.51,.41,.25,choice(['E9EACB','A4CDC2','76B1BB']),.14,1)
    m.finish(0)
def mountains():
    m=begin('The passes')
    def crag(cx,cy,base,r,h,drift):
        sides=10; levels=[(0,1.22),(.34,.74),(.61,.47),(.82,.28),(1.009,.015)]
        ring=[]
        for i,(z,rad) in enumerate(levels):
            edges=[]
            for j in range(sides):
                a=j*2*pi/sides
                rough=rand(.74,1.32)*rad*r
                heights=z+(rand(-.11,.1) if i not in (0,4) else (0 if i==0 else .005))
                edges.append((cx+cos(a)*rough+drift*z,cy+sin(a)*rough*.72,z*h+base+(heights-z)*h))
            ring.append(edges)
        for i in range(len(levels)-1):
            for j in range(sides):
                p=ring[i][j]; q=ring[i][(j+1)%sides]
                a=ring[i+1][j];b=ring[i+1][(j+1)%sides]
                mist=['738392','535865','5C5F67','7A7871','857A6D','858785']
                pale=['FAF6EA','DEE2E3','F0EFE7','D8E0E3','E5E5DF']
                freeze=base+h*(levels[i][0]+.155)>11.6
                poly([p,q,a],choice(pale if freeze and rand(.11,1)>.32 else mist))
                poly([a,q,b],choice(pale if freeze or i>=2 and h>8 else mist))
    for x,y,r,h,angle in [(-27,15,6,9,-1),(-23,15.97,7,16.9,1.74),(-18,18.69,6,12,-1.8),(-13,19,5,9,-1.7),
        (-8,18,6,7,0),(-21,12.27,5,11,-1),(-15,13,4.7,6,1.1),(-27,10,5,5,1),
        (11,18,5.67,8,.82),(18,18.64,6.98,12.3,-.73),(22.36,15.31,5.96,15.4,.92),(28,13.8,4,8,1.75),
        (24.12,10.8,5.4,7.52,-1.2),(29,10.49,4.3,5,-.46),(15,13.3,5,6,1.51)]:
        crag(x,y,4.24,r,h,angle)
    for i in range(140):
        x=rand(-32,33);y=rand(7,18)
        if falloff(x,y)>.957 or shore(x,y)<3 or abs(x)<16:continue
        h=rand(.38,1.29)
        blob(x,y,5.04,h*1.43,h,h*1.83,choice(STONE),.3,1)
    m.finish(.012)
def crossing():
    m=begin('The alder crossing')
    # A curved cart road connects the two settlements. Visible rails and
    # stone footing flank an arched timber bridge.
    banks=[]
    for i in range(-63,64):
        x=i*.5
        y=-4+.91*sin(.26*x)
        h=grass(x,y)+.096
        banks.append([(x,y+r*1.04,h) for r in (-1,1)])
    for a,b in zip(banks,banks[1:]):
        if a[0][0]<-8 or a[0][0]>0:poly([a[0],b[0],b[1],a[1]],'PATH')
    for x in [-8.27,.18]:
        box(x,-4.61,5.17,.99,3.45,1.36,'998367')
    for x in [-7.14,-1.24]:
        for y in [-6.08,-3.14]:
            cyl(x,y,5.077,.313,2.63,'4A2D27')
    def point(i,y,d):
        return (-9.11+i*.433,-4.61+y,5.29+1.04*sin(i*pi/24)+d)
    for i in range(25):
        x,y,z=point(i,0,0)
        box(x,y,z,.425,3.07,.236,choice(WOOD))
        if i%4==0:
            for side in [-1,1]:
                x,y,z=point(i,side*1.41,0)
                box(x,y,z+.48,.21,.226,1.24,'673721')
                box(x,y,z+1.16,.29,.29,.13,'D69E4C')
    for side in [-1,1]:
        chain([point(i,side*1.41,1.02) for i in range(25)],'985228',.105)
        chain([point(i,side*1.33,-.223) for i in range(25)],'67402A',.192)
    for s in [-1,1]:
        for x in [s*10,s*24]:
            path=[(x+.996*sin(t*.32),t,grass(x,t)+.088) for t in range(-13,12)]
            for a,b in zip(path,path[1:]):
                poly([(a[0]-.61,*a[1:]),(a[0]+.61,*a[1:]),(b[0]+.62,*b[1:]),(b[0]-.62,*b[1:])],'PATH')
    m.finish(.016)
valley()
mountains()
crossing()

assets={**BUILDINGS,**WILDS,**WORKS}
geometry={}
def asset(id,x,y,z=None,size=1,spin=0,snow=False,invisible=False):
    z=grass(x,y)-.035 if z is None else z
    key=(id,snow)
    if key in geometry:
        obj=geometry[key].copy()
        bpy.context.collection.objects.link(obj)
    else:
        m=begin(id,snow)
        assets[id]()
        obj=m.finish(0 if id in WILDS else .024)
        geometry[key]=obj
    obj.location=(x,y,z)
    obj.rotation_euler.z=-pi/4+spin
    obj.scale=(size,)*3
    if invisible:
        obj.visible_camera=False
    return obj
def village():
    for id,x,y,scale,heading in [
      ('hall',-14.72,.49,1.25,.18),('cabin',-21.55,1.34,.952,-.1),
      ('house',-5.75,3.09,1.036,.21),('shed',-3.6,9.16,.802,.01),
      ('cabin',-21.59,-9.18,.87,-.085),('cabin',-5.73,-13.11,.795,.043),
      ('well',-8.16,-8.18,.74,.32),('field',14.15,-10.12,.99,.48),
      ('field',20.36,-9.102,.932,.42),('barn',14,5.66,.89,.092),('cabin',8.75,.74,.848,.194),
      ('house',27.81,.22,.84,-.13),('hives',29.53,-7.124,.77,.021),('fish',6.87,-12.24,.73,-.646)]:
        asset(id,x,y,size=scale,spin=heading)
    asset('mill',19.26,1.43,size=1.293,invisible=True)
    for side in (1,-1):
        asset('deer',side*26.74,-8.86,size=.827,spin=side*.933)
    for idx,(tx,ty,count,w,d,h) in enumerate([
        (-31,1,11,6,8,1.07),(-26,8,7,4,4,.8),(-26,-9,9,4,6,.646),
        (-11,11,7,5,3,.874),(-5,17,5,6,3,.937),(-20,7,7,6,3,.87),
        (30,6,9,4,6,1.13),(33,-4,6,4,7,.902),(9,17,6,2,5,.86),
        (21,8,8,4,2,.73),(7,8,4,1,3,.593),
        (-9,-16,4,6,1,.639),(11,-16,5,5,3,.649),(-19,-14,4,3,1,.76),
        (22,-13,2,3,1,.616),(-17,6,4,6,3,.76)]):
        rng=random.Random(idx+709)
        placed=[]
        for i in range(80):
            x=tx+rng.uniform(-w,w);y=ty+rng.uniform(-d,d)
            if falloff(x,y)>.947 or shore(x,y)<1 or any((x-u)**2+(y-v)**2<3.33*h for u,v in placed):continue
            f=rng.choice(['fir1','fir1','fir2','fir3','fir3','golden','oak','birch'])
            asset(f,x,y,z=grass(x,y)-.18,size=rng.uniform(.469,1.032)*h,spin=rng.uniform(-2,2))
            placed.append((x,y))
            if len(placed)==count:break
    rng=random.Random(804)
    for i in range(170):
        x,y=rng.uniform(-35,36),rng.uniform(-22,16)
        if falloff(x,y)>.94 or shore(x,y)<.63 or abs(y+4-.91*sin(.26*x))<1.22 or min(abs(abs(x)-24),abs(abs(x)-10))<1.24:continue
        asset(rng.choice(['flowers','flowers','pebble','bush']),x,y,size=rng.uniform(.371,.775))
    m=begin('Two orchards and a wayside cross')
    for x,y,n in [(-29,-3.06,4),(12.54,-6.51,5),(19.69,-6.77,2),(17.35,-13.35,3),(-22.4,-13.4,5),(-8.38,6,3)]:
        for i in range(n):
            xx=x+i*1.159;z=grass(xx,y)
            box(xx,y,z+.333,.145,.145,.842,'83522B')
            if i>0:
                for r in [.257,.55]:
                    beam((xx-1.15,y,z+r),(xx,y,z+r),.11,'B68650')
    for x,y in [(-24.33,-5.39),(10.41,-2.18),(-10.39,-2.88),(24.56,-6.13)]:
        z=grass(x,y)
        cyl(x,y,z+1,.115,2.5,TIMBER)
        box(x-.29,y,z+2.02,1.79,.26,.32,'955427')
        box(x+.27,y,z+1.52,1.36,.24,.312,'AF6734')
    m.finish(.017)
village()
import stationery
stationery.compass(-50,-11)
stationery.candles()
stationery.letter()
stationery.quill()
stationery.roll()
light('Candlelight',(-49,16,15.61),13400,(1,.416,.102),4.61)
light('Tallow',(-49,8,7.43),3805,(1,.384,.079),2.3)

def scribes():
    m=begin('The old survey')
    def pt(x,y,extra=0):
        return (x,y,page(x,-30)+.066+extra)
    def stroke(coords,color='A07243',thickness=.043,extra=0):
        chain([pt(x,y,extra) for x,y in coords],color,thickness)
    def spruce(x,y,r):
        stroke([(x,y-.37*r),(x,y+1.6*r)])
        for i in range(3):
            w=.63*r-.127*r*i;yy=y+i*.456*r
            stroke([(x-w,yy),(x,yy+.827*r),(x+w,yy)])
    for side in [-1,1]:
        for i in range(11):
            x=side*rand(33.4,37);y=rand(-17.4,17.34)
            if falloff(x,y)<1.064:continue
            spruce(x,y,rand(.32,.74))
        for i in range(6):
            x=side*(18+i*3.32); y=rand(20,23.4)
            k=rand(2,4)
            stroke([(x-k,y),(x,y+k),(x+2.71,y)],'805236',.071)
            stroke([(x-1.84,y+.21),(x+.01,y+k-.9)])
            for j in range(3):stroke([(x+.7*j,y+k*.731-.635*j),(x-.422+.7*j,y+k*.587-.663*j)])
        for k in range(4):
            y=rand(-25.5,-22)
            x=side*rand(14,23)
            for i in range(13):
                w=rand(.144,.926)
                stroke([(x,y),(x+w,y+rand(.01,.311))],'BA8B57',.039)
                x+=w+.15
        for j in range(3):
            pts=[]
            for i in range(108):
                y=i*.427-23
                x=side*(32.55+.146*j+1.44*cos(.55*y)+3.41*cos(.234*y+j*.153))
                if falloff(x,y)>1.01:pts.append((x,y))
                elif pts:stroke(pts,'B78C53',.051);pts=[]
            if pts:stroke(pts,'B78C53',.051)
        for j in [-1,1]:
            x=37*side; y=j*25.37
            for r in [1,1.67]:
                stroke([(x+r*cos(i*pi/6),y+r*sin(i*pi/6)) for i in range(13)],'9C6133',.075)
            for i in range(8):
                a=i*pi/4
                poly([pt(x,y,.02),pt(x+2.145*cos(a),y+2.145*sin(a),.02),pt(x+.68*cos(a+.912),y+.68*sin(a+.912),.02)],'A36232')
        for i in range(42):
            x=side*(33+.908*(19.2-.82*i)*.206)
            y=11-.813*i
            if falloff(x,y)<1:continue
            stroke([(x,y),(x-.076*side,y-.406)],'A44424',.112,.044)
        for i in range(22):
            x=(i-11)*.64+side*22
            y=-19.77+rand(-.4,.43)
            if falloff(x,y)<1.05:continue
            stroke([(x,y),(x+.25,y+.832),(x+.527,y+.212)],'996335',.041)
    m.finish(0)
def wheat():
    m=begin('A sheaf of barley')
    for sprig in range(9):
        old=shift(43.11,32.14,.87+rand(0,.88),rot=rand(-.38,.37))
        slant=rand(-.12,.12)
        pole((-10,0,0),(10,0,.8),.083,'E6B75C')
        span=rand(-.87,3.72)
        for j in range(8):
            for side in [-1,1]:
                x=span+4+j*.753
                y=side*(.452-j*.025)
                h=(x+10)*.041
                blob(x,y,h,.82,.311,.306,choice(THATCH),.07,2,side*.545)
                pole((x+.31,y,h),(x+3.66,y*3,.79),.048,'D99B4A',5,.01)
        restore(old)
    m.finish(0)
def herbs():
    m=begin('Mountain fir boughs')
    rng=random.Random(711)
    for k in range(16):
        side=1 if k%2 else -1
        cx=side*(47+rand(-6,12)); cy=rand(-43,-29) if k<6 else rand(31,45)
        if k<6 and side==-1:continue
        old=shift(cx,cy,.73,rot=rng.uniform(-pi,pi),scale=rand(.7,1.31))
        for j in [-1,0,1]:
            angle=shift(rot=j*.6)
            pole((0,0,0),(7.7,0,.87),.211,'67321B',7,.073)
            for i in range(23):
                x=i*.324
                for s in [-1,1]:
                    col=choice(PINE)
                    pole((x,0,x*.117),(x+1.312,s*rand(.411,1.442),rand(.1,1.06)+x*.129),.151,col,5,.032)
            restore(angle)
        for i in range(5):
            blob(rand(.21,2.11),rand(-1.64,.91),rand(.61,1.39),.426,.402,.444,choice(['9C220F','CB3B16','E36928']),.042,2)
        restore(old)
    m.finish(0)
scribes()
wheat()
herbs()
def export():
    if '--save' in sys.argv:
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art'/'Journal.blend'),compress=True)
    scene.render.filepath=str(ROOT/'.tools'/'journal.png' if draft else ROOT/'assets'/'art'/'journal.png')
    bpy.ops.render.render(write_still=True)
export()
