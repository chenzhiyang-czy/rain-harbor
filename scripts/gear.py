"""Foreground lines, double bitt, netted fender and fish boxes. Units in metres."""
import bpy, bmesh
from mathutils import Vector, Matrix, Euler
from math import sin,cos,pi,sqrt,atan2,ceil
from random import Random
C=bpy.data.collections.new('05 | Mooring gear')
bpy.context.scene.collection.children.link(C)
random=Random(794)
V=Vector
Z=V((0,0,1))
TAU=2*pi
def material(name,dark,mid,wear,rough,metal,grain,chip=.665):
    m=bpy.data.materials.new('Quay • '+name)
    m.use_nodes=True
    m.diffuse_color=(*mid,1)
    T=m.node_tree
    def nd(kind,x,y):
        v=T.nodes.new('ShaderNode'+kind); v.location=x,y; return v
    link=T.links.new
    b=T.nodes['Principled BSDF']
    b.inputs['Roughness'].default_value=rough
    b.inputs['Metallic'].default_value=metal
    coord=nd('TexCoord',-1180,80)
    other=nd('ObjectInfo',-1160,-170)
    n=nd('TexNoise',-920,160);n.noise_dimensions='4D'
    n.inputs['Scale'].default_value=grain;n.inputs['Detail'].default_value=5.
    n.inputs['Roughness'].default_value=.711
    link(coord.outputs['Object'],n.inputs['Vector']);link(other.outputs['Random'],n.inputs['W'])
    ramp=nd('ValToRGB',-655,195)
    L,H=ramp.color_ramp.elements
    L.position=.237;L.color=(*dark,1)
    H.position=.545;H.color=(*mid,1)
    if wear:
        ramp.color_ramp.elements.new(chip-.018).color=(*mid,1)
        ramp.color_ramp.elements.new(chip).color=(*wear,1)
    link(n.outputs['Fac'],ramp.inputs[0]);link(ramp.outputs[0],b.inputs['Base Color'])
    p=nd('TexNoise',-900,-216)
    p.inputs['Scale'].default_value=grain*12;p.inputs['Detail'].default_value=2.8
    link(coord.outputs['Object'],p.inputs['Vector'])
    mix=nd('MixRGB',-630,-230);mix.blend_type='MULTIPLY'
    mix.inputs[0].default_value=.683;link(n.outputs['Fac'],mix.inputs[1]);link(p.outputs['Fac'],mix.inputs[2])
    h=nd('Bump',-356,-165);h.inputs['Strength'].default_value=.31;h.inputs['Distance'].default_value=.00185
    link(mix.outputs[0],h.inputs['Height']);link(h.outputs[0],b.inputs['Normal'])
    return m
iron=material('Cast iron',(.008,.013,.014),(.053,.062,.062),(.193,.073,.023),.327,.69,9,.605)
rust=material('Oxide',(.026,.016,.011),(.144,.055,.018),(.231,.071,.012),.585,.55,20)
yellow=material('Worn ochre',(.058,.033,.009),(.58,.31,.047),(.055,.041,.025),.404,.43,14,.585)
zinc=material('Fasteners',(.046,.043,.04),(.24,.235,.208),(.19,.064,.018),.359,.754,28)
tow=[material('Tarred manila '+str(i+1),(.062,.033,.016),col,(.39,.296,.174),.65,0,32) for i,col in enumerate(((.328,.213,.098),(.27,.177,.086),(.395,.261,.121)))]
cord=material('Sisal',(.092,.052,.026),(.497,.372,.225),(.246,.167,.092),.629,0,38)
orange=material('Vermilion rubber',(.182,.026,.005),(.809,.126,.014),(.288,.073,.014),.313,.02,7,.64)
navy=material('Vulcanized end',(.008,.012,.018),(.018,.043,.064),(.044,.048,.044),.292,.064,15)
sea=material('Sea green fishbox',(.009,.049,.055),(.047,.238,.231),(.15,.26,.232),.394,.037,17)
teal=material('Dark fishbox',(.005,.022,.026),(.016,.153,.157),(.095,.19,.151),.385,.045,18)
chalk=material('Salt and paint',(.23,.211,.169),(.728,.686,.517),(.34,.303,.245),.465,.083,23)
def ob(name,d,m,p=(0,0,0),R=None):
    o=bpy.data.objects.new('Quay | '+name,d);C.objects.link(o)
    o.location=p
    if R is not None:o.rotation_euler=R.to_euler()
    if m:d.materials.append(m)
    return o
