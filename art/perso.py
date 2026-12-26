from lib import *
import lib
SK=(.36,.215,.145);SK2=(.45,.28,.19)
def fuse(parts,m,c,vox=.013,tris=900,sm=4):
    os=[]
    for p in parts:
        if not isinstance(p[0],list):o=ball(p[0],p[1],m,c,16,10)
        else:o=tube(p[0],p[1],m,c,12,4)
        os.append(o);lib.OBJ.remove(o)
    for o in bpy.data.objects:o.select_set(o in os)
    bpy.context.view_layer.objects.active=os[0];bpy.ops.object.join();o=bpy.context.object
    r=o.modifiers.new('r','REMESH');r.mode='VOXEL';r.voxel_size=vox;s=o.modifiers.new('s','SMOOTH');s.iterations=sm;s.factor=.6
    dg=bpy.context.evaluated_depsgraph_get();n=sum(len(p.vertices)-2 for p in o.evaluated_get(dg).to_mesh().polygons);o.evaluated_get(dg).to_mesh_clear()
    d=o.modifiers.new('d','DECIMATE');d.ratio=min(1,tris/max(n,1));return reg(o,m,c)
def mid(a,b,off):return tuple((V(a)+V(b))/2+V(off))
def corps(hip,chest,neck,head,sh,el,ha,kn,ft,shirt,pant,shoe,skin=SK,long=True,gilet=None,fem=False,casque=None,visage=0,cheveux=True,jupe=None,bras=(1,-1)):
    hip,chest,neck,head=map(V,(hip,chest,neck,head));side=lambda t,s:V((t[0],t[1]*s,t[2]))
    fw=V((1,0,0));tor=[]
    up=(neck-hip).normalized();bw=.105
    tor+=[([hip+V((0,-.07,.02)),hip+V((0,.07,.02))],.115),([hip,hip.lerp(chest,.5),chest],[.125,.122,.135])]
    for y in(-.055,0,.055):tor.append(([hip+V((0,y,0)),hip.lerp(chest,.5)+V((0,y*1.1,0)),chest+V((0,y*1.5,.02)),neck+V((0,y*.6,-.05))],[.12,.115,.125,.07]))
    if fem:tor+=[(chest+V((.075,s*.05,-.05)),(.07,.075,.065)) for s in(-1,0,1)]
    tor.append(([neck-up*.07,neck+up*.015],[.085,.066]))
    for s in(-1,1):
        S=side(sh,s);E_=side(el,s) if not isinstance(el,dict) else V(el[s]);tor.append(([chest+V((0,s*.08,.07)),S],[.085,.072]))
        end=E_.lerp(side(ha,s) if not isinstance(ha,dict) else V(ha[s]),.88) if long else S.lerp(E_,.62)
        if s in bras:tor.append(([S,E_,end] if long else [S,end],[.068,.052,.042] if long else [.070,.062]))
    fuse(tor,'tissu',shirt,.014,1100)
    peau=[([neck-up*.05,head-up*.06],[.055,.05]),(head,(.088,.074,.105)),(head+V((.022,0,-.055)),(.066,.055,.055))]
    if visage:peau+=[(head+V((.090,0,-.018)),(.018,.017,.024))]+[(head+V((0,s*.075,-.015)),(.018,.012,.028)) for s in(-1,1)]
    fuse(peau,'peau',skin,.010,600,3)
    for s in(-1,1):
        E_=side(el,s) if not isinstance(el,dict) else V(el[s]);H=side(ha,s) if not isinstance(ha,dict) else V(ha[s]);S=side(sh,s)
        if s not in bras:continue
        p=[(H,(.045,.038,.032)),([E_.lerp(H,.7),H],[.032,.028])]
        if not long:p+=[([S.lerp(E_,.5),E_,H],[.05,.042,.029])]
        fuse(p,'peau',skin,.010,260,3)
    if visage:
        for s in(-1,1):ball(head+V((.076,s*.030,.012)),(.012,.015,.010),'mat',(.95,.93,.9),8,6);ball(head+V((.086,s*.031,.012)),(.005,.007,.007),'mat',(.04,.03,.02),6,4);tube([head+V((.084,s*.014,.036)),head+V((.078,s*.050,.036))],.005,'mat',(.04,.03,.02),4)
        ball(head+V((.078,0,-.060)),(.014,.026,.010),'mat',tuple(v*.62+.08 for v in skin),8,6)
    if cheveux:fuse([(head+V((-.018,0,.035)),(.088,.080,.086))]+([(head+V((-.085,0,.03)),.06),(head+V((-.03,0,.115)),.05)] if fem else []),'tissu',(.055,.045,.04),.011,300,2)
    if jupe:fuse([([hip+V((0,0,.02)),hip+V((0,0,-.35)),V((hip.x,0,.22))],[.15,.19,.21])],'tissu',jupe,.018,350)
    pants=[([hip+V((0,-.06,0)),hip+V((0,.06,0))],.12)]
    for s in(-1,1):
        K=side(kn,s);F=side(ft,s);HH=hip+V((0,s*.085,-.02));an=F+V((-.05,0,.07))
        if not jupe:pants.append(([HH,K,an.lerp(K,.05)],[.098,.068,.056]))
        else:fuse([([K,an],[.055,.036])],'peau',skin,.012,200)
        fuse([([F+V((-.07,0,.018)),F+V((.05,0,.012)),F+V((.13,0,.0))],[.040,.042,.034]),([F+V((-.055,0,.02)),an+V((0,0,.02))],[.042,.040])],'tissu',shoe,.011,220,2)
    if not jupe:fuse(pants,'tissu',pant,.015,900)
    if gilet:
        g=[]
        for y in(-.055,0,.055):g.append(([hip.lerp(chest,.18)+V((0,y,0)),hip.lerp(chest,.55)+V((0,y*1.15,0)),chest+V((0,y*1.6,.03)),neck+V((0,y*1.2,-.055))],[.134,.134,.146,.085]))
        fuse(g,'tissu',gilet,.015,800)
        d=(chest-hip).normalized();n=V((-d.z,0,d.x))
        for t in(.42,.86):
            c=hip.lerp(chest,t)
            R_=.166 if t>.6 else .150;W_=.222 if t>.6 else .194;P_=[c+V((0,0,0))+n*(R_*math.copysign(abs(math.cos(a))**.7,math.cos(a)))+V((0,W_*math.copysign(abs(math.sin(a))**.8,math.sin(a)),0)) for a in[2*math.pi*k/20 for k in range(21)]]
            v=[];f=[]
            for q in P_:v+=[tuple(q-d*.022),tuple(q+d*.022)]
            for i in range(20):f.append((i*2,i*2+1,i*2+3,i*2+2))
            mesh(v,f,'reflet',(.93,.93,.88))
    if casque:
        h=head+V((-.005,0,.022));fuse([(h,(.135,.120,.132)),(h+V((-.015,0,-.045)),(.125,.115,.10))],'peinture',casque,.013,700,3)
        ball(h+V((.046,0,-.014)),(.113,.112,.060),'vitre',(.06,.07,.08),16,10)

