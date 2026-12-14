"""Jetty lighting along the starboard side of the pier, in metres."""
import bpy
from math import cos, sin, pi
from mathutils import Vector
C = bpy.data.collections.new("06 | Jetty lanterns")
bpy.context.scene.collection.children.link(C)
def add(label,data,xyz):
    ob=bpy.data.objects.new(label,data)
    C.objects.link(ob); ob.location=xyz
    return ob
def mat(label,color,roughness,metalness,emission=0):
    m=bpy.data.materials.new("Jetty • "+label)
    m.use_nodes=True;m.diffuse_color=(*color,1)
    b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value=(*color,1)
    b.inputs['Roughness'].default_value=roughness
    b.inputs['Metallic'].default_value=metalness
    if emission:
        b.inputs['Emission Color'].default_value=(*color,1)
        b.inputs['Emission Strength'].default_value=emission
    return m
def weather(m,freq,colors,depth):
    tr=m.node_tree;nodes=tr.nodes
    b=nodes.get("Principled BSDF")
    tc=nodes.new('ShaderNodeTexCoord'); tc.location=(-1050,120)
    mul=nodes.new('ShaderNodeVectorMath');mul.operation='MULTIPLY';mul.inputs[1].default_value=freq;mul.location=(-840,120)
    tex=nodes.new('ShaderNodeTexNoise');tex.location=(-640,120)
    tex.inputs["Scale"].default_value=1.33;tex.inputs["Roughness"].default_value=.66;tex.inputs["Detail"].default_value=5
    ramp=nodes.new('ShaderNodeValToRGB');ramp.location=(-385,200)
    ramp.color_ramp.elements.remove(ramp.color_ramp.elements[1])
    for i,(t,c) in enumerate(colors):
        e=ramp.color_ramp.elements.new(t) if i else ramp.color_ramp.elements[0]
        e.position=t;e.color=(*c,1)
    bump=nodes.new('ShaderNodeBump');bump.location=(-340,-110);bump.inputs["Distance"].default_value=depth;bump.inputs["Strength"].default_value=.48
    for a,d in [(tc.outputs['Object'],mul.inputs[0]),(mul.outputs[0],tex.inputs[0]),(tex.outputs[0],ramp.inputs[0]),(ramp.outputs[0],b.inputs['Base Color']),(tex.outputs[0],bump.inputs['Height']),(bump.outputs[0],b.inputs['Normal'])]:
        tr.links.new(a,d)
    return m
wood=weather(mat("Creosoted larch",(.113,.071,.039),.51,0),(41,41,1.42),[(.27,(.011,.007,.003)),(.48,(.09,.047,.018)),(.65,(.21,.142,.073)),(.72,(.057,.037,.020))],.009)
oxide=weather(mat("Pitted steel",(.076,.082,.078),.38,.64),(8,8,8),[(.24,(.022,.03,.029)),(.54,(.159,.171,.167)),(.58,(.091,.037,.009)),(.72,(.23,.061,.012))],.004)
green=weather(mat("Chipped enamel",(.025,.061,.055),.245,.43),(14,14,14),[(.25,(.009,.032,.033)),(.63,(.042,.113,.105)),(.66,(.088,.035,.013))],.0015)
wire=mat("Rubber",(.008,.008,.007),.48,.12)
screw=mat("Chrome bolts",(.154,.173,.179),.29,.81)
ivory=mat("Ceramic",(.528,.424,.299),.22,.05)
glass=mat("Opal glass",(1,.532,.219),.24,.01,35.0)
brass=mat("Dull brass",(.261,.135,.021),.38,.79)
cache={}
def lathe(label,xyz,rings,m,n=20,cap=True):
    key=(tuple(rings),m.name,n,cap)
    if key in cache:return add(label,cache[key],xyz)
    v=[(r*cos(t*2*pi/n),r*sin(t*2*pi/n),z) for z,r in rings for t in range(n)]
    f=[]
    for j in range(len(rings)-1):
        for i in range(n):
            t=j*n+i;q=j*n+(i+1)%n
            f.append([t,q,q+n,t+n])
    if cap:f.extend([list(range(n))[::-1],list(range(len(v)-n,len(v)))])
    d=bpy.data.meshes.new(label);d.from_pydata(v,[],f);d.materials.append(m)
    for face in d.polygons:face.use_smooth=(n>8 and len(face.vertices)==4)
    cache[key]=d
    return add(label,d,xyz)
def bar(label,a,b,r,m,n=12):
    delta=Vector(b)-Vector(a);l=round(delta.length*.5,5)
    ob=lathe(label,(Vector(a)+Vector(b))*.5,[(-l,r),(l,r)],m,n)
    ob.rotation_euler=delta.to_track_quat('Z','Y').to_euler()
    return ob
def box(label,xyz,s,m,bv=.002):
    key=(s,m.name,bv)
    if key not in cache:
        x,y,z=[w/2 for w in s]
        v=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
        f=[[3,2,1,0],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]
        d=bpy.data.meshes.new(label);d.from_pydata(v,[],f);d.materials.append(m);cache[key]=d
    o=add(label,cache[key],xyz)
    if bv:
        bevel=o.modifiers.new('Rolled corners','BEVEL');bevel.width=bv;bevel.segments=2
    return o
