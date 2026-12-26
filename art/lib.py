import bpy, math, random, numpy as np
from mathutils import Vector as V, Matrix as M
from mathutils.bvhtree import BVHTree
MOD='/home/claude/benskin/jeu/mod/'
def reset():
    global C; bpy.ops.wm.read_factory_settings(use_empty=True); C=bpy.context.scene.collection; MATS.clear(); OBJ.clear(); GRP[0]='base'
# classe -> rugosite, metal, teinte, lumiere : tout ce qui n'a pas de texture partage UN materiau (1 seul dessin par objet)
CL={'mat':(.8,0,0,0),'double':(.95,0,0,0),'peinture':(.22,.05,0,0),'teint':(.22,.05,1,0),'metal':(.27,.95,0,0),'miroir':(.04,1,0,0),'vitre':(.06,.35,0,0),'cuir':(.5,0,0,0),'tissu':(.95,0,0,0),'peau':(.55,0,0,0),'lum':(.3,0,0,.55),'feu':(.25,0,0,.4),'reflet':(.6,0,0,.3),'lampe':(.4,0,0,.95)}
CO=['mur','tole','beton','terre','facade','enseignes']
MATS={}; OBJ=[]; GRP=['base']
def grp(n): GRP[0]=n
def lin(c): return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c)
def enc(x): return x*12.92 if x<=.0031308 else 1.055*x**(1/2.4)-.055
def reg(o,m,col=(1,1,1),smooth=True):
    if o.name not in C.objects:C.objects.link(o)
    for c in list(o.users_collection):
        if c!=C:c.objects.unlink(o)
    if m not in MATS:MATS[m]=bpy.data.materials.new(m)
    o.data.materials.clear();o.data.materials.append(MATS[m])
    if smooth and o.type=='MESH':
        for p in o.data.polygons:p.use_smooth=True
    o['col']=list(col);o['grp']=GRP[0];OBJ.append(o);return o
def mesh(v,f,m,c=(1,1,1),uv=None,sub=0,smooth=True):
    d=bpy.data.meshes.new('m');d.from_pydata(v,[],f);d.update()
    if uv:
        l=d.uv_layers.new(name='UV');
        for i,q in enumerate([u for face in uv for u in face]):l.data[i].uv=q
    o=reg(bpy.data.objects.new('m',d),m,c,smooth)
    if sub:s=o.modifiers.new('s','SUBSURF');s.levels=s.render_levels=sub
    return o
def ring(cx,cy,w,h,e,seg):
    r=[]
    for k in range(seg):
        a=2*math.pi*(k+.5)/seg;c,s=math.cos(a),math.sin(a);r.append((cx+w*math.copysign(abs(c)**(2/e),c),cy+h*math.copysign(abs(s)**(2/e),s)))
    return r
def skin(rings,m,c,sub=0,cap=True,smooth=True):
    n=len(rings[0]);v=[p for r in rings for p in r];f=[]
    for i in range(len(rings)-1):
        for k in range(n):f.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    if cap:f+=[tuple(range(n))[::-1],tuple((len(rings)-1)*n+k for k in range(n))]
    o=mesh(v,f,m,c,None,sub,smooth)
    if cap:
        import bmesh
        b=bmesh.new();b.from_mesh(o.data);bmesh.ops.recalc_face_normals(b,faces=b.faces);b.to_mesh(o.data);b.free()
    return o
def loft(secs,m,c,seg=12,e=2.6,sub=0,y0=0): # le long de X : x,z,demi-l,demi-h
    return skin([[(x,y0+p[0],p[1]) for p in ring(0,z,w,h,e,seg)] for x,z,w,h in secs],m,c,sub)