def mesh(n,v,f,m,p=(0,0,0),R=None,smooth=False,bevel=0):
    d=bpy.data.meshes.new(n);d.from_pydata(v,[],f);d.update()
    if smooth:
        for face in d.polygons:face.use_smooth=True
    o=ob(n,d,m,p,R)
    if bevel:
        mod=o.modifiers.new('Rolled edges','BEVEL');mod.width=bevel;mod.segments=3;mod.harden_normals=True
    return o
def box(n,p,dim,m,bevel=.003,R=None):
    x,y,z=[v*.5 for v in dim]
    return mesh(n,[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)],
        [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,p,R,bevel=bevel)
def lathe(n,p,profile,m,R=None,N=48,sm=True):
    v=[];f=[]
    for j,(r,z) in enumerate(profile):
        for i in range(N):
            a=TAU*i/N;v.append((r*cos(a),r*sin(a),z))
            x=j*N+i;y=j*N+(i+1)%N
            if j:f.append((x-N,y-N,y,x))
    f.append(tuple(reversed(range(N))));f.append(tuple(range(len(v)-N,len(v))))
    o=mesh(n,v,f,m,p,R,sm)
    for j in (-1,-2):o.data.polygons[j].use_smooth=False
    return o
def paths(n,lines,r,m,res=1):
    d=bpy.data.curves.new(n,'CURVE')
    d.dimensions='3D';d.bevel_depth=r;d.bevel_resolution=res;d.use_fill_caps=True
    for pts in lines:
        s=d.splines.new('POLY');s.points.add(len(pts)-1)
        for i,p in enumerate(pts):s.points[i].co=(*p,1)
    return ob(n,d,m)
def line(n,points,r,m,res=1):return paths(n,[points],r,m,res)
def smoothpath(pts,step):
    pts=list(map(V,pts));out=[]
    for i in range(len(pts)-1):
        a,b,c,d=[pts[min(max(k,0),len(pts)-1)] for k in (i-1,i,i+1,i+2)]
        N=max(3,ceil((b-c).length/step))
        for j in range(N):
            u=j/N
            out.append(b+.5*u*(c-a+u*(2*a-5*b+4*c-d+u*(3*(b-c)+d-a))))
    return out+[pts[-1]]
def twisted(n,points,r,pitch):
    # Parallel transport the cross-section so the strands keep a constant lay even at bends.
    s=0;prev=None;normal=Z.copy();strands=[[] for i in range(3)]
    for i,P in enumerate(points):
        T=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
        if prev is not None:
            normal=prev.rotation_difference(T) @ normal
            s+=(P-points[i-1]).length
        normal=(normal-T*normal.dot(T)).normalized();side=T.cross(normal);prev=T
        for j in range(3):
            w=TAU*(s/pitch+j/3)
            strands[j].append(P+(normal*cos(w)+side*sin(w))*(r*.537))
    for j,pts in enumerate(strands):
        line(n+' • ply '+str(j+1),pts,r*.507,tow[j],2)
def arc(C,r,A,B,N):
    return [V((C[0]+r*cos(A+(B-A)*i/N),C[1]+r*sin(A+(B-A)*i/N),C[2])) for i in range(N+1)]
# Low iron double bitt and the sockets, washers and nuts at the corners of its base.
X=1.794
box('Iron shoe',(X,.099,.022),(.411,.663,.046),rust,.016)
box('Cast deck plate',(X,.099,.047),(.391,.646,.037),iron,.012)
for y in (-.139,.107,.344):
    for x in (X-.149,X+.149):
        lathe('Washer',(x,y,0),[(.027,.065),(.027,.069),(.025,.071)],rust,N=20)
        lathe('Hex bolt',(x,y,0),[(.021,.071),(.021,.088),(.019,.09)],zinc,N=6,sm=False)
        lathe('Thread',(x,y,0),[(.01,.09),(.01,.097)],iron,N=12)
