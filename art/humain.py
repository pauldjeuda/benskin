# Personnages Microsoft Rocketbox (licence MIT) : pose par cinematique inverse, casque, texture reduite.
from lib import *
import lib,sys,os,glob,cv2,io,contextlib
from PIL import Image
RB='/home/claude/src/rb/Assets/Avatars/';TEX='/home/claude/benskin/jeu/tex/'
A={ # nom interne -> avatar, teint cible (None = naturel), peau nue en plus des mains/tete, assombrir cheveux
 'p0':('Adults/Male_Adult_12',None,()), 'p1':('Adults/Female_Adult_07',(112,72,50),('Spine2',)), 'p2':('Professions/Business_Male_04',(104,66,46),()), 'p3':('Adults/Male_Adult_18',None,()),
 'p4':('Professions/Business_Female_01',(118,76,54),()), 'p5':('Professions/Medical_Male_02',(98,62,44),()),
 'c0':('Professions/Business_Male_05',(110,70,49),()), 'c1':('Adults/Female_Adult_03',(108,69,48),('Forearm','UpperArm','Clavicle','Spine2')), 'c2':('Adults/Male_Adult_08',(94,59,41),()),
 'c3':('Adults/Male_Adult_01',(102,65,45),('Forearm','UpperArm','Calf','Thigh')), 'c4':('Adults/Female_Adult_09',(122,80,57),())}
def nrm(v):return v/np.linalg.norm(v)
def frame(d,n):
    d=nrm(d);n=nrm(n-d*np.dot(n,d));return np.stack([d,n,np.cross(d,n)],1)
def rot(ax,a):
    ax=nrm(np.array(ax,float));K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);return np.eye(3)+math.sin(a)*K+(1-math.cos(a))*K@K