def tube(pts,r,m,c,sides=6,steps=3):
    pts=[V(p) for p in pts]
    if len(pts)>2:
        q=[]
        for i in range(len(pts)-1):
            a,b=pts[i],pts[i+1];p0=pts[i-1] if i else a*2-b;p3=pts[i+2] if i+2<len(pts) else b*2-a
            for s in range(steps):
                t=s/steps;q.append(.5*((2*a)+(b-p0)*t+(2*p0-5*a+4*b-p3)*t*t+(3*a-p0-3*b+p3)*t**3))
        pts=q+[pts[-1]]
    rs=r if isinstance(r,(list,tuple)) else None;R=[];up=None
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
        if up is None:up=V((0,0,1)) if abs(d.z)<.9 else V((1,0,0))
        s=d.cross(up).normalized();up=s.cross(d).normalized()
        rr=r if rs is None else float(np.interp(i/(len(pts)-1),np.linspace(0,1,len(rs)),rs))
        R.append([tuple(p+(s*math.cos(2*math.pi*k/sides)+up*math.sin(2*math.pi*k/sides))*rr) for k in range(sides)])
    return skin(R,m,c)
AX={'Y':(math.pi/2,0,0),'X':(0,math.pi/2,0),'Z':(0,0,0)}
def cyl(p,r,d,m,c,axis='Y',seg=14,r2=None,bev=0):
    bpy.ops.mesh.primitive_cone_add(vertices=seg,radius1=r,radius2=r if r2 is None else r2,depth=d,location=p,rotation=AX[axis] if isinstance(axis,str) else axis)
    o=reg(bpy.context.object,m,c)
    if bev:b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=2;b.limit_method='ANGLE'
    return o
def box(p,s,m,c,rot=(0,0,0),bev=0,seg=1):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p,rotation=rot);o=bpy.context.object;o.scale=s
    bpy.ops.object.transform_apply(location=False,rotation=False);reg(o,m,c)
    if bev:b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=seg
    return o
def ball(p,s,m,c,a=12,b=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=a,ring_count=b,radius=1,location=p);o=bpy.context.object;o.scale=(s,s,s) if not hasattr(s,'__len__') else s;return reg(o,m,c)
def tor(p,R,r,m,c,a=28,b=8):
    bpy.ops.mesh.primitive_torus_add(major_segments=a,minor_segments=b,major_radius=R,minor_radius=r,location=p,rotation=AX['Y']);return reg(bpy.context.object,m,c)
def atlas(n,cols,rows,sub=(0,0,1,1)):
    x,y=n%cols,n//cols;e=.004
    u0,u1=(x+sub[0])/cols+e/cols,(x+sub[2])/cols-e/cols;v1,v0=1-(y+sub[1])/rows-e/rows,1-(y+sub[3])/rows+e/rows;return u0,v0,u1,v1
def quad(a,b,c,d,m,col=(1,1,1),uv=(0,0,1,1),n=(1,1)): # a bas-gauche, b bas-droite, c haut-droite, d haut-gauche
    a,b,c,d=map(V,(a,b,c,d));nx,ny=n;v=[];f=[];U=[];g=lambda s,t:(uv[0]+(uv[2]-uv[0])*s,uv[1]+(uv[3]-uv[1])*t)
    for j in range(ny+1):
        for i in range(nx+1):s,t=i/nx,j/ny;v.append(tuple((a.lerp(b,s)).lerp(d.lerp(c,s),t)))
    for j in range(ny):
        for i in range(nx):
            q=j*(nx+1)+i;f.append((q,q+1,q+nx+2,q+nx+1));U.append([g(i/nx,j/ny),g((i+1)/nx,j/ny),g((i+1)/nx,(j+1)/ny),g(i/nx,(j+1)/ny)])
    return mesh(v,f,m,col,U,0,False)
