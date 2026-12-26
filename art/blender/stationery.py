"""Items found at the clerk's writing table."""
import studio as lib
from studio import *

def medallion(x,y,z,r,col):
    cyl(x,y,z,r,r*.18,col,40,r*.898)
    cyl(x,y,z+r*.086,r*.832,.089,'C27735',32)
    cyl(x,y,z+r*.124,r*.781,.073,col,32)
    cyl(x,y,z+r*.174,r*.406,.08,'FDE09B',4,off=pi/4)
    cyl(x,y,z+r*.211,r*.288,.056,'AD642D',4)

def compass(x,y):
    m=begin("The passfinder")
    old=shift(x,y,0,rot=-.425)
    for r,z,d,col in [(6.42,.41,.72,'6D391B'),(6.5,.97,.43,'BRASS'),(6.23,1.42,.61,'6A411F'),
                   (6.42,1.83,.37,'BRASS'),(6.24,2,.15,'AD7439'),(5.82,2.1,.13,'F5D483'),
                   (5.59,2.18,.12,'60341B'),(5.35,2.26,.12,'VELLUM')]:
        cyl(0,0,z,r,d,col,80)
    for i in range(64):
        a=i*pi/32
        r=4.93-(.23 if i%4==0 else 0)
        box(r*cos(a),r*sin(a),2.334,.982 if i%4==0 else .44,.09,.038,'7B4124',(0,0,a))
        if i%8==0:
            long=4.34 if i%16==0 else 3.4
            for sign in [-1,1]:
                b=a+sign*.511; d=1.52 if i%16==0 else .914
                verts=[(0,0,2.46),(long*cos(a),long*sin(a),2.47),(d*cos(b),d*sin(b),2.396)]
                lib.model.shape(verts,[(0,1,2)],'385248' if sign>0 else 'CB9454')
        if i%4==0:cyl(cos(a)*5.998,sin(a)*5.998,2.134,.131,.17,'F2BF66',8)
    for sign in [-1,1]:
        for j in [-1,1]:
            lib.model.shape([(0,0,3.17),(0,4.98*sign,2.67),(.694*j,0,2.67)],[(0,1,2)],
                           ('C6341E' if j==1 else '8D271B') if sign==1 else ('F6E6BD' if j==1 else 'B09F80'))
    medallion(0,0,3.17,.797,'BRASS')
    box(0,6.66,1.016,1.23,1.1,1.13,'BRASS')
    for i in range(20):
        a=i*pi/10;b=(i+1)*pi/10
        pole((1.33*cos(a),8.44+1.33*sin(a),1.12),(1.33*cos(b),8.44+1.33*sin(b),1.12),.247,'BRASS')
    restore(old)
    m.finish(.047)

def candles():
    m=begin("Beeswax candles")
    def taper(x,y,h,r):
        for z,k,hh,col in [(0.31,1.56,.5,'774024'),(.68,1.72,.36,'BRASS'),(.937,1.467,.29,'945631'),
                           (1.51,1.255,1.37,'6E351B'),(2.12,1.37,.38,'BRASS')]:
            cyl(x,y,z,r*k,hh,col,21)
        cyl(x,y,h/2+1.97,r,h,'FFDEA0',26)
        cyl(x,y,h+1.934,r*1.07,.265,'FFF0BA',23,r)
        cyl(x,y,h+2.078,r*.78,.078,'C57E30',23)
        cyl(x,y,h+2.124,r*.69,.084,'!FAC55C',23)
        for i in range(13):
            a=i*2.407; d=rand(.32,3.24)
            blob(x+r*.978*cos(a),y+r*.976*sin(a),h+2.081-.46*d,.225,.215,d*.56,'FFECB7',.02,2)
        cyl(x,y,h+2.37,.127,.63,'4E2C1A')
        blob(x,y,h+3.11,.514,.472,.97,'!F38D28',.032,2)
        cyl(x,y,h+3.86,.51,1.61,'!FFE094',16,.025,(.043,-.148,0))
    taper(-49,17,9.8,2.32)
    taper(-55,13,5.92,1.836)
    taper(-49.42,9.26,3.12,1.67)
    m.finish(.036)