class Avatar:
    def __init__(s,key,ratio=1):
        s.key=key;path,s.teint,s.nu=A[key];bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.wm.fbx_import(filepath=glob.glob(RB+path+'/Export/*[0-9].fbx')[0]);arm=next(o for o in bpy.data.objects if o.type=='ARMATURE');ob=[o for o in bpy.data.objects if o.type=='MESH'][0]
        for m in list(ob.modifiers):ob.modifiers.remove(m)
        if ratio<1:d=ob.modifiers.new('d','DECIMATE');d.ratio=ratio
        me=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh();W=np.array(ob.matrix_world);Z=np.array([[0,-1,0],[1,0,0],[0,0,1.]])
        co=np.array([v.co[:] for v in me.vertices]);s.v=(co@W[:3,:3].T+W[:3,3])@Z.T
        aw=np.array(arm.matrix_world);s.b={b.name[6:]:Z@(aw[:3,:3]@np.array(b.head_local)+aw[:3,3]) for b in arm.data.bones};s.par={b.name[6:]:(b.parent.name[6:] if b.parent else None) for b in arm.data.bones};s.ordre=[b.name[6:] for b in arm.data.bones]
        gn=[g.name[6:] for g in ob.vertex_groups];s.w=[[(gn[g.group],g.weight) for g in v.groups if g.weight>.001] for v in me.vertices]
        s.dom=[max(x,key=lambda t:t[1])[0] if x else 'Pelvis' for x in s.w];mn=[m.name for m in ob.data.materials];uv=me.uv_layers[0].data
        s.f=[tuple(p.vertices) for p in me.polygons];s.uv=[[tuple(uv[i].uv) for i in p.loop_indices] for p in me.polygons];s.mat=[mn[p.material_index] for p in me.polygons];s.path=RB+path
        s.R={};s.P={}
    # ---- cinematique : R = rotation monde, P = nouvelle position de l'articulation
    def suit(s,b):
        p=s.par[b]
        while p not in s.R:p=s.par[p]
        return s.P[p]+s.R[p]@(s.b[b]-s.b[p]),s.R[p]
    def met(s,b,R,P=None):s.P[b]=s.suit(b)[0] if P is None else np.array(P,float);s.R[b]=R
    def ik(s,a,b,c,cible,pole,axe0,signe=1):
        S,_=s.suit(a);l1=np.linalg.norm(s.b[b]-s.b[a]);l2=np.linalg.norm(s.b[c]-s.b[b]);T=np.array(cible,float);d=T-S;D=min(np.linalg.norm(d),(l1+l2)*.995);u=nrm(d);T=S+u*D
        x=(l1*l1-l2*l2+D*D)/(2*D);h=math.sqrt(max(l1*l1-x*x,0));p=np.array(pole,float);p=nrm(p-u*np.dot(p,u));E=S+u*x+p*h;n=np.cross(E-S,T-E)*signe
        if np.linalg.norm(n)<1e-5:n=np.cross(u,p)*signe
        s.met(a,frame(E-S,n)@frame(s.b[b]-s.b[a],axe0(s,a,b,c)).T,S);s.met(b,frame(T-E,n)@frame(s.b[c]-s.b[b],axe0(s,a,b,c)).T,E);return T
    def pose(s,hip,pel,dos,cou,tete,mains,coudes,pieds,genoux,pied_dir=(1,0,-.12),poing=(.9,1.1,.8),mains_dir=None,mains_trav=None,tourne=0):
        s.R={};s.P={};s.met('Pelvis',rot((0,1,0),pel),hip) if s.par['Pelvis'] in(None,) else None
        if 'Pelvis' not in s.R:s.P[None]=0;s.R['Pelvis']=rot((0,1,0),pel);s.P['Pelvis']=np.array(hip,float)
        a=pel
        for b,k in zip(('Spine','Spine1','Spine2'),dos):a+=k;s.met(b,rot((0,1,0),a))
        s.met('Neck',rot((0,1,0),a+cou));s.met('Head',rot((0,0,1),tourne)@rot((0,1,0),a+cou+tete))
        bras0=lambda s,a,b,c:np.cross(s.b[b]-s.b[a],s.b[c]-s.b[b]);jam0=lambda s,a,b,c:np.array([0,1.,0])
        for k,sg in(('L',1),('R',-1)):
            m=mains[k];s.met(f'{k} Clavicle',s.R['Spine2'])
            T=s.ik(f'{k} UpperArm',f'{k} Forearm',f'{k} Hand',m,coudes[k],bras0)
            base=s.b[f'{k} Finger2']-s.b[f'{k} Hand'];tr=s.b[f'{k} Finger1']-s.b[f'{k} Finger4'];d=np.array(mains_dir[k] if mains_dir and k in mains_dir else (.93,0,-.35),float);t=np.array(mains_trav[k] if mains_trav and k in mains_trav else (0,-sg,0.),float)
            H=frame(d,t)@frame(base,tr).T;s.met(f'{k} Hand',H,T);ax=nrm(t)*sg
            for f in '1234':
                c=0
                for j,q in enumerate(('','1','2')):c+=poing[j] if not(isinstance(poing,dict)) else 0;s.met(f'{k} Finger{f}{q}',rot(ax,-c if sg<0 else -c)@H if False else rot(nrm(np.cross(nrm(d),np.array([0,0,1.]) if abs(nrm(d)[2])<.9 else np.array([-1.,0,0]))) * (1),-c)@H)
            c=0
            for q in('','1','2'):c+=.35*(poing[0]>.5);s.met(f'{k} Finger0{q}',rot(ax,c*-.6)@H)
            p=pieds[k];F=s.ik(f'{k} Thigh',f'{k} Calf',f'{k} Foot',p,genoux[k],jam0)
            fd=s.b[f'{k} Toe0']-s.b[f'{k} Foot'];fd2=np.array([fd[0],0,fd[2]]);s.met(f'{k} Foot',frame(np.array(pied_dir,float),(0,1,0))@frame(np.array([1.,0,0]),(0,1,0)).T@rot((0,0,1),0),F)
        for b in s.ordre:
            if b not in s.R and s.par[b]:s.met(b,s.suit(b)[1])
        out=np.zeros_like(s.v);Rm={b:(s.R[b],s.P[b]-s.R[b]@s.b[b]) for b in s.R if b}
        for i,l in enumerate(s.w):
            t=sum(w for _,w in l) or 1
            for b,w in l:
                r,q=Rm.get(b,Rm['Pelvis']);out[i]+=(r@s.v[i]+q)*w/t
        s.out=out;s.tete=(s.R['Head'],s.P['Head']);return out
    # ---- texture : corps + tete cote a cote, teint adapte, taille reduite
    def texture(s,nom,H):
        t=lambda k:(sorted(glob.glob(s.path+'/Textures/*'+k+'*color*.tga'))+[None])[0];im=[]
        for k in('body','head'):
            a=np.array(Image.open(t(k)).convert('RGB').resize((1024,1024),Image.LANCZOS)).astype(np.float32)
            if s.teint:
                m=np.zeros((1024,1024),np.uint8);ok=('Hand','Finger','Neck','Head','Eye','Mouth','Lip','Cheek','Jaw','Nose','Mass','Can','Tongue')+tuple(s.nu)
                for f,u,mt in zip(s.f,s.uv,s.mat):
                    if mt.endswith(k) and (k=='head' or any(q in s.dom[i] for q in ok for i in f)):cv2.fillConvexPoly(m,np.array([[int(x%1*1024) if x!=1 else 1023,int((1-y)*1024)] for x,y in u]),255)
                m=cv2.GaussianBlur(cv2.dilate(m,np.ones((7,7),np.uint8)),(0,0),2)/255.;hsv=cv2.cvtColor((a/255).astype(np.float32),cv2.COLOR_RGB2HSV);h,sa,v=hsv[...,0],hsv[...,1],hsv[...,2]
                q=((h<48)|(h>340))*np.clip((sa-.06)/.08,0,1)*np.clip((v-(.18 if 'Spine2' not in s.nu or k=='head' else .52))/.15,0,1);q=cv2.GaussianBlur(q.astype(np.float32),(0,0),1.5)*m
                sel=a[(q>.7)];med=np.median(sel,0) if len(sel) else np.array([200,150,120.]);r=np.array(s.teint,float)/med;b=a*r;lum=a.mean(2,keepdims=True)/med.mean();b=b*np.clip(lum,.55,1.25)**.25
                a=a*(1-q[...,None])+b*q[...,None]
            im.append(a)
        full=np.hstack(im);full=cv2.resize(full,(H*2,H),interpolation=cv2.INTER_AREA);full=np.clip(full+.35*(full-cv2.GaussianBlur(full,(0,0),1.0)),0,255);Image.fromarray(full.astype(np.uint8)).save(TEX+nom+'.jpg',quality=88)
        if t('opacity'):
            o=Image.open(t('opacity')).convert('RGBA').resize((512,512),Image.LANCZOS);o=np.array(o).astype(np.float32)
            if s.teint:o[...,:3]*=.42
            Image.fromarray(o.astype(np.uint8)).save(TEX+nom+'_c.png')
    def poser(s,nom,casque=None,sans=()):
        v=s.out.copy()
        if casque:                         # la coiffure rentre dans le casque
            R,P=s.tete;c=P+R@CC
            for i,b in enumerate(s.dom):
                if b in('Head',) or 'Eye' in b and 0:
                    q=R.T@(v[i]-c)
                    if q[2]>-.02 or q[0]<-.03:
                        k=np.linalg.norm(q/np.array(RC)*1.06)
                        if k>1 and q[2]>-.10:v[i]=c+R@(q/k)
        grp('base')
        for cl,test in((nom,lambda m:not 'opac' in m),(nom+'_c',lambda m:'opac' in m)):
            idx=[i for i in range(len(s.f)) if test(s.mat[i])]
            if not idx:continue
            us=sorted({j for i in idx for j in s.f[i]});mp={j:k for k,j in enumerate(us)};uv=[[((x%1 if x not in(0,1) else x)*.5+(.5 if s.mat[i].endswith('head') else 0),y) if cl==nom else (x,y) for x,y in s.uv[i]] for i in idx]
            mesh([tuple(v[j]) for j in us],[tuple(mp[j] for j in s.f[i]) for i in idx],cl,(1,1,1),uv);s.us=us
