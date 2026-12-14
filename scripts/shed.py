"""Net loft, pier no. 17. World units in metres. Self-contained Blender 5 scene layer."""
import bpy, bmesh, math, random
from mathutils import Vector
from math import pi, sin, cos, atan2
rng = random.Random(417)
C = bpy.data.collections.new("02 | Net loft")
bpy.context.scene.collection.children.link(C)
def obj(n,d,p):
    ob=bpy.data.objects.new(n,d)
    ob.location=p
    C.objects.link(ob)
    return ob
def plain(n,c,r=.55,m=0,glow=0):
    a=bpy.data.materials.new("Loft • "+n)
    a.diffuse_color=(*c,1)
    a.use_nodes=True
    bs=a.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*c,1)
    bs.inputs['Roughness'].default_value=r
    bs.inputs['Metallic'].default_value=m
    if glow:
        bs.inputs['Emission Color'].default_value=(*c,1)
        bs.inputs['Emission Strength'].default_value=glow
    return a
def aged(n,col,lit,grain=(4,4,4),m=0,rough=.48,wear=None):
    a=plain(n,col,rough,m)
    tree=a.node_tree
    def node(ty,x,y):
        t=tree.nodes.new('ShaderNode'+ty); t.location=(x,y)
        return t
    link=tree.links.new
    shader=tree.nodes.get('Principled BSDF')
    uv=node('TexCoord',-1290,150)
    scale=node('VectorMath',-1090,150)
    scale.operation='MULTIPLY'
    link(uv.outputs['Object'],scale.inputs[0]);scale.inputs[1].default_value=grain
    info=node("ObjectInfo",-1070,-120)
    tex=node('TexNoise',-860,150)
    tex.noise_dimensions='4D'
    link(scale.outputs[0],tex.inputs[0]);link(info.outputs['Random'],tex.inputs['W'])
    tex.inputs['Scale'].default_value=1.85
    tex.inputs['Detail'].default_value=5
    tex.inputs['Roughness'].default_value=.68
    ramp=node('ValToRGB',-620,190)
    ramp.color_ramp.elements[0].position=.28
    ramp.color_ramp.elements[1].position=.7
    ramp.color_ramp.elements[0].color=(*col,1)
    ramp.color_ramp.elements[1].color=(*lit,1)
    if wear:
        ramp.color_ramp.elements[1].position=.60
        ramp.color_ramp.elements.new(.637).color=(*wear,1)
    link(tex.outputs['Fac'],ramp.inputs[0])
    color=node('MixRGB',-330,170);color.blend_type='MULTIPLY'
    color.inputs[0].default_value=.38
    link(ramp.outputs[0],color.inputs[1]);link(info.outputs['Random'],color.inputs[2])
    link(color.outputs[0],shader.inputs['Base Color'])
    bump=node('Bump',-325,-220)
    bump.inputs['Strength'].default_value=.38
    bump.inputs['Distance'].default_value=.006
    link(tex.outputs['Fac'],bump.inputs['Height']);link(bump.outputs[0],shader.inputs['Normal'])
    remap=node('MapRange',-600,-115);remap.inputs['To Min'].default_value=rough-.24;remap.inputs['To Max'].default_value=rough+.20
    link(tex.outputs['Fac'],remap.inputs[0]);link(remap.outputs[0],shader.inputs['Roughness'])
    return a