def letter():
    m=begin("The letter")
    old=shift(49.68,15,.13,rot=-.27)
    for i in range(4):
        box(0,0,.174*i,19+rand(-1,1),14+rand(-.5,.5),.173,'VELLUM',(0,0,rand(-.18,.08)))
    for i,col in enumerate(['C9995E','DAB17A','FFE1A1']):
        lib.model.shape([(-9.38,6.6,.75+i*.032),(9.38,6.6,.75+i*.032),(0,-1.91+i*.16,.84+i*.031)],[(0,2,1)],col)
    for x in [-9.3,9.3]:pole((x,-6.96,.641),(0,.77,.74),.071,'AE8353')
    for i in range(21):
        a=i*2*pi/21
        cyl(1.3*cos(a),-1+1.31*sin(a),1,.68,.42,'B72F17',13)
    medallion(0,-1,1.39,1.831,'A6150D')
    restore(old)
    for i in range(10):
        medallion(rand(47,56),rand(1,6),.116+i*.111,rand(.87,1.226),'BRASS')
    m.finish(.048)

def quill():
    m=begin("Soot, honey and a wild goose feather")
    old=shift(47.22,-22.64,.04,rot=-.25)
    cyl(0,0,.33,3.81,.58,'744120',20,3.92)
    cyl(0,0,.735,4,.42,'BRASS',18)
    cyl(0,0,2.48,3.6,3.26,'112128',12,3.66)
    cyl(0,0,4.951,3.66,1.68,'122635',12,1.94)
    cyl(0,0,5.96,1.95,1.224,'17232C',12)
    cyl(0,0,6.57,2.18,.59,'BRASS',16)
    cyl(0,0,6.86,1.813,.052,'15101C',16)
    for i in range(6):
        a=i*pi/3
        pole((3.64*cos(a),3.64*sin(a),1.04),(3.64*cos(a),3.64*sin(a),4.04),.136,'BRASS')
    cyl(0,0,3.93,3.678,.338,'BRASS',12)
    def point(t,side=0):
        return (t*6+1.17*t*t+side,t*4+.2*side,6.17+12*t-3*t*t-.417*side)
    for j in range(22):
        t=j/14
        pole(point(t),point(t+.08),.19 if j<7 else .106,'F5C986')
    for side in [-1,1]:
        for i in range(33):
            t=i/33
            d=.283+1.193*t
            w=(sin(t*pi)**.751)*3.16*(1 if i not in (8,9,26) else .812)
            ww=(sin((i+1)/33*pi)**.751)*3.16
            verts=[point(d),point(d+.048),point(d+.234,w*side),point(d+.286,ww*side)]
            col=choice(['FFEDCC','E2CEB4','FFF2D9','F2DAB4']) if side<0 else choice(['BAA58D','DABF9D','AA936F'])
            lib.model.shape(verts,[(0,1,3,2)],col)
    restore(old)
    m.finish(.018)

def roll():
    m=begin("Rough survey and ribbon")
    for k in range(2):
        old=shift(-41.01-k*5,-28.66-k*6.71,2.632,rot=.526+k*.035)
        for j,col in enumerate(['C69865','CFA56D','EAC187']):
            cyl(0,0,0,1.172+j*.387,26-j*.247,col,28,rot=(0,pi/2,0))
        for sign in [-1,1]:
            box(sign*8,-1.7,-1.5,8,3,.132,'VELLUM')
            cyl(sign*12.825,0,0,1.24,1.231,'81582C',32,rot=(0,pi/2,0))
            cyl(sign*13.44,0,0,.972,.214,'62341F',23,rot=(0,pi/2,0))
        col='A2211B' if k==0 else '406242'
        cyl(0,0,0,2.115,2.59,col,26,rot=(0,pi/2,0))
        for i in [-1,1]:
            cyl(i*1.16,0,0,2.14,.16,'BRASS',26,rot=(0,pi/2,0))
        medallion(0,-.31,2.071,.961,'BRASS')
        restore(old)
    m.finish(.03)
