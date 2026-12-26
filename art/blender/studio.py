"""Shared orthographic studio and low-poly modelling primitives. Run via render.py."""
import bpy, bmesh, math, random, os
from mathutils import Vector, Euler, Matrix
from math import pi, sin, cos, radians, atan2, hypot, sqrt
from random import choice, uniform as rand, randint
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'art/renders'
OUT.mkdir(exist_ok=True)
# One reference square of side 6 projects to a 288 x 144 diamond. World +y is screen upper-right.
CELL=6
PPU=288/(CELL*sqrt(2))
WIDTH=336
HEIGHT=432
BASELINE=92
ELEVATION=radians(30)
TILT=Vector((1,-1,sqrt(2)*math.tan(ELEVATION))).normalized()
def studio(samples=12):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    s.render.engine='CYCLES'
    s.cycles.samples=samples
    s.cycles.max_bounces=3
    s.cycles.diffuse_bounces=2
    s.cycles.use_denoising=True
    s.cycles.use_adaptive_sampling=True
    s.cycles.adaptive_threshold=.035
    s.render.resolution_percentage=100
    s.render.threads_mode='FIXED'
    s.render.threads=9
    s.render.film_transparent=True
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGBA'
    s.render.image_settings.color_depth='8'
    s.render.image_settings.compression=48
    s.render.dither_intensity=.5
    s.view_settings.view_transform='Khronos PBR Neutral'
    s.view_settings.exposure=0
    world=bpy.data.worlds.new('Blue skylight')
    s.world=world
    world.use_nodes=True
    sky=world.node_tree.nodes.get('Background')
    sky.inputs['Color'].default_value=(.61,.74,1,1)
    sky.inputs['Strength'].default_value=.76
    def sun(name,pos,color,power,angle):
        data=bpy.data.lights.new(name,'SUN')
        data.energy=power
        data.color=color
        data.angle=radians(angle)
        light=bpy.data.objects.new(name,data)
        light.location=pos
        light.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
        s.collection.objects.link(light)
    sun('September sun',(-3,-6,8),(1,.81,.57),5.3,9)
    sun('Rim', (1.8,6,4),(1,.88,.71),1.65,20)
    cam=bpy.data.cameras.new('Orthographic 2 to 1')
    cam.type='ORTHO'
    s.camera=bpy.data.objects.new('Studio camera',cam)
    s.collection.objects.link(s.camera)
    set_camera(s)
    return s

def set_camera(s,w=WIDTH,h=HEIGHT,base=BASELINE,ppu=PPU):
    s.render.resolution_x=w
    s.render.resolution_y=h
    s.camera.data.ortho_scale=max(w,h)/ppu
    focus=(h*.5-base)/ppu/cos(ELEVATION)
    s.camera.location=TILT*45 + Vector((0,0,focus))
    s.camera.rotation_euler=(-TILT).to_track_quat('-Z','Y').to_euler()

def srgb(rgb):
    return tuple((int(rgb[i:i+2],16)/255)**2.2 for i in range(0,6,2))+(1,)

def shade(name,color,glow=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    m.diffuse_color=srgb(color)
    shader=m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=srgb(color)
    shader.inputs["Roughness"].default_value=.86
    shader.inputs["Specular IOR Level"].default_value=.18
    if glow:
        shader.inputs["Emission Color"].default_value=srgb(color)
        shader.inputs["Emission Strength"].default_value=glow
    return m

# All geometry for one asset is batched into one editable, flat-shaded mesh.
class Model:
    def __init__(self,name,snow=False):
        self.name=name
        self.snow=snow
        self.verts=[]
        self.faces=[]
        self.colors=[]
        self.mats={}
        self.xform=Matrix.Identity(4)
        random.seed(name.removesuffix('_snow'))
    def shape(self,coords,faces,paint):
        start=len(self.verts)
        self.verts.extend([self.xform @ Vector(v) for v in coords])
        self.faces.extend([tuple(start+i for i in f) for f in faces])
        if type(paint)==list:
            self.colors.extend(paint)
        else:
            self.colors.extend([paint]*len(faces))
    def finish(self,bevel=.023):
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts,[],self.faces)
        mesh.update()
        for paint in dict.fromkeys(self.colors):
            mat=bpy.data.materials.get(paint)
            if not mat:
                mat=shade(paint,paint[-6:],2.7 if paint[0]=='!' else 0)
            self.mats[paint]=len(mesh.materials)
            mesh.materials.append(mat)
        mesh.polygons.foreach_set('material_index',[self.mats[c] for c in self.colors])
        obj=bpy.data.objects.new(self.name,mesh)
        bpy.context.collection.objects.link(obj)
        if bevel:
            mod=obj.modifiers.new("Catch the light","BEVEL")
            mod.width=bevel
            mod.segments=1
            mod.limit_method='ANGLE'
            mod.angle_limit=radians(27)
            mod.use_clamp_overlap=False
        return obj