sea=aged("Weathered teal • vertical cedar",(.013,.030,.024),(.071,.17,.148),(31,31,1.4),wear=(.098,.073,.046))
red=aged("Red oxide primer",(.063,.012,.006),(.30,.049,.019),(28,28,1.75),wear=(.135,.062,.029))
trim=aged("Old cream • peeling",(.094,.072,.040),(.49,.439,.293),(9,9,9),wear=(.116,.072,.033))
beam=aged("Tarred beams",(.015,.009,.005),(.10,.056,.025),(7,7,12))
iron=aged("Rain • galvanised",(.027,.037,.042),(.113,.14,.145),(5,5,5),.71,.34,(.084,.041,.016))
rust=aged("Pipework • corrosion",(.012,.013,.014),(.098,.073,.044),(6,6,5),.62,.40,(.22,.058,.016))
roof=aged("Corrugated slate zinc",(.012,.022,.031),(.047,.061,.071),(3,3,7),.67,.31,(.041,.024,.019))
dark=plain("Recess",(.003,.004,.005),.77)
wire=plain("Vulcanised rubber",(.008,.009,.008),.41)
bolt=plain("Stainless fasteners",(.22,.18,.14),.37,.84)
brass=plain("Weathered brass",(.24,.118,.033),.32,.79)
shade=plain("Green enamel",(.018,.074,.058),.24,.39)
white=plain("Ivory",(.55,.46,.29),.36)
sign=plain("Enamel • midnight",(.013,.035,.038),.24,.33)
globe=plain("Filament", (1,.55,.24), .28, 0, 14)
cache={}
def geo(n,v,faces,ma,p=(0,0,0),bev=0,smooth=False):
    d=bpy.data.meshes.new(n)
    d.from_pydata(v,[],faces);d.update();d.materials.append(ma)
    if bev:
        b=bmesh.new();b.from_mesh(d)
        bmesh.ops.bevel(b,geom=list(b.edges),offset=bev,segments=2,affect='EDGES',profile=.50)
        b.to_mesh(d);b.free()
    if smooth:
        for f in d.polygons:f.use_smooth=True
    return obj(n,d,p)
def box(n,p,s,ma,be=.002,rot=None):
    key=(tuple(round(a,5) for a in s),ma.name,be)
    if key not in cache:
        x,y,z=(a*.5 for a in s)
        v=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
        faces=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        ob=geo(n,v,faces,ma,p,min(be,x*.55,y*.55,z*.55)); cache[key]=ob.data
    else:ob=obj(n,cache[key],p)
    if rot:ob.rotation_euler=rot
    return ob
def turned(n,p,rings,ma,k=24,smooth=True):
    key=(tuple(rings),k,ma.name,smooth)
    if key in cache:return obj(n,cache[key],p)
    verts=[(r*cos(t*2*pi/k),r*sin(t*2*pi/k),z) for z,r in rings for t in range(k)]
    faces=[]
    for j in range(len(rings)-1):
        for i in range(k):
            q=(i+1)%k+j*k; u=i+j*k
            faces.append((u,q,q+k,u+k))
    faces.extend((tuple(reversed(range(k))),tuple(range(len(verts)-k,len(verts)))))
    ob=geo(n,verts,faces,ma,p,0,smooth)
    ob.data.polygons[-1].use_smooth=ob.data.polygons[-2].use_smooth=False
    cache[key]=ob.data
    return ob
def pipe(n,a,b,r,ma,k=12):
    v=Vector(b)-Vector(a);h=round(v.length*.5,5)
    ob=turned(n,(Vector(a)+Vector(b))*.5,[(-h,r),(h,r)],ma,k,k>8)
    ob.rotation_euler=v.to_track_quat("Z","Y").to_euler()
    return ob
def cable(n,pts,r,ma=wire):
    d=bpy.data.curves.new(n,'CURVE');d.dimensions='3D';d.resolution_u=10
    d.bevel_depth=r;d.bevel_resolution=2;d.use_fill_caps=True
    path=d.splines.new('BEZIER');path.bezier_points.add(len(pts)-1)
    for nd,p in zip(path.bezier_points,pts):
        nd.co=p;nd.handle_left_type='AUTO';nd.handle_right_type='AUTO'
    d.materials.append(ma)
    return obj(n,d,(0,0,0))
def light(n,p,energy,c,r=.1,tar=None,h=None):
    d=bpy.data.lights.new(n,"AREA" if tar else "POINT")
    d.color=c;d.energy=energy
    lamp=obj(n,d,p)
    if tar:
        d.shape="RECTANGLE";d.size=r;d.size_y=h or r
        lamp.rotation_euler=(Vector(tar)-Vector(p)).to_track_quat('-Z','Y').to_euler()
    else:d.shadow_soft_size=r
    return lamp