RC=(.140,.121,.142);CC=np.array([.022,0,.098])
def casque(av,k,integral=0,bande=None):
    R,P=av.tete;c=P+R@CC;Q=M.Translation(V(c))@M(R.tolist()).to_4x4();B0=lambda x,y,z:tuple(Q@V((x,y,z)))
    ss=lambda t:max(0,min(1,t))**2*(3-2*max(0,min(1,t)))
    def coque(z0,z1,phis,nz,gon=0):          # z0(phi) haut -> z1(phi) bas ; bord lisse
        v=[];f=[]
        for ph in phis:
            for j in range(nz+1):
                t=j/nz;za,zb=z0(ph),z1(ph);ta,tb=math.acos(max(-1,min(1,za/RC[2]))),math.acos(max(-1,min(1,zb/RC[2])));th=ta+(tb-ta)*t;z=math.cos(th)*RC[2];r=math.sin(th);g_=1+gon*ss((-z-.05)/.06)*max(0,math.cos(ph))
                v.append(B0(math.cos(ph)*RC[0]*r*g_,math.sin(ph)*RC[1]*r,z*(1.05 if z<0 and math.cos(ph)<0 else 1)))
        n=nz+1
        for i in range(len(phis)-1):
            for j in range(nz):f.append((i*n+j,i*n+j+1,(i+1)*n+j+1,(i+1)*n+j))
        o=mesh(v,f,'peinture',k);so=o.modifiers.new('t','SOLIDIFY');so.thickness=.012;so.offset=1
    tour=[-math.pi+2*math.pi*i/36 for i in range(37)];bord=lambda ph:.046-.160*ss((abs(ph)-(1.02 if not integral else 1.12))/.42)
    coque(lambda p:RC[2]*.9999,bord,tour,9)
    if integral:coque(lambda p:-.064-.0*abs(p),lambda p:-.126,[-1.42+2.84*i/18 for i in range(19)],4,.20)
    B=lambda x,y,z:tuple(Q@V((x,y,z)))
    if integral:
        N=16;L=6;v=[];f=[]
        for i in range(N+1):
            a=(i/N-.5)*2*1.42
            for j in range(L+1):
                z=-.074+.122*j/L;r=math.sqrt(max(0,1-(z/RC[2])**2));v.append(B(math.cos(a)*RC[0]*r*1.10,math.sin(a)*RC[1]*r*1.115,z))
        for i in range(N):
            for j in range(L):q=i*(L+1)+j;f.append((q,q+L+1,q+L+2,q+1))
        o=mesh(v,f,'vitre',(.05,.06,.075));o.modifiers.new('t','SOLIDIFY').thickness=.004
        for s in(-1,1):cyl(B(.012,s*.131,-.012),.020,.014,'mat',(.08,.08,.09),(Q.to_3x3()@M.Rotation(math.pi/2,3,'X')).to_euler(),12)
        o=box(B(.150,0,-.098),(.016,.07,.020),'mat',(.05,.05,.05));o.rotation_euler=Q.to_euler()
    else:
        o=ball(B(.118,0,.048),(.062,.092,.009),'mat',(.06,.06,.07),16,6);o.rotation_euler=Q.to_euler()
        for s in(-1,1):tube([B(.012,s*.118,-.085),B(.030,s*.082,-.128),B(.052,0,-.142)],.006,'mat',(.07,.07,.07),5,4)
    if bande:
        pt=[B(-math.cos(a)*RC[0]*1.125,0,math.sin(a)*RC[2]*1.125) for a in np.linspace(.0,2.55 if not integral else 2.7,16)];v=[];f=[];U=V(Q.to_3x3()@V((0,1,0)))
        for q in pt:v+=[tuple(V(q)+U*.016),tuple(V(q)-U*.016)]
        for i in range(15):f.append((i*2,i*2+1,i*2+3,i*2+2))
        mesh(v,f,'double',bande)