def begin(name,snow=False):
    global model
    model=Model(name,snow)
    return model

def shift(x=0,y=0,z=0,rot=0,scale=1):
    before=model.xform
    model.xform=before @ Matrix.Translation((x,y,z)) @ Matrix.Rotation(rot,4,'Z') @ Matrix.Scale(scale,4)
    return before
def restore(before): model.xform=before
def winter(): return model.snow
def box(x,y,z,w,d,h,col,rot=None):
    vs=[(i*w*.5,j*d*.5,k*h*.5) for k in [-1,1] for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    if rot is not None:
        R=Euler(rot).to_matrix() if isinstance(rot,tuple) else rot
        vs=[R @ Vector(v) for v in vs]
    model.shape([(x+i,y+j,z+k) for i,j,k in vs],[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],col)
def beam(a,b,w,col,d=None):
    a,b=Vector(a),Vector(b)
    D=b-a
    R=D.to_track_quat('Z','Y')
    box(*((a+b)/2),w,d or w,D.length,col,R)
def cyl(x,y,z,r,h,col,n=10,top=None,rot=None,off=0):
    if top is None: top=r
    points=[(rad*cos(2*pi*i/n+off),rad*sin(2*pi*i/n+off),k*h/2) for k,rad in [(-1,r),(1,max(top,.001))] for i in range(n)]
    if rot is not None:
        R=Euler(rot).to_matrix() if isinstance(rot,tuple) else rot
        points=[R @ Vector(p) for p in points]
    model.shape([(x+i,y+j,z+k) for i,j,k in points],[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],col)
def pole(a,b,r,col,n=8,top=None):
    a,b=Vector(a),Vector(b)
    D=b-a
    cyl(*((a+b)/2),r,D.length,col,n,top,D.to_track_quat('Z','Y'))
def gable(x,y,z,w,d,h,col):
    model.shape([(x+i*w/2,y+j*d/2,z+k*h) for j in [-1,1] for i,k in [(-1,0),(1,0),(0,1)]],
        [(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)],col)
ICOS={}
def blob(x,y,z,rx,ry,rz,col,jitter=.12,detail=1,turn=0):
    if detail not in ICOS:
        mesh=bmesh.new()
        bmesh.ops.create_icosphere(mesh,subdivisions=detail,radius=1)
        mesh.verts.index_update()
        ICOS[detail]=([tuple(p.co) for p in mesh.verts],[tuple(v.index for v in f.verts) for f in mesh.faces])
        mesh.free()
    v,f=ICOS[detail]
    p=[]
    for a,b,c in v:
        r=1+rand(-jitter,jitter)
        p.append((x+rx*r*(a*cos(turn)-b*sin(turn)),y+ry*r*(b*cos(turn)+a*sin(turn)),z+rz*r*c))
    model.shape(p,f,col)
def render(s,obj,filename):
    obj.hide_render=False
    s.render.filepath=str(OUT/(filename+'.png'))
    bpy.ops.render.render(write_still=True)
    obj.hide_render=True

# Palette keyed to roof material, local geology and the dyers of the vale.
SLATE=['395068','475F71','5D7283','3C5165','526575','5E7586']
TILE=['B34C30','CA5935','C05430','CE6239','AE472E','D36A40','BE5134']
BARK=['724632','864C2D','8A5336','76442D','A15F37']
THATCH=['D59546','F0BD61','DFA957','D19B45','E8B855']
SAGE=['4B7265','577969','6E8C75','385B52','5D816C']
STONE=['7C7472','8E8780','ABA49A','ABA297','938E8C','C1BAAC']
PINE=['294F45','3F7055','528057','285449','446B46']
WOOD=['95603C','A9653A','A9714D','8E5031','B06A3A']
LEAF=['4C782F','87A23B','78952C','A9BB51','578634','91A343']
TIMBER='593226'
DARK='402524'
STRAP='39404A'
GOLD='E7B55C'
SNOW='E5F4FF'
RED='B13129'
IVORY='F5E2B8'
PLASTER='EBD3AC'
EMBER='!FF8022'
GLASS='!FFB839'