DROIT=dict(hip=(-.13,0,.93),chest=(-.03,0,1.27),neck=(.03,0,1.42),head=(.08,0,1.565),sh=(-.005,.185,1.35),el=(.10,.34,1.15),ha=(.305,.335,1.095),kn=(.17,.20,.73),ft=(-.06,.215,.33))
SPORT=dict(hip=(-.24,0,.93),chest=(.01,0,1.17),neck=(.115,0,1.29),head=(.19,0,1.405),sh=(.055,.185,1.225),el=(.15,.33,1.01),ha=(.355,.275,.915),kn=(.12,.225,.74),ft=(-.20,.215,.45))
def casque_ouvert(h,k):
    h=V(h)+V((-.012,0,.030));o=ball(h,(.132,.120,.128),'peinture',k,20,14)
    import bmesh
    b=bmesh.new();b.from_mesh(o.data);bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=(.045/.132 if 0 else .05,0,-.01),plane_no=(.80,0,-.60),clear_outer=True);b.to_mesh(o.data);b.free()
    so=o.modifiers.new('t','SOLIDIFY');so.thickness=.014;ball(h+V((.112,0,.066)),(.055,.095,.012),'mat',(.06,.06,.07),12,6)
    for s in(-1,1):tube([h+V((.02,s*.108,-.07)),h+V((.045,s*.07,-.145)),h+V((.055,0,-.160))],.007,'mat',(.08,.08,.08),4,3)
def lunettes(h):
    h=V(h)
    for s in(-1,1):ball(h+V((.090,s*.034,.012)),(.008,.027,.020),'vitre',(.05,.05,.06),10,6);tube([h+V((.088,s*.058,.016)),h+V((.0,s*.082,.012))],.004,'mat',(.05,.05,.05),4)
    tube([h+V((.095,-.010,.016)),h+V((.095,.010,.016))],.004,'mat',(.05,.05,.05),4)