def flex(label,pts,r,m=wire,closed=False):
    d=bpy.data.curves.new(label,'CURVE');d.dimensions='3D';d.bevel_depth=r;d.bevel_resolution=1;d.resolution_u=5
    path=d.splines.new('BEZIER');path.bezier_points.add(len(pts)-1)
    for node,co in zip(path.bezier_points,pts):
        node.co=co;node.handle_left_type='AUTO';node.handle_right_type='AUTO'
    path.use_cyclic_u=closed;d.materials.append(m)
    return add(label,d,(0,0,0))
x=2.016
stations=[(2.74,3.52,126),(9.20,3.45,70),(17.38,3.45,70)]
for j,(y,z,energy) in enumerate(stations):
    L=x-.695
    # The rough-hewn poles taper up to a galvanised rain cap.
    ob=lathe("Larch pole",(x,y,0),[(-.37,.086),(.158,.085),(1.31,.078),(z+.23,.066),(z+.535,.064)],wood,18)
    ob.rotation_euler.z=.439*j
    lathe('Galvanised shoe',(x,y,0),[(-.12,.093),(.19,.092),(.193,.095),(.222,.095),(.226,.09)],oxide)
    lathe('Pole flashing',(x,y,z+.5),[(0,.074),(.049,.074),(.091,.007)],oxide)
    # Straps, square-backed junction box, armored riser.
    for h in [.113,.61,1.316,1.561,2.4,z-.13,z+.17]:
        r=.089-.0058*h if h>.23 else .095
        lathe("Clamp",(x,y,h),[(-.018,r),(.018,r)],oxide)
        bar("Hex bolt",(x,y-r+.003,h),(x,y-r-.014,h),.012,screw,6)
    box("Junction",(x-.122,y,1.44),(.128,.186,.308),oxide,.009)
    box("Enclosure lid",(x-.191,y,1.44),(.021,.188,.302),green,.007)
    box("Brass plate",(x-.204,y,1.48),(.006,.117,.046),brass,.001)
    for a in [-1,1]:
        for b in [-1,1]:
            bar("Lid screw",(x-.198,y+a*.072,1.44+b*.122),(x-.207,y+a*.072,1.44+b*.122),.007,screw,6)
    for h1,h2 in [(-.03,1.295),(1.58,z+.063)]:
        bar("Galvanised riser",(x-.097,y,h1),(x-.087,y,h2),.0127,oxide)
        for h in [h1+.025,h2-.025]:
            bar("Coupling",(x-.094,y,h-.022),(x-.094,y,h+.022),.018,oxide)
    box("Strap anchor",(x-.074,y,z+.044),(.039,.092,.378),oxide,.004)
    for h in [z-.108,z+.193]:
        bar("Carrier bolt",(x-.091,y,h),(x-.107,y,h),.014,screw,6)
    flex("Crook arm",[(x-.084,y,z+.062),(x-.177,y,z+.08),(x-.28,y,z+.263),(x-.459,y,z+.375),(L+.077,y,z+.371),(L+.006,y,z+.295),(L,y,z+.19)],.020,oxide)
    bar("Strut",(x-.086,y,z-.087),(x-.397,y,z+.33),.0107,oxide)
    lathe("Socket casting",(L,y,z),[(.143,.073),(.158,.073),(.176,.055),(.235,.051),(.239,.037),(.256,.033)],oxide)
    lathe('Enamel shade',(L,y,z),[(.044,.227),(.053,.23),(.065,.226),(.118,.108),(.151,.091),(.161,.069)],green,36)
    lathe("Reflector",(L,y,z),[(.042,.217),(.047,.22)],ivory,36)
    bulb=lathe('Ribbed opal lens',(L,y,z),[(-.091,.032),(-.085,.059),(-.062,.079),(.015,.082),(.025,.094),(.044,.096)],glass,24)
    bulb.visible_shadow=False
    for a in range(8):
        ang=a*pi/4
        flex('Wire guard',[(L+cos(ang)*r,y+sin(ang)*r,z+h) for h,r in [(.045,.104),(-.071,.101),(-.104,.065),(-.112,.003)]],.003,oxide)
    for h in [.021,-.056]:
        lathe('Guard band',(L,y,z+h),[(-.004,.103),(.004,.103)],oxide,24,False)
    data=bpy.data.lights.new('Jetty light %02d'%(j+1),'POINT')
    data.energy=energy;data.shadow_soft_size=.14;data.color=(1,.47,.19)
    add(data.name,data,(L,y,z-.027))
    # Insulators and lead-in cords.
    bar('Crossarm',(x-.158,y,z+.405),(x+.16,y,z+.405),.02,oxide)
    for s in [-1,1]:
        u=x+.134*s
        lathe("Porcelain isolator",(u,y,z+.421),[(0,.018),(.023,.019),(.034,.041),(.042,.041),(.047,.026),(.067,.026),(.071,.037),(.079,.037),(.09,.019)],ivory)
        flex("Pigtail",[(u,y,z+.478),(u,y-.079,z+.444),(x+.076*s,y-.094,z+.22),(x-.047,y-.081,z+.075),(x-.102,y,z+.054)],.0068)
        if j:
            Y,Z,_=stations[j-1]
            sag=(.493+.103*j) if s>0 else (.345+.074*j)
            flex('Supply drop',[(u+.065*sin(t*pi),Y+(y-Y)*t,Z+(z-Z)*t+.478-sag*4*t*(1-t)) for t in [i/10 for i in range(11)]],.009 if s>0 else .0065)
print('Jetty lanterns',len(C.objects),'objects')