# Weatherboards split above and below the four openings, with a dark reveal.
x0,x1,y0,y1=-5.3,-1.36,1.8,8.8
xm=(x0+x1)*.5;h=2.73;peak=3.86
door=-2.175
def facade(side):
    if side:
        pos=lambda u,d,z:(x1+d,u,z)
        size=lambda w,t,l:(t,w,l)
        start,end=y0,y1;windows=[(3.51,1.63,.985,2.14),(6.92,1.22,1.26,2.14)]
        holes=windows
    else:
        pos=lambda u,d,z:(u,y0-d,z)
        size=lambda w,t,l:(w,t,l)
        start,end=x0,x1;windows=[(-3.934,1.472,.917,2.136)]
        holes=windows+[(door,.99,0,2.23)]
    def plank(n,u,d,z,w,t,l,mat,be=.002):
        return box(n,pos(u,d,z),size(w,t,l),mat,be)
    cuts=sorted([start,end]+[u+a*w/2 for u,w,b,t in holes for a in (-1,1)])
    plank('Underfelt',(end+start)/2,-.22,h/2,end-start,.03,h,dark)
    plank('Skirting',(end+start)/2,-.058,.085,end-start,.121,.17,beam)
    for L,R in zip(cuts,cuts[1:]):
        mid=(L+R)/2
        spans=[(.146,h)]
        for u,w,b,t in holes:
            if abs(mid-u)<w*.5:spans=[(.146,b),(t,h)]
        count=max(1,round((R-L)/.142));width=(R-L)/count
        for i in range(count):
            u=L+width*(i+.5)
            for bot,top in spans:
                if top<=bot:continue
                delta=rng.uniform(-.003,.0025)
                plank("T&G siding",u,delta-.021,(top+bot)/2,width-.002,.042,top-bot,sea,.0038)
                if i%2==1 and top-bot>1:
                    for z in [bot+.082,top-.082]:
                        pipe("Nail",pos(u,delta-.002,z),pos(u,delta+.002,z),.0048,rust,6)
    for u in [start+.041,end-.041]:plank("Corner batten",u,.017,1.405,.112,.057,2.73,trim,.004)
    plank("Fascia",(start+end)/2,.026,h-.058,end-start,.078,.13,beam)
    for u,w,b,t in windows:
        ht=t-b;mid=(b+t)*.5
        for j in [-1,1]:
            plank("Casing",u+j*w/2,.012,mid,.085,.137,ht+.114,trim,.005)
            plank("Casing",u,.015,mid+j*ht/2,w+.142,.125,.083,trim,.005)
        plank("Drip rail",u,.051,t+.059,w+.172,.161,.031,iron)
        plank("Sill",u,.045,b-.045,w+.198,.22,.06,beam,.005)
        plank("Sill • zinc",u,.048,b-.011,w+.20,.221,.012,iron)
        plank("Transom",u,.012,mid,w,.071,.037,trim)
        for j in [-1,0,1]:plank('Mullion',u+j*w*.25,.013,mid,.052 if not j else .029,.078,ht,trim)
        # Grimy wired glass, with a soft translucent glow from the interior.
        glass=plain("Smoked glass",(.024,.014,.006),.225,.07)
        tree=glass.node_tree; s=tree.nodes.get('Principled BSDF')
        s.inputs['Emission Strength'].default_value= 1.12 if u<0 else (.94 if u<5 else .24)
        tc=tree.nodes.new('ShaderNodeTexCoord');tc.location=(-1030,220)
        tex=tree.nodes.new('ShaderNodeTexNoise');tex.location=(-825,220)
        tex.inputs['Scale'].default_value=1.82;tex.inputs['Detail'].default_value=5;tex.inputs['Roughness'].default_value=.7
        tree.links.new(tc.outputs["Object"],tex.inputs[0])
        ramp=tree.nodes.new('ShaderNodeValToRGB');ramp.location=(-550,210)
        ramp.color_ramp.elements[0].position=.19;ramp.color_ramp.elements[0].color=(.106,.025,.006,1)
        ramp.color_ramp.elements[1].position=.79;ramp.color_ramp.elements[1].color=(1,.45,.149,1)
        tree.links.new(tex.outputs[0],ramp.inputs[0])
        tree.links.new(ramp.outputs[0],s.inputs['Emission Color'])
        plank("Lamplit interior",u,-.156,mid,w+.026,.014,ht+.038,glass)
        # Roller shade, Venetian slats and irregular objects behind the glass.
        for j in range(5 if u<5 else 9):
            plank("Slatted blind",u,-.082,t-.047-j*.046,w,.033,.025,beam)
        for i in range(5):
            a=u-w*.444+w*.052*i;v=rng.uniform(.105,.244)
            pipe("Jars",pos(a,-.083,b),pos(a,-.083,b+v),.03,beam)
            pipe("Jar mouth",pos(a,-.083,b+v-.01),pos(a,-.083,b+v+.026),.017,iron)
        if u<0:
            for i in range(4):plank("Manual",u+.444,-.097,b+.034+i*.043,.27+rng.random()*.075,.095,.04,dark)
        else:plank('Radio',u+.26,-.079,b+.10,.36,.125,.197,dark)
        light("Loft • window bounce",pos(u,.094,mid),18 if u<0 else (15 if u<5 else 5),(1,.426,.162),w*.84,pos(u,1.5,mid-.47),ht*.83)