def finish(name,origins={},rot=math.pi/2,ao=.9,dist=1.0,ground=True,angle=42,ratio=None,rays=28,coupe=0):
    dg=bpy.context.evaluated_depsgraph_get();R=M.Rotation(rot,4,'Z');groups={}
    av=[];af=[];items=[]
    for o in OBJ:
        e=o.evaluated_get(dg);me=bpy.data.meshes.new_from_object(e,depsgraph=dg);me.transform(R@o.matrix_world)
        if o.matrix_world.determinant()<0:me.flip_normals()
        if o.data.materials[0].name=='double':
            import bmesh
            b=bmesh.new();b.from_mesh(me);g=bmesh.ops.duplicate(b,geom=b.verts[:]+b.edges[:]+b.faces[:]);ff=[x for x in g['geom'] if isinstance(x,bmesh.types.BMFace)]
            bmesh.ops.reverse_faces(b,faces=ff)
            for v_ in {v for f_ in ff for v in f_.verts}:v_.co.z-=.004
            b.to_mesh(me);b.free()
        if coupe:
            import bmesh
            b=bmesh.new();b.from_mesh(me);y_=coupe
            while y_<19.9:bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=(0,y_,0),plane_no=(0,1,0),dist=1e-4);y_+=coupe
            b.to_mesh(me);b.free()
        n=len(av);av+=[v.co.copy() for v in me.vertices];af+=[tuple(n+i for i in p.vertices) for p in me.polygons];items.append((o,me))
    if ground:n=len(av);S=60;av+=[V((-S,-S,0)),V((S,-S,0)),V((S,S,0)),V((-S,S,0))];af.append((n,n+1,n+2,n+3))
    bvh=BVHTree.FromPolygons(av,af)
    rnd=random.Random(3);D=[]
    for i in range(rays):
        z=1-(i+.5)/rays;a=i*2.399963;r=math.sqrt(1-z*z);D.append(V((r*math.cos(a),r*math.sin(a),z)))
    cache={}
    def occ(p,n):
        k=(round(p.x,3),round(p.y,3),round(p.z,3),round(n.x,1),round(n.y,1),round(n.z,1))
        if k in cache:return cache[k]
        q=n.to_track_quat('Z','Y');h=0;w=0
        for d in D:
            dd=q@d;w+=d.z;hit=bvh.ray_cast(p+n*.012,dd,dist)
            if hit[0] is not None:h+=d.z*(1-(hit[3]/dist)**1.0)
        cache[k]=h/w;return h/w
    for o,me in items:
        c=lin(o['col']);at=me.color_attributes.new('Col','FLOAT_COLOR','CORNER');nm=me.corner_normals
        for p in me.polygons:
            for li in p.loop_indices:
                nn=nm[li].vector if o.type!='x' else p.normal
                a=1-ao*occ(me.vertices[me.loops[li].vertex_index].co,V(nn));a=max(a,.06);at.data[li].color=(enc(c[0]*a),enc(c[1]*a),enc(c[2]*a),1)
        me.color_attributes.active_color=at
        if not me.uv_layers:me.uv_layers.new(name='UV')
        me.uv_layers[0].name='UV';me.uv_layers.new(name='UV2');mn=o.data.materials[0].name
        if mn in CL or mn in CO:
            a_=me.uv_layers[0].data;b_=me.uv_layers[1].data
            if mn in CL:
                r_,m_,t_,e_=CL[mn]
                for i in range(len(a_)):a_[i].uv=(r_,1-m_);b_[i].uv=(0,1-(2+e_ if e_ else t_))
            else:
                for i in range(len(b_)):b_[i].uv=(CO.index(mn)+1,1)
            if 'uni' not in MATS:MATS['uni']=bpy.data.materials.new('uni')
            me.materials.clear();me.materials.append(MATS['uni'])
        groups.setdefault(o['grp'],[]).append(me)
    for o in list(bpy.data.objects):bpy.data.objects.remove(o)
    tot=0;res=[]
    for g,ms in groups.items():
        os=[]
        for me in ms:x=bpy.data.objects.new('t',me);C.objects.link(x);os.append(x)
        for x in bpy.data.objects:x.select_set(x in os)
        bpy.context.view_layer.objects.active=os[0]
        if len(os)>1:bpy.ops.object.join()
        x=bpy.context.view_layer.objects.active;x.name=g;x.data.name=g
        org=R@V(origins.get(g,(0,0,0)));x.data.transform(M.Translation(-org));x.location=org
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
        x.data.calc_loop_triangles();tot+=len(x.data.loop_triangles);res.append(x)
    for x in bpy.data.objects:x.select_set(True)
    bpy.ops.export_scene.gltf(filepath=MOD+name+'.glb',use_selection=True,export_apply=True,export_vertex_color='ACTIVE',export_materials='EXPORT',export_animations=False)
    print('MODELE',name,'tri',tot,{x.name:len(x.data.loop_triangles) for x in res},'mats',len(MATS));return res
