"""Pier no. 17. UV-aligned sawn boards, oxidised fixtures and tarred piles."""
import bpy, bmesh, math, random
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
random.seed(870)
assets=Path(__file__).resolve().parent.parent/'assets'
s=bpy.context.scene
c=bpy.data.collections.new('01 | Timber pier')
s.collection.children.link(c)
def mat(n,c,r=.6,metal=0):
    m=bpy.data.materials.new(n);m.use_nodes=True;m.diffuse_color=(*c,1)
    bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs[0].default_value=(*c,1)
    bs.inputs['Roughness'].default_value=r;bs.inputs['Metallic'].default_value=metal
    return m
def addnode(k,x,y):
    t=nodes.new('ShaderNode'+k);t.location=(x,y);return t
wood=mat('Timber | salt, rain & puddles',(.196,.103,.055))
nodes=wood.node_tree.nodes;link=wood.node_tree.links.new
bs=nodes.get('Principled BSDF');bs.location=(450,190)
nodes.get('Material Output').location=(800,190)
def tex(name,y):
    t=addnode('TexImage',-1260,y)
    t.image=bpy.data.images.load(str(assets/('wood_planks_'+name+'_2k.jpg')))
    if name!='diff':t.image.colorspace_settings.name='Non-Color'
    return t.outputs[0]
col=tex('diff',620);normal=tex('nor_gl',310);rough=tex('rough',-10)
coord=addnode('TexCoord',-1510,-380)
noise=addnode('TexNoise',-1240,-380)
noise.inputs['Scale'].default_value=1.52;noise.inputs['Detail'].default_value=5
noise.inputs['Roughness'].default_value=.63;noise.inputs['Distortion'].default_value=.42
link(coord.outputs['Object'],noise.inputs[0])
mask=addnode('ValToRGB',-944,-380)
lo,hi=mask.color_ramp.elements;lo.position=.34;hi.position=.57
link(noise.outputs[0],mask.inputs[0])
def mix(mode,x,y,f,a,b):
    n=addnode('MixRGB',x,y);n.blend_type=mode
    for i,q in enumerate([f,a,b]):
        if isinstance(q,(tuple,float,int)):n.inputs[i].default_value=q
        else:link(q,n.inputs[i])
    return n.outputs[0]
wet=mask.outputs[0]
tint=mix('MULTIPLY',-443,593,1.,col,(.48,.64,.8,1))
link(mix('MULTIPLY',-165,586,wet,tint,(.84,.83,.83,1)),bs.inputs['Base Color'])
r=mix('MULTIPLY',-520,36,1.,rough,(.52,.52,.52,1))
link(mix('MIX',-244,-39,wet,r,(.068,.068,.068,1)),bs.inputs['Roughness'])
norm=addnode('NormalMap',28,289)
link(normal,norm.inputs['Color'])
link(mix('MIX',-519,243,wet,(.47,.47,.47,1),(.09,.09,.09,1)),norm.inputs['Strength'])
link(norm.outputs[0],bs.inputs['Normal'])
bs.inputs['Coat Roughness'].default_value=.105
link(mix('MIX',-198,-306,wet,(.16,.16,.16,1),(.78,.78,.78,1)),bs.inputs['Coat Weight'])
link(norm.outputs[0],bs.inputs['Coat Normal'])
def worn(name,a,b,r,metal,scale):
    m=mat(name,a,r,metal)
    ns=m.node_tree.nodes;L=m.node_tree.links.new
    t=ns.new('ShaderNodeTexCoord');t.location=(-1060,0)
    mp=ns.new('ShaderNodeVectorMath');mp.operation='MULTIPLY';mp.inputs[1].default_value=scale;mp.location=(-841,0)
    L(t.outputs['Object'],mp.inputs[0])
    f=ns.new('ShaderNodeTexNoise');f.location=(-609,0)
    f.inputs['Scale'].default_value=3.5;f.inputs['Detail'].default_value=6;f.inputs['Roughness'].default_value=.73
    L(mp.outputs[0],f.inputs[0])
    d=ns.new('ShaderNodeValToRGB');d.location=(-375,145)
    p,q=d.color_ramp.elements;p.position=.33;q.position=.66
    p.color=(*a,1);q.color=(*b,1)
    L(f.outputs[0],d.inputs[0])
    bs=ns.get('Principled BSDF');L(d.outputs[0],bs.inputs[0])
    bump=ns.new('ShaderNodeBump');bump.location=(-265,-145)
    bump.inputs['Strength'].default_value=.42;bump.inputs['Distance'].default_value=.012
    L(f.outputs[0],bump.inputs['Height']);L(bump.outputs[0],bs.inputs['Normal'])
    return m