facade(0);facade(1)
box("Rear wall", (xm,y1-.055,h/2),(x1-x0,.11,h),sea)
box("Gable wall", (x0+.05,(y0+y1)*.5,h/2),(.10,y1-y0,h),sea)
for y in [y0,y1]:
    for i in range(28):
        w=(x1-x0)/28;u=x0+w*(i+.5)
        z=(peak-h)*(1-abs(u-xm)/(x1-xm))+.02
        box("Gable boarding",(u,y+.022,h+z/2),(w-.002,.042,z),sea)
for i in range(7):
    box("Attic • weather louvre",(xm,1.76,2.92+i*.054),(.61-i*.031,.061,.048),iron,.003,(.34,0,0))
# Tongue-and-groove service door.
box("Door • core",(door,1.865,1.122),(.97,.083,2.21),beam)
for i in range(7):box("Door • redwood",(door+(i-3)*.129,1.814,1.115),(.126,.036,2.112),red,.003)
for j in [-1,1]:
    box("Door • frame",(door+j*.494,1.775,1.125),(.095,.145,2.25),trim,.004)
    box("Door • stile",(door+j*.386,1.779,1.115),(.105,.038,2.127),red)
box("Door • lintel",(door,1.77,2.222),(1.10,.144,.105),trim,.005)
for z in [.135,1.04,2.115]:box("Door • rail",(door,1.775,z),(.703,.039,.12),red)
box("Kick plate",(door,1.745,.164),(.855,.009,.163),iron)
box("Threshold",(door,1.75,.036),(1.06,.30,.072),beam,.009)
for z in [.37,1.20,1.94]:
    box("Strap hinge",(door-.354,1.749,z),(.225,.018,.043),rust)
    pipe("Hinge pin",(door-.447,1.723,z-.055),(door-.447,1.723,z+.055),.015,rust)
    for a in [.27,.38]:pipe("Coach screw",(door-a,1.747,z),(door-a,1.733,z),.011,bolt,6)
box('Escutcheon',(door+.358,1.748,1.016),(.083,.016,.23),rust)
pipe('Latch',(door+.354,1.75,1.081),(door+.354,1.683,1.081),.028,brass)
pipe('Latch handle',(door+.354,1.682,1.081),(door+.213,1.682,1.081),.017,brass)
box("Door glass frame",(door,1.772,1.687),(.603,.048,.496),red)
box("Door glass",(door,1.745,1.687),(.522,.012,.412),plain("Frost",(.72,.261,.062),.415,0,.25))
for a in [-1,1]:box("Door mullion",(door+a*.087,1.731,1.687),(.022,.025,.414),red)
box("Door transom",(door,1.731,1.687),(.529,.025,.022),red)
# Enamel number plaque
for y,w,z,mat in [(1.77,.324,.237,white),(1.759,.306,.219,sign)]:
    box("Porcelain plaque",(-2.914,y,1.733),(w,.017,z),mat,.005)
