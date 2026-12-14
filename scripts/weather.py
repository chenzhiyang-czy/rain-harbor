import bpy,math,random
from pathlib import Path
from mathutils import Vector
assets=Path(__file__).resolve().parent.parent/'assets'
s=bpy.context.scene
c=bpy.data.collections.new('07 | Tide & weather')
s.collection.children.link(c)
def obj(name,dat):
    o=bpy.data.objects.new(name,dat)
    c.objects.link(o)
    return o
def new(ty,x,y):
    q=nodes.new('ShaderNode'+ty);q.location=(x,y);return q
def mul(sour,col,x,y):
    m=new('MixRGB',x,y);m.blend_type='MULTIPLY';m.inputs[0].default_value=1
    link(sour,m.inputs[1]);m.inputs[2].default_value=(*col,1)
    return m.outputs[0]
w=bpy.data.worlds.new('Blue hour | Qwantani dusk')
s.world=w
w.use_nodes=True
nodes=w.node_tree.nodes; link=w.node_tree.links.new
tex=new('TexEnvironment',-480,0)
tex.image=bpy.data.images.load(str(assets/'qwantani_dusk_2_puresky_2k.hdr'))
coord=new('TexCoord',-950,0)
mapping=new('Mapping',-735,0)
mapping.inputs['Rotation'].default_value[2]=-2.07
link(coord.outputs['Generated'],mapping.inputs[0]);link(mapping.outputs[0],tex.inputs[0])
bg=nodes.get('Background');bg.inputs[1].default_value=.127
cloud=new('TexNoise',-510,-400)
cloud.inputs['Scale'].default_value=4.2
cloud.inputs['Detail'].default_value=7
cloud.inputs['Roughness'].default_value=.63
streak=new('VectorMath',-721,-410);streak.operation='MULTIPLY'
streak.inputs[1].default_value=(1.4,1.4,3.65)
link(coord.outputs['Generated'],streak.inputs[0])
link(streak.outputs[0],cloud.inputs[0])
contrast=new('ValToRGB',-270,-420)
lo,hi=contrast.color_ramp.elements
lo.color=(.029,.063,.15,1);hi.color=(.313,.767,1.12,1)
lo.position=.316;hi.position=.669
link(cloud.outputs[0],contrast.inputs[0])
mix=new('MixRGB',-211,30);mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1.
link(tex.outputs[0],mix.inputs[1]);link(contrast.outputs[0],mix.inputs[2])
link(mix.outputs[0],bg.inputs[0])
D=bpy.data.lights.new('North pier • ambient spill','AREA')
D.shape='DISK';D.size=5.5;D.energy=106;D.color=(.49,.694,1)
a=obj('North pier • ambient spill',D)
a.location=(1.78,-4.4,4.28)
a.rotation_euler=(Vector((.2,.2,.3))-a.location).to_track_quat('-Z','Y').to_euler()
# Seamless short gravity waves, moving in two directions. Shorter ripples in shader.
random.seed(921)
sea=bpy.data.materials.new('Harbor swell | brackish deep water')
sea.use_nodes=True
sea.diffuse_color=(.009,.04,.055,1)
nodes=sea.node_tree.nodes; link=sea.node_tree.links.new
bs=nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=(.0035,.016,.019,1)
bs.inputs['Roughness'].default_value=.107
bs.inputs['IOR'].default_value=1.335
tc=new('TexCoord',-1000,0)
sc=new('VectorMath',-790,0);sc.operation='MULTIPLY';sc.inputs[1].default_value=(.58,1.43,1)
link(tc.outputs['Object'],sc.inputs[0])
normal=None
for i,(scale,depth) in enumerate([(4.3,.03),(33,.0014)]):
    noise=new('TexNoise',-545,240-i*480)
    noise.inputs['Scale'].default_value=scale
    noise.inputs['Detail'].default_value=3.5
    noise.inputs['Roughness'].default_value=.48
    link(sc.outputs[0],noise.inputs[0])
    b=new('Bump',-300+i*195,-130-i*360)
    b.inputs['Distance'].default_value=depth
    b.inputs['Strength'].default_value=.51
    link(noise.outputs[0],b.inputs['Height'])
    if normal:link(normal,b.inputs['Normal'])
    normal=b.outputs[0]
link(normal,bs.inputs['Normal'])
from math import sin,cos
def wave(x,y):
    return -.72+.039*sin(x*1.42+y*2.18+.77*sin(x*1.15))+.021*cos(x*3.8-y*1.41)+.014*cos(4.43*y-x*1.9+.64*sin(4*y))+.008*sin(9*y+1.31*x)
mx,my=360,305
vx=[(i/mx*2-1) for i in range(mx+1)]
xs=[x*17+188*x**7 for x in vx]
ys=[-10+33*(i/my)+248*(i/my)**6 for i in range(my+1)]
verts=[(x,y,wave(x,y)) for y in ys for x in xs]
faces=[]
for i in range(my):
    for j in range(mx):
        a=i*(mx+1)+j
        faces.append((a,a+1,a+mx+2,a+mx+1))
mesh=bpy.data.meshes.new('Wind-driven surface')
mesh.from_pydata(verts,[],faces)
mesh.materials.append(sea)
mesh.polygons.foreach_set('use_smooth',[True]*len(faces))
obj('Tide • high water',mesh)
# Fine windblown showers, tapering at the extremities.
r=bpy.data.materials.new('Drizzle | flight streaks')
r.use_nodes=True
nodes=r.node_tree.nodes
nodes.clear()
link=r.node_tree.links.new
m=new('MixShader',0,0)
m.inputs[0].default_value=.32
a=new('BsdfTransparent',-250,100);b=new('BsdfDiffuse',-250,-50)
b.inputs[0].default_value=(.42,.54,.61,1)
link(a.outputs[0],m.inputs[1]);link(b.outputs[0],m.inputs[2])
out=new('OutputMaterial',200,0);link(m.outputs[0],out.inputs[0])
v=[];f=[]
for j in range(7400):
    y=random.uniform(-3,23)
    x=random.uniform(-.68,.68)*(y+5.8)
    z=random.uniform(.15,5.6)
    w=random.uniform(.0011,.0036)
    t=random.uniform(.064,.187)
    i=len(v)
    v.extend([(x-w,y,z),(x+t*.165,y,z+t*.5),(x+w,y,z),(x-t*.165,y,z-t*.5)])
    f.append((i,i+1,i+2,i+3))
mesh=bpy.data.meshes.new('Gust 09')
mesh.from_pydata(v,[],f);mesh.materials.append(r)
rain=obj('Rain • 1/48 shutter',mesh)
rain.visible_shadow=False
rain.visible_diffuse=False
rain.visible_glossy=False
rain.display_type='BOUNDS'