for y in (-.044,.242):
    lathe('Cast iron bitt',(X,y,0),[(.124,.064),(.124,.076),(.118,.083),(.097,.092),(.093,.102),
           (.089,.125),(.084,.297),(.087,.312),(.105,.318),(.122,.321),(.127,.329),
           (.127,.355),(.124,.365),(.114,.371),(.071,.377),(.014,.381)],iron)
    lathe('Painted lip',(X,y,0),[(.1272,.335),(.1276,.352),(.1263,.358)],yellow)
    lathe('Rust at footing',(X,y,0),[(.123,.077),(.119,.083),(.107,.088)],rust)
# A continuous three-strand hawser, made fast to the pair of posts. The coil has
# five turns, laid slightly out-of-round, and a tucked, whipped bitter end.
coil=[]
for i in range(1051):
    t=i/1050
    a=pi*.5+TAU*5*(1-t)
    r=.100+.199*t+.003*sin(3*a)+.004*sin(7*a+.34*t)
    coil.append(V((1.352+r*1.048*cos(a)+.004*sin(a*2.52),-.455+r*sin(a)*.975,.0208+.0019*sin(5*a))))
guide=[coil[-6],coil[-1],(1.474,-.152,.026),(1.578,-.128,.063),(1.66,-.086,.095),
       (1.684,-.042,.108),(1.685,.106,.111),(1.687,.242,.115)]
coil.extend(smoothpath(guide,.0075)[7:])
for i in range(2):
    start=.115+i*.051
    a=arc((X,.242,start),.107,pi,0,48)
    coil.extend([p+Z*(.014*j/48) for j,p in enumerate(a) if j])
    coil.extend([V((X+.107,.242-.286*j/40,start+.014+.011*j/40)) for j in range(1,41)])
    a=arc((X,-.044,start+.025),.107,0,-pi,48)
    coil.extend([p+Z*(.014*j/48) for j,p in enumerate(a) if j])
    if i==0:coil.extend([V((X-.107,-.044+.286*j/40,start+.039+.012*j/40)) for j in range(1,41)])
tail=smoothpath([coil[-1],(1.685,.044,.211),(1.667,.116,.216),(1.644,.126,.177),
                 (1.64,.08,.111),(1.601,.022,.095),(1.544,.001,.049),(1.421,-.007,.023),(1.36,.019,.022)],.007)
coil.extend(tail[1:])
twisted('Mooring warp',coil,.0186,.108)
for point,tangent in ((coil[19],coil[20]-coil[18]),(coil[-9],coil[-8]-coil[-10])):
    T=tangent.normalized();R=T.to_track_quat('Z','Y').to_matrix()
    for j in range(5):
        P=point+T*(.004*j-.008)
        line('Seizing',[P+R@v for v in arc((0,0,0),.019,0,TAU,23)],.0023,cord)
# Inflated net fender. Diamond mesh is woven over the actual pear-shaped shell.
B=V((1.302,.453,.272))
R=Euler((.56,-.327,.07)).to_matrix()
def bp(p):return B+R@V(p)
def surface(t,a,pad=0):
    r=(.251+pad)*sin(t)*(1-.048*cos(t))
    return V((r*cos(a),r*sin(a),(.255+pad)*cos(t)))
lathe('Rubber fender',B,[(surface(t,0).x,surface(t,0).z) for t in [pi-(pi-.345)*i/44 for i in range(45)]],orange,R,72)
lathe('Fender eye socket',B,[(.096,.236),(.095,.249),(.086,.26),(.069,.267),(.057,.292),(.051,.308)],navy,R)
lathe('Socket collar',B,[(.085,.254),(.079,.264)],chalk,R)
line('Eyelet',[bp((.04*cos(i*TAU/37),0,.324+.045*sin(i*TAU/37))) for i in range(38)],.017,navy,2)
laces=[];knots=[]
segments=8;rows=8
for j in range(rows+1):
    t=.366+2.52*j/rows
    for i in range(segments):
        a=TAU*(i+(j%2)*.5)/segments
        if j<rows:
            for sign in (1,-1):
                laces.append([bp(surface(t+2.52*k/(rows*12),a+sign*pi*k/(segments*12),.005)) for k in range(13)])
        center=surface(t,a,.009)
        tangent=V((-sin(a),cos(a),0))
        norm=surface(t,a).normalized()
        axis=norm.cross(tangent)
        knots.append([bp(center+.006*(tangent*cos(k*TAU/7)+norm*sin(k*TAU/7))+.00068*(k-8)*axis) for k in range(17)])
    if j in (0,rows):
        line('Gathered net',[bp(surface(t,i*TAU/68,.006)) for i in range(69)],.008,cord)