txt=bpy.data.curves.new('Pier number',type='FONT');txt.body='17';txt.size=.222
txt.align_x='CENTER';txt.align_y='CENTER';txt.extrude=.001;txt.materials.append(white)
obj('Loft number',txt,(-2.914,1.747,1.729)).rotation_euler.x=pi*.5
for a in [-1,1]:pipe("Screw",(-2.914+a*.13,1.751,1.733),(-2.914+a*.13,1.746,1.733),.007,brass)
# Sheet-metal roof, rolled edges, eave liner, gutter and drain.
run=(x1-x0)/2
slope=(peak-h)/run
angle=atan2(peak-h,run)
outer=run+.214
fall=outer*slope
half=(outer**2+fall**2)**.5*.5
ym=(y0+y1)/2
for signum in [-1,1]:
    rot=(0,angle*signum,0)
    box("Roof • deck",(xm+signum*outer*.5,ym,peak-fall*.5+.025),(half*2,7.52,.062),beam,.005,rot)
    for y in (y0-.277,y1+.277):
        box("Bargeboard",(xm+signum*outer*.5,y,peak-fall*.5-.039),(half*2+.058,.052,.161),trim,.005,rot)
        box("Rake flashing",(xm+signum*outer*.5,y-(.015 if y<2 else -.015),peak-fall*.5+.068),(half*2+.1,.073,.049),iron,.003,rot)
    for band in range(9):
        v=[];fs=[]
        for j in range(91):
            y=ym-3.8+(band+j/90)*7.6/9
            off=.092+.017*sin(2*pi*j/10)
            v.extend([(xm,y,peak+off),(xm+signum*outer,y,peak-fall+off)])
            if j:
                a=j*2;loop=[a-2,a-1,a+1,a]
                fs.append(loop if signum>0 else loop[::-1])
        geo("Ripple tin",v,fs,roof,smooth=True)
    for i in range(14):
        y=ym-3.485+i*.535
        box('Rafter end',(xm+signum*(run+.045),y,h-.093),(.31,.079,.094),beam,.003,rot)
    pipe("Gutter",(xm+signum*outer,1.485,peak-fall+.001),(xm+signum*outer,9.107,peak-fall+.001),.061,iron,20)
    for i in range(10):
        y=1.61+i*.82
        pipe("Gutter strap",(xm+signum*outer,y,peak-fall+.001),(xm+signum*outer,y+.028,peak-fall+.001),.067,rust,12)
pipe("Ridge cap",(xm,1.451,peak+.081),(xm,9.148,peak+.081),.079,roof,20)
cable("Drainpipe bend",[(-1.146,2.052,2.604),(-1.146,2.052,2.485),(-1.247,2.052,2.33),(-1.247,2.052,2.23)],.041,iron)
pipe("Drainpipe",(-1.247,2.052,.236),(-1.247,2.052,2.237),.041,iron,22)
cable("Boot",[(-1.247,2.052,.245),(-1.247,2.052,.16),(-1.247,1.982,.109),(-1.247,1.84,.109)],.042,iron)
for z in [.32,1.619,2.233]:
    pipe('Drain coupling',(-1.247,2.052,z-.03),(-1.247,2.052,z+.03),.0465,rust,20)
    box("Drain bracket",(-1.321,2.052,z),(.10,.12,.036),iron)
# Furnace flue, spark arrestor cap and guy wires
cx,cy=-2.586,4.06
base=peak-slope*(cx-xm)
box("Sheet flashing",(cx,cy,base+.108),(.61,.56,.068),iron,.005,(0,angle,0))
turned("Smoke vent",(cx,cy,base),[(-.162,.146),(.182,.146),(.345,.108),(.355,.108),(1.49,.108),(1.51,.122),(1.555,.122)],rust)
for z in [.484,1.184]:pipe("Flue band",(cx,cy,base+z),(cx,cy,base+z+.042),.118,iron,20)
for i in [-1,1]:
    box("Cap support",(cx+i*.105,cy,base+1.625),(.021,.022,.172),rust)
    cable("Guy line",[(cx+i*.077,cy,base+1.219),(cx+.332*i,cy+.594*i,base+.57-.19*i),(cx+i*.65,cy+1.18*i,base+.117-i*.65*slope)],.004,rust)