def deux(f):return {'L':f(1),'R':f(-1)}
def assis(av,sport=0,passager=0):
    if passager:av.pose((-.47,0,.955),-.10,(.10,.10,.06),.0,-.05,deux(lambda s:(-.17,s*.155,1.14)),deux(lambda s:(-.3,s*.8,-.5)),deux(lambda s:(-.40,s*.185,.475)),deux(lambda s:(.75,s*.20,.6)),mains_dir=deux(lambda s:(.72,-s*.62,-.1)),mains_trav=deux(lambda s:(0,0,1)),poing=(.35,.45,.3))
    elif sport:av.pose((-.27,0,.905),.40,(.22,.20,.12),-.30,-.50,deux(lambda s:(.272,s*.285,.955)),deux(lambda s:(-.3,s*.9,-.35)),deux(lambda s:(-.29,s*.175,.505)),deux(lambda s:(.7,s*.28,.5)),pied_dir=(1,0,-.35))
    else:av.pose((-.17,0,.925),-.02,(.10,.09,.06),-.05,-.08,deux(lambda s:(.222,s*.343,1.134)),deux(lambda s:(-.55,s*.75,-.55)),deux(lambda s:(-.165,s*.185,.395)),deux(lambda s:(.6,s*.32,.6)))
CQ={'p0':((.95,.66,.04),0,(.95,.95,.92)),'p1':((.93,.92,.90),0,(.85,.12,.30)),'p2':((.55,.09,.07),0,None),'p3':((.07,.07,.08),1,(.80,.10,.08)),'p4':((.10,.36,.52),0,(.92,.92,.9)),'p5':((.05,.17,.52),1,(.95,.95,.93)),
    'c0':((.70,.08,.08),0,None),'c1':((.45,.12,.42),0,None),'c2':((.10,.30,.62),0,None),'c3':((.92,.66,.08),0,None),'c4':((.88,.88,.85),0,None)}