paths('Diamond lacing',laces,.0048,cord)
paths('Net knots',knots,.00365,tow[2])
line('Fender leash',smoothpath([bp((.017,.028,.334)),bp((0,-.029,.353)),bp((-.006,-.055,.336)),
    (1.146,.141,.421),(1.093,.126,.238),(1.058,.196,.036),(1.081,.395,.017),(1.149,.672,.014),
    (1.44,.775,.014),(1.77,.706,.015),(1.887,.529,.017),(1.907,.428,.025)],.013),.0108,cord,2)
# Two open perforated molded fish boxes. Narrow ribs and the raised top lips catch the light.
for idx,(center,angle,plastic) in enumerate([((1.512,1.177,0),-.137,sea),((1.579,1.927,0),.174,teal)]):
    Rb=Matrix.Rotation(angle,3,'Z')
    def world(p):return V(center)+Rb@V(p)
    def block(label,p,dim,col=plastic,bv=.003):return box(label,world(p),dim,col,bv,Rb)
    block('Crate floor',(0,0,.029),(.729,.49,.03),plastic,.009)
    for s in (-1,1):
        block('Base runner',(s*.287,0,.012),(.057,.465,.022))
        for sign in (-1,1):
            block('Corner post',(s*.36,sign*.24,.172),(.032,.034,.31),plastic,.007)
        for j in range(5):
            z=.058+j*.043
            block('Louver slat',(0,s*.242,z),(.714,.022,.033))
            block('End wall',(s*.36,0,z),(.022,.463,.033))
        for j in range(8):
            x=(j-3.5)*.089
            block('Molded web',(x,s*.25,.136),(.012,.023,.222))
        for j in range(5):
            block('Box end ribs',(s*.366,(j-2)*.094,.136),(.023,.014,.222))
        for k in (-1,1):
            block('Grip face',(k*.228,s*.245,.271),(.266,.021,.055))
            block('Grip face',(s*.361,k*.165,.271),(.021,.151,.055))
        for z,w,h in ((.031,.029,.029),(.24,.029,.018),(.304,.031,.022),(.322,.051,.022)):
            block('Raised edge',(0,s*.244,z),(.762,w,h))
            block('Raised edge',(s*.361,0,z),(w,.485,h))
        block('Reflective patch',(s*.31,-.257,.271),(.059,.004,.037),chalk,.001)
    txt=bpy.data.curves.new('Fisheries stencil','FONT');txt.body='17';txt.size=.053
    txt.align_x='CENTER';txt.align_y='CENTER';txt.extrude=.00068
    ob('Bin number',txt,chalk,world((-.157,-.257,.273)),Rb@Matrix.Rotation(pi/2,3,'X'))
    # Loosely piled seine mesh, cork floats and cork line tucked into the rear crate.
    if idx==1:
        nets=[]
        for i in range(125):
            dx=random.uniform(-.145,.145);dy=random.uniform(-.09,.09)
            h=random.uniform(.135,.294)
            nets.append([world((dx+.167*cos(t*.31),dy+.124*sin(t*.31),h+.029*sin(t*.92+i)+.014*cos(t*.51))) for t in range(22)])
        paths('Bundled seine',nets,.0047,teal)
        lead=[]
        for i in range(5):
            x=-.27+.131*i;y=-.111+.048*sin(i*1.9);z=.32+.028*cos(i*2.2)
            lead.append(world((x,y,z)))
            lathe('Cork float',world((x,y,z)),[(.017,-.05),(.036,-.043),(.043,-.022),(.043,.023),
                  (.035,.046),(.017,.051)],chalk if i%2 else orange,Rb@Matrix.Rotation(pi/2+.14*sin(i*2),3,'Y'),N=22)
        line('Float line',smoothpath(lead,.009),.008,cord)