iron=worn('Iron | red oxide',(.013,.014,.011),(.198,.077,.027),.43,.64,(9,9,8))
beam=worn('Tarred ties',(.011,.013,.012),(.101,.067,.042),.408,0,(11,11,1))
rope=worn('Hemp | salt bleached',(.071,.043,.019),(.33,.234,.12),.68,0,(15,15,15))
rubber=mat('Tire | soaked rubber',(.014,.015,.017),.35)
def mesh(n,v,f,m,bevel=0):
    D=bpy.data.meshes.new(n);D.from_pydata(v,[],f);D.materials.append(m)
    o=bpy.data.objects.new(n,D);c.objects.link(o)
    if bevel:
        b=o.modifiers.new('Rounded wear','BEVEL');b.width=bevel;b.segments=3;b.harden_normals=True
        o.modifiers.new('Weighted','WEIGHTED_NORMAL')
    return o
def rect(v,f,x,y,z,dx,dy,dz):
    k=len(v)
    for a,b,d in [(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]:
        v.append((x+a*dx*.5,y+b*dy*.5,z+d*dz*.5))
    f.extend([tuple(k+j for j in idx) for idx in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]])
def cyl(v,f,x,y,z,r,h,n=16,r2=None):
    k=len(v)
    for a,b in [(-.5,r),(.5,r2 or r)]:
        for i in range(n):v.append((x+b*cos(i*2*pi/n),y+b*sin(i*2*pi/n),z+a*h))
    for i in range(n):
        j=(i+1)%n;f.append((k+i,k+j,k+j+n,k+i+n))
    f.extend([tuple(k+i for i in reversed(range(n))),tuple(k+n+i for i in range(n))])
def line(name,pts,r,m):
    D=bpy.data.curves.new(name,'CURVE');D.dimensions='3D';D.bevel_depth=r;D.bevel_resolution=2
    sp=D.splines.new('POLY');sp.points.add(len(pts)-1)
    for q,p in zip(sp.points,pts):q.co=(*p,1)
    D.materials.append(m);o=bpy.data.objects.new(name,D);c.objects.link(o)
pitch=.207
v=[];f=[];u=[];bolts=[];bf=[]
def deck(x1,x2,start,end):
    for j in range(start,end):
        y=(j+.5)*pitch
        span=x2-x1-.003
        z=random.uniform(-.0038,.003)
        x=(x1+x2)*.5
        rect(v,f,x,y,z-.048,span,pitch-random.uniform(.004,.011),.096)
        u0=random.uniform(0,1)
        row=random.randrange(8)
        u.extend([(u0+(xx-x)/2.65,1-(row+.5)/8+(yy-y)*.552+(zz-z)*.048) for xx,yy,zz in v[-8:]])
        for xx in (x1+.112,x2-.112,x):
            for dy in (-.053,.053):
                cyl(bolts,bf,xx+random.uniform(-.006,.006),y+dy,z+.0007,.0105,.0039,10,.009)
deck(-2.1,2.1,-39,88)
deck(-5.81,-2.1,0,48)
o=mesh('Hand laid oak • 175 boards',v,f,wood,.005)
uv=o.data.uv_layers.new(name='Board grain')
for t in o.data.loops:uv.data[t.index].uv=u[t.vertex_index]
mesh('Countersunk iron fasteners',bolts,bf,iron,.0005)
v=[];f=[]
for x in [-2.015,-1,0,1,2.015]:rect(v,f,x,5.067,-.23,.149,26.24,.247)
for x in [-5.712,-4.64,-3.41,-2.201]:rect(v,f,x,4.968,-.234,.167,9.936,.246)
for y in [-4.15,-1.26,1.46,3.5,6.38,9.2,11.5,14.53,17.38]:
    rect(v,f,0,y,-.46,4.3,.215,.25)
    for x in (-2.015,2.015):cyl(v,f,x,y,-1.14,.165,1.91,18)
mesh('Substructure | salt rot',v,f,beam,.013)
v=[];f=[]
for x,ys in [(2.,[3.5,11.5,16.1]),(-2.,[-2.1,11.4,15.7]),(-5.63,[.25,9.64])]:
    for y in ys:
        cyl(v,f,x,y,.188,.107,.396,32,.096)
        cyl(v,f,x,y,.044,.14,.052,32)
        cyl(v,f,x,y,.405,.137,.066,32,.127)
        for i in range(4):
            a=(i+.5)*pi/2
            cyl(v,f,x+.113*cos(a),y+.113*sin(a),.076,.014,.015,6)
        for layer in range(3):
            line('Mooring wrap',[(x+.122*cos(i*pi/13),y+.122*sin(i*pi/13),.195+.031*layer+.006*sin(i*pi/13)) for i in range(27)],.017,rope)
mesh('Mushroom bollards | cast iron',v,f,iron,.006)
for x in [-1.945,1.945]:
    v=[];f=[]
    for y in (10.28,13.,15.59,18.03):
        cyl(v,f,x,y,.435,.073,.872,14,.068)
    mesh('End of pier | oak guards',v,f,beam,.007)
    for a,b in [(10.28,13.),(13.,15.59),(15.59,18.03)]:
        line('Slack lifeline',[(x,a+(b-a)*i/30,.773-.244*sin(pi*i/30)) for i in range(31)],.024,rope)