def fin(n,av,**k):
    r=finish(n,dist=.35,ao=.55,angle=75,rays=20,**k);return r
def faire(c):
    k=c[:2]
    if k[0]=='m' and c!='mini':marche(int(k[1]));return
    if c=='mini':
        for n,kk,p in(('mini0','p0',0),('mini1','p3',0),('mini2','c2',0),('minip','c3',1)):
            av=Avatar(kk,.24);lib.reset();assis(av,0,p);av.poser(kk,1);casque(av,CQ[kk][0],0);fin(n,av)
        return
    av=Avatar(k,1 if k[0]=='p' else .62);av.texture(k,1024 if k[0]=='p' else 640)
    if k[0]=='p':
        for sp in(0,1):lib.reset();assis(av,sp);av.poser(k,1);casque(av,*CQ[k]);fin('pilote%s%s'%(k[1],'s' if sp else ''),av)
    else:
        lib.reset();assis(av,0,1);av.poser(k,1);casque(av,*CQ[k]);fin('passager'+k[1],av)
        lib.reset();h=av.b['Pelvis'][2];sg=int(k[1]);deb=dict(pel=0,dos=(.02,.02,.0),cou=.03,tete=.0,coudes={'L':(-.6,.5,-.2),'R':(.1,-1,-.3)},pieds=deux(lambda s:(.03 if s>0 else -.05,s*(.10+.01*sg),.102)),genoux=deux(lambda s:(1,s*.15,0)),pied_dir=(1,0,0),poing=(.12,.15,.1))
        dm=dict(mains_dir={'L':(.1,0,-1),'R':(.05,.05,1)},mains_trav={'L':(1,0,0),'R':(.1,1,0)})
        B_=av.pose((0,0,h-.01),mains={'L':(.03,.27,.86),'R':(.20,-.50,1.72)},**deb,**dm).copy();A_=av.pose((0,0,h-.01),mains={'L':(.03,.27,.86),'R':(.22,-.26,1.80)},**deb,**dm);av.poser(k)
        morph('pieton'+k[1],av,A_,B_)
def morph(nom,av,A_,B_,cle='salut'):
    ra=fin(nom,av);x=ra[0];Rz=np.array(M.Rotation(math.pi/2,3,'Z'));x.shape_key_add(name='Basis');key=x.shape_key_add(name=cle)
    from mathutils.kdtree import KDTree
    kd=KDTree(len(A_))
    for i,q in enumerate(A_):kd.insert(V(Rz@q),i)
    kd.balance()
    for i,p in enumerate(key.data):
        _,j,_=kd.find(x.data.vertices[i].co);p.co=V(Rz@B_[j])
    for o in bpy.data.objects:o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=MOD+nom+'.glb',use_selection=True,export_vertex_color='ACTIVE',export_materials='EXPORT',export_morph=True,export_morph_normal=False,export_animations=False)
def marche(i):
    av=Avatar('c%d'%i,.36);lib.reset();h=av.b['Pelvis'][2]
    def pas(g):   # g=1 : pied gauche devant
        P={'L':(.27*g,.085,.105 if g>0 else .165),'R':(-.27*g,-.085,.165 if g>0 else .105)};m={'L':(-.20*g+.03,.27,.90),'R':(.20*g+.03,-.27,.90)}
        return av.pose((0,0,h-.045),.02,(.03,.02,.0),.02,0,m,{'L':(-.8,.4,-.2),'R':(-.8,-.4,-.2)},P,deux(lambda s:(1,s*.08,.1)),pied_dir=(1,0,-.05),poing=(.35,.4,.3),mains_dir=deux(lambda s:(.15,0,-1)),mains_trav=deux(lambda s:(1,0,0))).copy()
    B_=pas(-1);A_=pas(1);av.poser('c%d'%i);morph('marche%d'%i,av,A_,B_,'pas')
for c in sys.argv[1:]:faire(c)