turned("Rain cap",(cx,cy,base+1.70),[(0,.197),(.023,.197),(.129,.017)],iron)
# Front goose-neck light, with enamel shade and guard.
sx,sy,sz=door,1.399,2.416
pipe('Lamp plate',(sx,1.81,2.419),(sx,1.728,2.419),.092,rust,28)
cable("Bent lamp neck",[(sx,1.739,2.419),(sx,1.669,2.425),(sx,1.57,2.55),(sx,1.449,2.567),(sx,sy,2.521),(sx,sy,sz+.041)],.0174,rust)
turned("Collar",(sx,sy,sz),[(.027,.05),(.08,.05),(.083,.041),(.108,.041)],rust,24)
turned("Lamp shade",(sx,sy,sz),[(-.063,.18),(-.054,.183),(-.043,.17),(-.002,.089),(.036,.063),(.054,.062)],shade,36)
turned("Lamp reflector",(sx,sy,sz),[(-.065,.173),(-.062,.174)],white,32)
turned("Incandescent bulb",(sx,sy,sz),[(-.199,.018),(-.188,.041),(-.159,.053),(-.117,.050),(-.083,.032),(-.057,.035)],globe,24).visible_shadow=False
for i in range(8):
    angle0=i*pi/4
    cable("Guard",[(sx+cos(angle0)*r,sy+sin(angle0)*r,sz-z) for z,r in [(.059,.073),(.165,.075),(.21,.054),(.226,.006)]],.0032,rust)
for z in [.079,.168]:
    cable('Lamp guard ring',[(sx+.076*cos(j*pi/6),sy+.076*sin(j*pi/6),sz-z) for j in range(13)],.0036,rust)
light("Loft • porch bulb",(sx,sy,sz-.149),55,(1,.394,.124),.068)
# Old surface-mounted service panel and exposed conduits
box("Service box",(-1.267,2.39,1.47),(.145,.313,.468),iron,.013)
box("Fuse panel",(-1.188,2.39,1.47),(.03,.301,.441),rust,.009)
box("Maintenance tag",(-1.168,2.39,1.513),(.012,.148,.074),trim,.004)
for i in range(4):box("Rain hood",(-1.168,2.39,1.325+i*.028),(.024,.189,.014),iron,.002,(0,.26,0))
for y in [2.32,2.449]:
    for a,b in [(.015,1.26),(1.665,2.437)]:
        pipe("EMT",(-1.314,y,a),(-1.314,y,b),.015,iron)
        for z in (a+.063,b-.055):pipe("Clip",(-1.314,y,z),(-1.314,y,z+.032),.019,rust)
cable('Feeder',[(-1.314,2.449,2.366),(-1.309,2.45,2.48),(-1.304,2.61,2.519),(-1.308,8.719,2.516)],.017,iron)
cable('Lead cable',[(sx,1.747,2.42),(-2.053,1.742,2.46),(-1.92,1.735,2.527),(-1.317,1.749,2.494),(-1.301,1.897,2.461),(-1.314,2.32,2.436)],.010,wire)
for n in range(2):
    cable("Slack cable",[(-1.264,2.392,2.448),(-1.277,3.74,2.308-n*.057),(-1.279,4.7,2.487),(-1.274,6.6,2.337+n*.078),(-1.264,8.548,2.542)],.007+n*.0025)
    cable("Overhead cable",[(-5.199,1.685,2.55),(-4.019,1.673,2.331+n*.068),(-2.932,1.70,2.524),(-2.629,1.743,2.543),(-2.209,1.715,2.452)],.007+n*.002)
for x in (-5.023,-2.921,-1.531):
    box("Porcelain cutout",(x,1.74,2.531),(.092,.109,.088),rust)
    pipe("Insulator",(x,1.72,2.531),(x,1.639,2.531),.027,white)
# Rope-wrapped life float and hook on the return wall
ringmat=aged("Rescue orange",(.18,.024,.001),(.78,.104,.003),(6,6,8),0,.38)
fx,fy,fz=-1.20,5.172,1.55
box("Buoy bracket",(-1.28,fy,fz+.37),(.151,.12,.166),rust,.012)
for i in range(8):
    v=[];f=[]
    for j in range(13):
        a=(i*pi/4-pi/8)+j*pi/48
        rad=.094 if i%2 else .092
        for k in range(18):
            b=2*pi*k/18;r=.315+rad*cos(b)
            v.append((fx+rad*sin(b),fy+cos(a)*r,fz+sin(a)*r))
            if j:
                p=(j-1)*18+k;q=(j-1)*18+(k+1)%18
                f.append([p,p+18,q+18,q])
    geo("Life ring",v,f,white if i%2 else ringmat,smooth=True)
cable("Lifeline",[(fx+.015,fy+cos(i*pi/8)*(.447-.041*cos(i*pi/2)),fz+sin(i*pi/8)*(.447-.041*cos(i*pi/2))) for i in range(17)],.009,trim)
print("Net loft built",len(C.objects),"objects")