def barbe(h,k):fuse([(V(h)+V((.042,0,-.082)),(.052,.056,.040)),(V(h)+V((.02,.052,-.05)),(.03,.018,.045)),(V(h)+V((.02,-.052,-.05)),(.03,.018,.045))],'tissu',k,.010,260,2)
JEAN=(.17,.23,.36);NR=(.10,.10,.11)
def pilotes(i,pn):
    P=dict(SPORT if pn else DROIT);lib.reset();hd=P['head'];c=lambda *a,**k:corps(P['hip'],P['chest'],P['neck'],hd,P['sh'],P['el'],P['ha'],P['kn'],P['ft'],*a,**k)
    if i==0:c((.16,.22,.42),(.17,.20,.30),NR,SK,gilet=(1,.42,.03),visage=1,cheveux=False);casque_ouvert(hd,(.95,.70,.05))
    if i==1:c((.72,.14,.38),(.12,.13,.17),(.9,.9,.88),SK2,fem=True,visage=1,cheveux=False);casque_ouvert(hd,(.95,.93,.90));fuse([([V(hd)+V((-.09,0,-.04)),V(hd)+V((-.15,0,-.16)),V(hd)+V((-.16,0,-.30))],[.045,.040,.018])],'tissu',(.05,.04,.035),.011,260,2)
    if i==2:c((.10,.42,.32),(.42,.36,.27),(.25,.14,.08),SK,long=False,visage=1,cheveux=False);casque_ouvert(hd,(.55,.10,.08));lunettes(hd);barbe(hd,(.62,.60,.58))
    if i==3:c((.70,.10,.09),JEAN,(.92,.92,.90),SK2,casque=(.09,.09,.10),cheveux=False);b=V(P['chest']);u=(V(P['neck'])-V(P['hip'])).normalized();n=V((-u.z,0,u.x));q=b+n*.20;o=box(q,(.14,.28,.38),'tissu',(.15,.16,.18),(0,math.atan2(u.x,u.z),0),.045,2)
    if i==4:c((.10,.095,.10),(.13,.13,.14),(.30,.18,.12),SK,fem=True,visage=1,cheveux=False);casque_ouvert(hd,(.12,.42,.62));lunettes(hd)
    if i==5:c((.90,.90,.92),(.90,.90,.92),NR,SK,gilet=(.08,.22,.62),casque=(.08,.22,.62),cheveux=False)
    finish('pilote%d%s'%(i,'s' if pn else ''),dist=.4,ao=.5)
def cartable(p,k):box(p,(.13,.26,.34),'tissu',k,(0,-.1,0),.045,2)
G=[ # chemise, bas, peau, femme, casque, jupe, sac
 ((.92,.90,.85),(.20,.24,.34),SK2,0,(.75,.08,.08),None,(.70,.12,.10)),((.90,.38,.10),(.10,.12,.22),SK,1,(.12,.35,.70),(.10,.28,.55),None),((.10,.45,.40),(.35,.30,.22),SK,0,(.93,.92,.88),None,None),
 ((.35,.55,.78),(.09,.13,.28),SK,0,(.95,.70,.08),None,(.12,.14,.30)),((.55,.16,.42),(.12,.10,.14),SK2,1,(.55,.12,.35),(.85,.60,.12),None)]
def client(i):
    sh,pa,sk,fem,cq,ju,sac=G[i];fem=bool(fem);lib.reset()
    corps((-.50,0,.97),(-.45,0,1.31),(-.43,0,1.46),(-.40,.0,1.60),(-.455,.17 if fem else .185,1.39),(-.33,.29,1.22),(-.13,.165,1.13),(-.17,.25,.80),(-.33,.235,.44),sh,pa,NR,sk,long=not fem,fem=fem,visage=1,cheveux=False);casque_ouvert((-.40,0,1.60),cq)
    if sac:cartable((-.655,0,1.24),sac)
    finish('passager%d'%i,dist=.4,ao=.5);lib.reset()
    corps((0,0,.92),(.0,0,1.27),(-.01,0,1.42),(.015,0,1.57),(0,.165 if fem else .19,1.365),{1:(-.02,.27,1.12),-1:(-.02,-.27,1.12)},{1:(.06,.27,.89),-1:(.06,-.27,.89)},(.02,.095,.50),(.03,.105,.045),sh,pa,(.14,.12,.11),sk,long=False,fem=fem,visage=1,jupe=ju,bras=(1,))
    if sac:cartable((-.17,0,1.18),sac)
    if i==4:fuse([((-.0,0,1.665),(.105,.10,.055)),((-.05,.05,1.70),.05),((-.06,-.04,1.70),.045)],'tissu',(.92,.62,.12),.012,260,3)
    grp('bras');S=V((0,-.165 if fem else -.19,1.365));E_=S+V((.05,-.12,.22));H=E_+V((.03,.03,.25))
    fuse([([S+V((0,.02,0)),S.lerp(E_,.62)],[.070,.062])],'tissu',sh,.014,200);fuse([([S.lerp(E_,.5),E_,H],[.05,.042,.029]),(H+V((0,0,.05)),(.022,.040,.052))],'peau',sk,.010,300,3)
    finish('pieton%d'%i,{'bras':S},dist=.4,ao=.5)
import sys
for a in sys.argv[1:]:
    if a[0]=='p':pilotes(int(a[1]),int(a[2]))
    else:client(int(a[1]))
