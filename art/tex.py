import numpy as np, cv2, cairocffi as C, math, random
O='/home/claude/benskin/jeu/tex/'
rng=np.random.default_rng(7); random.seed(7)
def noise(h,w,cells,oct=5,p=.55,seed=0):
    r=np.random.default_rng(seed);o=np.zeros((h,w),np.float32);a=1;s=0
    for k in range(oct):
        cy=max(1,int(cells*2**k*h/w));cx=int(cells*2**k)
        if cx>w//2:break
        g=r.random((cy,cx),np.float32);g=np.pad(g,2,'wrap')
        big=cv2.resize(g,((cx+4)*w//cx,(cy+4)*h//cy),interpolation=cv2.INTER_CUBIC)
        o+=a*big[2*h//cy:2*h//cy+h,2*w//cx:2*w//cx+w];s+=a;a*=p
    o/=s;return np.clip((o-o.min())/(o.max()-o.min()),0,1)
def ss(x,a,b):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t):return a*(1-t[...,None])+b*t[...,None]
def col(*c):return np.array(c,np.float32)
def save(n,im,q=None):
    im=np.clip(im*255 if im.dtype!=np.uint8 else im,0,255).astype(np.uint8)
    cv2.imwrite(O+n,cv2.cvtColor(im,cv2.COLOR_RGBA2BGRA if im.shape[2]==4 else cv2.COLOR_RGB2BGR))
def normal(n,h,s):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*s;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*s
    v=np.dstack([-dx,dy,np.ones_like(h)]);v/=np.linalg.norm(v,axis=2,keepdims=True);save(n,(v*.5+.5).astype(np.float32))
# ---- route 11 m x 22 m
W,H=1024,2048
g=rng.random((H,W),np.float32);g2=cv2.GaussianBlur(g,(0,0),1.1);g2=(g2-g2.mean())/g2.std()
n=noise(H,W,3,6,.6,1);n2=noise(H,W,6,6,.6,2);dn=noise(H,W,10,5,.6,3)
im=mix(col(.235,.225,.215),col(.36,.335,.31),n)*(1+.055*g2)[...,None]
x=np.linspace(0,11,W)[None];y=np.linspace(0,22,H)[:,None]
for c in(1.6+.0,):pass
for l in range(3):                       # traces de roulement
    cx=5.5+(l-1)*2.7
    for d in(-.75,.75): im*=(1-.15*np.exp(-((x-cx-d)/.28)**2)*(.6+.4*n))[...,None]
    im*=(1-.16*np.exp(-((x-cx)/.22)**2)*ss(n2,.3,.7))[...,None]
def cracks(th,seed,w=1.6):
    r=np.random.default_rng(seed);m=np.zeros((H,W),np.uint8)
    for _ in range(th):
        px,py=r.random()*W,r.random()*H;a=r.random()*6.28
        for _ in range(r.integers(20,90)):
            a+=r.normal(0,.45);qx,qy=px+9*math.cos(a),py+9*math.sin(a)
            cv2.line(m,(int(px*8),int(py*8)),(int(qx*8),int(qy*8)),255,1 if r.random()<.7 else 2,cv2.LINE_AA,3);px,py=qx,qy
    return m.astype(np.float32)/255
ck=cracks(34,5);im*=(1-.62*ck)[...,None]
for (px,py,pw,ph,s) in[(170,300,190,260,.72),(620,1180,230,170,.66),(420,1650,150,240,.78),(700,520,130,150,.7)]:   # rustines
    m=np.zeros((H,W),np.float32);cv2.rectangle(m,(px,py),(px+pw,py+ph),1,-1);m=cv2.GaussianBlur(m,(0,0),5)+.35*(n2-.5);m=ss(m,.45,.6);im=mix(im,im*0+col(.15,.145,.14)*(1+.12*g2)[...,None],m*s)
wear=ss(noise(H,W,14,5,.7,9),.36,.56)
for lx in(4.15,6.85):
    ln=(np.abs(x-lx)<.075)*(((y%5.5)<2.9) if lx>5 else (y>-1));im=mix(im,im*0+col(.80,.78,.72),(ln*wear*.9).astype(np.float32))
for lx in(1.35,9.65): im=mix(im,im*0+col(.78,.76,.70),((np.abs(x-lx)<.07)*wear*.75*np.ones_like(y)).astype(np.float32))
lat=mix(col(.40,.24,.15),col(.56,.37,.25),dn)*(1+.09*g2)[...,None]
edge=np.maximum(ss(1.25-x+(dn-.5)*1.7,-.1,.9),ss(x-9.75+(noise(H,W,10,5,.6,4)-.5)*1.7,-.1,.9));im=mix(im,lat,edge)
im=mix(im,lat,.26*ss(n2,.45,.85));save('route.jpg',im)
q=cv2.resize(im[:,300:724],(1024,1024),interpolation=cv2.INTER_AREA)*0+cv2.resize(mix(col(.235,.225,.215),col(.36,.335,.31),n)*(1+.055*g2)[...,None],(1024,1024));k_=cv2.resize(ck,(1024,1024));q*=(1-.5*k_)[...,None];q=mix(q,cv2.resize(lat,(1024,1024)),.35*ss(noise(1024,1024,5,6,.6,91),.5,.85))
X,Y=np.meshgrid(np.linspace(-10,10,1024),np.linspace(-10,10,1024));wr=ss(noise(1024,1024,14,5,.7,92),.32,.5)
for a_,b_ in((X,Y),(Y,X)):
    for sg in(-1,1):
        z_=(np.abs(sg*b_-8.6)<1.0)*(np.abs(a_)<4.4)*((a_%1.0)<.52);q=mix(q,q*0+col(.80,.78,.72),(z_*wr*.9).astype(np.float32))
co=np.hypot(10-np.abs(X),10-np.abs(Y))<4.6+.06*(noise(1024,1024,30,3,.6,94)-.5);be=mix(col(.50,.46,.41),col(.62,.52,.44),noise(1024,1024,10,5,.6,93))*(1-.3*((X%1.5<.05)|(Y%1.5<.05)))[...,None];q=mix(q,be.astype(np.float32),co.astype(np.float32));save('croix.jpg',q)
normal('route_n.png',cv2.resize(cv2.GaussianBlur(g,(0,0),1.6)*2.2-ck*.6+n*.8,(512,1024),interpolation=cv2.INTER_AREA),1.5)
# ---- laterite / mur / tole / beton
N=1024;g=rng.random((N,N),np.float32);g2=cv2.GaussianBlur(g,(0,0),1.3);g2=(g2-g2.mean())/g2.std()
a,b=noise(N,N,3,6,.6,21),noise(N,N,9,5,.6,22)
im=mix(col(.42,.26,.17),col(.62,.44,.32),a)*(1+.09*g2)[...,None];im=mix(im,col(.36,.17,.09)[None,None]*np.ones((N,N,1)),.5*ss(b,.6,.8))
for _ in range(240):
    px,py,r=random.randrange(N),random.randrange(N),random.uniform(1.5,6);c=random.uniform(.35,.75)
    im=im.astype(np.float32).copy();cv2.circle(im,(px,py+1),int(r),(.22,.10,.05),-1,cv2.LINE_AA);cv2.circle(im,(px,py),int(r),(c,c*.72,c*.55),-1,cv2.LINE_AA)
save('terre.jpg',im)
a,b=noise(N,N,3,6,.6,31),noise(N,N,12,5,.65,32)
im=np.ones((N,N,3),np.float32)*.93*(.90+.10*a+.018*g2)[...,None];im=mix(im,im*0+col(.60,.55,.48),.55*ss(b,.62,.82)*ss(a,.3,.8))
st=noise(N,N,40,2,.5,33)[:1].repeat(N,0);yy=np.linspace(0,1,N)[:,None];im=mix(im,im*col(.60,.54,.47),.5*ss(st,.55,.9)*(1-yy)**1.5)
im=mix(im,im*0+col(.62,.34,.21),.75*ss(yy+(a-.5)*.35,.72,1.05));save('mur.jpg',im);normal('mur_n.png',cv2.GaussianBlur(g,(0,0),1.6)*1.3+b*.8,2)
xx=np.linspace(0,1,N)[None];w=.5+.5*np.sin(xx*2*math.pi*8)
im=np.ones((N,N,3),np.float32)*(.52+.40*w*np.ones((N,1)))[...,None]*(.9+.1*a)[...,None];r=ss(noise(N,N,4,6,.68,41),.50,.70);im=mix(im,mix(col(.30,.12,.05),col(.55,.27,.12),b)*(.6+.5*w*np.ones((N,1)))[...,None],r*.85);save('tole.jpg',im)
im=mix(col(.50,.48,.45),col(.68,.65,.60),a)*(1+.05*g2)[...,None];im=mix(im,im*0+col(.45,.26,.16),.6*ss(b,.55,.8));save('beton.jpg',im)
# ---- cairo
def surf(w,h):s=C.ImageSurface(C.FORMAT_ARGB32,w,h);return s,C.Context(s)
def arr(s):
    a=np.frombuffer(s.get_data(),np.uint8).reshape(s.get_height(),s.get_width(),4).astype(np.float32)/255;al=a[...,3:4];rgb=np.where(al>0,a[...,2::-1]/np.maximum(al,1e-4),0);return np.dstack([rgb,al])
def R(c,x,y,w,h,k,al=1):c.set_source_rgba(*k,al);c.rectangle(x,y,w,h);c.fill()
def rr(c,x,y,w,h,r):
    c.new_sub_path();c.arc(x+w-r,y+r,r,-math.pi/2,0);c.arc(x+w-r,y+h-r,r,0,math.pi/2);c.arc(x+r,y+h-r,r,math.pi/2,math.pi);c.arc(x+r,y+r,r,math.pi,1.5*math.pi);c.close_path()
def T(c,t,cx,cy,size,k,font='Oswald',maxw=None,al=1):
    c.select_font_face(font,C.FONT_SLANT_NORMAL,C.FONT_WEIGHT_BOLD if font=='Oswald' else C.FONT_WEIGHT_NORMAL);c.set_font_size(size);e=c.text_extents(t)
    if maxw and e[2]>maxw:size*=maxw/e[2];c.set_font_size(size);e=c.text_extents(t)
    c.set_source_rgba(*k,al);c.move_to(cx-e[2]/2-e[0],cy-e[3]/2-e[1]);c.show_text(t)
s,c=surf(2048,2048);c.scale(2,2);Z=256
def cell(i):c.restore() if cell.on else None;c.save();cell.on=1;c.translate(i%4*Z,i//4*Z);c.rectangle(0,0,Z,Z);c.clip()
cell.on=0
def shade(x,y,w,h,a=.55):
    p=C.LinearGradient(0,y,0,y+h);p.add_color_stop_rgba(0,0,0,0,a);p.add_color_stop_rgba(.45,0,0,0,0);c.set_source(p);c.rectangle(x,y,w,h);c.fill()
def louvre(fr):
    R(c,0,0,Z,Z,fr);R(c,16,16,224,224,(.05,.07,.08))
    for x0 in(20,132):
        for k in range(10):
            p=C.LinearGradient(0,22+k*22,0,42+k*22);p.add_color_stop_rgb(0,.45,.55,.58);p.add_color_stop_rgb(1,.12,.17,.19);c.set_source(p);c.rectangle(x0,22+k*22,104,17);c.fill()
    for k in range(9):R(c,24+k*26,12,3,232,(.13,.13,.13))
    for k in(80,170):R(c,12,k,232,4,(.13,.13,.13))
cell(0);louvre((.82,.80,.75));shade(16,16,224,224)
cell(1);R(c,0,0,Z,Z,(.09,.27,.42))
for x0 in(12,134):
    R(c,x0,12,110,232,(.13,.38,.55))
    for k in range(17):R(c,x0+10,22+k*13,90,4,(.05,.17,.27));R(c,x0+10,26+k*13,90,2,(.30,.55,.70))
def door(k1,k2):
    R(c,0,0,Z,Z,k2);R(c,14,10,228,246,k1)
    for x0 in(28,136):
        for y0,h0 in((26,90),(132,104)):R(c,x0,y0,92,h0,k2);R(c,x0+5,y0+5,87,h0-5,[min(1,q*1.12)for q in k1])
    c.set_source_rgb(.75,.65,.3);c.arc(126,130,6,0,7);c.fill()
cell(2);door((.10,.34,.24),(.05,.20,.14));cell(3);door((.38,.21,.11),(.22,.11,.05))
cell(4)
for k in range(26):
    p=C.LinearGradient(0,k*10,0,k*10+10);p.add_color_stop_rgb(0,.62,.64,.66);p.add_color_stop_rgb(1,.34,.36,.38);c.set_source(p);c.rectangle(0,k*10,Z,10);c.fill()
def shelves(f):
    R(c,0,0,Z,Z,(.16,.12,.09))
    for r in range(4):
        y=8+r*62
        x=6
        while x<246:x+=f(x,y,54)
        R(c,0,y+54,Z,6,(.42,.28,.16))
    shade(0,0,Z,Z,.75)
pal=[(.85,.16,.10),(.95,.72,.10),(.10,.45,.25),(.10,.30,.62),(.90,.88,.82),(.85,.40,.10),(.45,.12,.35)]
def bott(x,y,h):
    k=random.choice(pal);w=random.choice([13,16,20]);hh=random.randint(28,50);rr(c,x,y+h-hh,w,hh,4);c.set_source_rgb(*k);c.fill();R(c,x+1,y+h-hh*.6,w-2,hh*.28,random.choice(pal));R(c,x+3,y+h-hh+3,2,hh-8,(1,1,1),.35);return w+2
cell(5);shelves(bott)
def wax(x0,y0,w,h,k,m):
    R(c,x0,y0,w,h,k[0]);c.save();c.rectangle(x0,y0,w,h);c.clip();q=32
    for i in range(int(w/q)+2):
        for j in range(int(h/q)+2):
            cx,cy=x0+i*q+(j%2)*q/2,y0+j*q
            if m==0:
                for rad,kk in((14,k[1]),(9,k[2]),(4,k[0])):c.set_source_rgb(*kk);c.arc(cx,cy,rad,0,7);c.fill()
            else:
                c.set_source_rgb(*k[1]);c.move_to(cx,cy-15);c.line_to(cx+13,cy);c.line_to(cx,cy+15);c.line_to(cx-13,cy);c.fill();c.set_source_rgb(*k[2]);c.arc(cx,cy,5,0,7);c.fill()
    c.restore()
K=[((.08,.20,.50),(.95,.70,.10),(.85,.15,.10)),((.75,.14,.10),(.98,.85,.30),(.08,.30,.20)),((.10,.42,.30),(.95,.90,.75),(.90,.40,.08)),((.95,.62,.10),(.30,.08,.30),(.95,.90,.80))]
cell(6);R(c,0,0,Z,Z,(.13,.10,.09))
for i in range(5):wax(6+i*50,14,44,random.randint(140,215),K[i%4],i%2)
shade(0,0,Z,Z,.6)
cell(7);R(c,0,0,Z,Z,(.18,.16,.15))
for r in range(4):
    for i in range(6):rr(c,10+i*41,10+r*60,30,48,4);c.set_source_rgb(.06,.06,.07);c.fill();R(c,13+i*41,15+r*60,24,37,random.choice([(.2,.5,.8),(.8,.3,.4),(.3,.7,.5),(.9,.7,.3)]))
shade(0,0,Z,Z,.5)
cell(8);R(c,0,0,Z,Z,(.07,.06,.055));R(c,150,60,70,196,(.16,.11,.08));shade(0,0,Z,Z)
cell(9)
for r in range(4):
    for i in range(3):
        k=random.choice([(.80,.12,.08),(.10,.25,.60),(.85,.55,.05),(.10,.40,.20)]);x0,y0=i*85+1,r*64+1;R(c,x0,y0,83,62,k)
        for q in range(4):R(c,x0+7+q*18,y0+20,12,26,[v*.35 for v in k])
        R(c,x0,y0,83,5,[min(1,v*1.35+.06) for v in k])
cell(10);R(c,0,0,Z,Z,(.30,.16,.07))
for i in range(420):
    x0=random.uniform(0,Z);y0=random.uniform(0,Z);k=[(.95,.50,.08),(.92,.72,.15),(.80,.12,.08),(.35,.55,.12)][int(x0//64)];rad=random.uniform(9,14)
    p=C.RadialGradient(x0-4,y0-4,1,x0,y0,rad);p.add_color_stop_rgb(0,*[min(1,v*1.25+.12) for v in k]);p.add_color_stop_rgb(1,*[v*.55 for v in k]);c.set_source(p);c.arc(x0,y0,rad,0,7);c.fill()
cell(11);wax(0,0,Z,Z,K[0],0);cell(12);wax(0,0,Z,Z,K[1],1)
cell(13);wax(0,0,Z,Z,K[3],0)
cell(14)
for i in range(7):
    k=random.uniform(.8,1.15);R(c,i*37,0,36,Z,(.42*k,.28*k,.17*k))
    for q in range(14):R(c,i*37+random.uniform(2,33),0,1,Z,(.2,.12,.07),.35)
cell(15);R(c,0,0,Z,Z,(.70,.66,.58))
for i in range(4):
    for j in range(4):
        R(c,i*64+8,j*64+8,48,48,(.08,.07,.06));c.set_source_rgb(.70,.66,.58);c.set_line_width(9);c.move_to(i*64+8,j*64+8);c.line_to(i*64+56,j*64+56);c.move_to(i*64+56,j*64+8);c.line_to(i*64+8,j*64+56);c.stroke()
c.restore();f=arr(s)[...,:3];d=noise(2048,2048,8,7,.6,51);f=f*(1-.28*ss(d,.5,.85))[...,None];save('facade.jpg',f)
# enseignes 2x8 (512x128)
s,c=surf(2048,2048);c.scale(2,2)
E=[('CHEZ MAMA ROSE','Poisson braisé • Bâton de manioc',(.80,.10,.07),(1,.93,.70)),('CALL BOX','Crédit • Transfert • Photocopie',(.98,.78,.05),(.10,.10,.12)),('QUINCAILLERIE DU WOURI','Fer • Ciment • Peinture',(.08,.24,.52),(1,1,1)),('LA GRÂCE COIFFURE','Tresses • Mèches • Barbier',(.60,.10,.38),(1,.90,.95)),('BAR LE NGONDO','Boissons fraîches • Ndolé',(.07,.35,.20),(1,.86,.25)),('PHARMACIE DU PORT','Ouvert jour et nuit',(.96,.97,.95),(.02,.48,.25)),('PRESSING EXPRESS','Lavage • Repassage',(.10,.55,.72),(1,1,1)),('BOULANGERIE SAWA','Pain chaud • Beignets',(.93,.55,.10),(.28,.10,.04)),('VULCANISATEUR','Pneus • Gonflage • 24h/24',(.93,.92,.87),(.75,.08,.06)),('ALIMENTATION 2000','Tout à petit prix',(.88,.12,.10),(1,1,1)),('CYBER AKWA','Internet • Impression • Jeux',(.09,.10,.18),(.30,.85,.95)),('COUTURE BELLE ÉTOILE','Wax • Kaba • Costumes',(.98,.90,.72),(.45,.10,.30))]
for i,(a,b,k,t) in enumerate(E):
    x0,y0=i%2*512,i//2*128;c.save();c.translate(x0,y0);c.rectangle(0,0,512,128);c.clip();p=C.LinearGradient(0,0,0,128);p.add_color_stop_rgb(0,*[min(1,v*1.12) for v in k]);p.add_color_stop_rgb(1,*[v*.85 for v in k]);c.set_source(p);c.paint()
    c.set_source_rgba(*t,.9);c.set_line_width(4);c.rectangle(8,8,496,112);c.stroke();T(c,a,256,50,56,t,['Oswald','Bangers','Barlow Condensed ExtraBold'][i%3],460);T(c,b,256,100,27,t,'Barlow Condensed SemiBold',450);c.restore()
for i,(a,b,d,k,t) in enumerate([('CASQUE MIS,','CLIENT ASSIS !','Roule bien, arrive bien.',(.95,.62,.05),(.12,.08,.05)),('DOUALA','ÇA BOUGE !','La ville qui ne dort jamais',(.05,.36,.42),(1,.93,.75))]):
    c.save();c.translate(i*512,768);c.rectangle(0,0,512,256);c.clip();R(c,0,0,512,256,k)
    c.set_source_rgba(1,1,1,.13)
    for q in range(12):
        c.move_to(420,230);c.arc(420,230,600,q*math.pi/6,q*math.pi/6+.26);c.fill()
    T(c,a,256,58,74,t,'Bangers',440);T(c,b,256,138,82,t,'Bangers',460);T(c,d,256,214,32,t,'Barlow Condensed SemiBold',430);c.restore()
f=arr(s)[...,:3];d=noise(2048,2048,6,7,.62,61);save('enseignes.jpg',f*(1-.30*ss(d,.55,.9))[...,None])
# palme + feuillage alpha
s,c=surf(512,512)
c.set_line_width(7);c.set_source_rgb(.42,.45,.16);c.move_to(256,508);c.line_to(256,14);c.stroke()
for k in range(50):
    t=k/49;y=490-t*468;L=(math.sin(math.pi*(t*.86+.10))**.6)*235
    for sg in(-1,1):
        q=random.uniform(.72,1.15);c.set_source_rgb(.15*q+.05*t,.33*q,.08*q);dr=random.uniform(26,48)
        c.move_to(256,y+5);c.curve_to(256+sg*L*.4,y-26,256+sg*L*.8,y-14,256+sg*L,y+dr);c.curve_to(256+sg*L*.75,y+2,256+sg*L*.4,y-8,256,y-6);c.fill()
save('palme.png',arr(s))
s,c=surf(512,512)
for i in range(1500):
    a=random.uniform(0,6.28);r=232*random.random()**.5*(.93+.07*math.sin(a*7+1));x0,y0=256+r*math.cos(a),256+r*math.sin(a);q=random.uniform(.45,1.2)*(1.18-(y0/512)*.5)
    c.save();c.translate(x0,y0);c.rotate(random.uniform(0,6.28));c.set_source_rgb(.17*q,.33*q,.09*q);c.move_to(-15,0);c.curve_to(-5,-9,8,-8,16,0);c.curve_to(8,8,-5,9,-15,0);c.fill();c.restore()
save('feuilles.png',arr(s))
# grain fin de la chaussee (1,3 m)
N=512;gg=np.zeros((N,N),np.float32)+.42;rg=np.random.default_rng(5)
for _ in range(9000):
    px,py=rg.integers(0,N,2);r=int(rg.integers(1,5));v=float(rg.uniform(.25,.78))
    for ox in(-N,0,N):
        for oy in(-N,0,N):
            if -6<px+ox<N+6 and -6<py+oy<N+6:cv2.ellipse(gg,(int(px+ox),int(py+oy)),(r,max(1,r-1)),float(rg.uniform(0,180)),0,360,v,-1,cv2.LINE_AA)
gg=gg*.8+.2*rng.random((N,N),np.float32);gg=gg/gg.mean()*.5;save('grain.png',np.dstack([np.clip(gg,0,1)]*3))
# nids-de-poule : 2 formes, couleur+alpha, profondeur+normale
N=512;AL=[];HT=[]
for sd in(0,1):
    yy,xx=np.mgrid[0:N,0:N].astype(np.float32)/N*2-1;f1=noise(N,N,4,5,.55,700+sd);f2=noise(N,N,14,5,.6,710+sd);f3=noise(N,N,60,3,.6,720+sd)
    ang=np.arctan2(yy,xx);dd=np.hypot(xx*(1.06+.12*np.cos(2*ang+sd)),yy)+(f1-.5)*.52+(f2-.5)*.16
    bord=1-ss(dd,.60,.635); marche=1-ss(dd+(f2-.5)*.2,.44,.49); fond_=1-ss(dd,.05,.55)
    h=np.clip(.34*bord+.30*marche+.34*fond_+(f3-.5)*.10*bord+(f2-.5)*.14*bord,0,1)
    asp=mix(col(.17,.16,.15),col(.34,.32,.30),f3);cass=mix(col(.11,.10,.095),col(.30,.27,.24),f3);boue=mix(col(.17,.09,.05),col(.40,.23,.14),np.clip(f2*.6+f3*.5,0,1))
    c_=mix(asp,cass,bord);c_=mix(c_,boue,marche);cr=np.zeros((N,N),np.uint8);r_=np.random.default_rng(80+sd)
    for k in range(17):
        a_=r_.random()*6.28;px,py=256+math.cos(a_)*140,256+math.sin(a_)*140
        for _ in range(r_.integers(6,16)):
            a_+=r_.normal(0,.35);qx,qy=px+8*math.cos(a_),py+8*math.sin(a_);cv2.line(cr,(int(px),int(py)),(int(qx),int(qy)),255,2,cv2.LINE_AA);px,py=qx,qy
    cr=cr.astype(np.float32)/255;c_=c_*(1-.75*cr*(1-bord))[...,None]
    pous=(1-ss(dd,.62,.92))*(1-bord);c_=mix(c_,col(.44,.27,.17)[None,None]*(.7+.5*f3)[...,None],.55*pous)
    for k in range(150):
        a_=r_.random()*6.28;d_=r_.uniform(.50,.98);px,py=256+math.cos(a_)*d_*240,256+math.sin(a_)*d_*240;q_=r_.uniform(.18,.5);cc=np.ascontiguousarray(c_.astype(np.float32));cv2.circle(cc,(int(px),int(py)),int(r_.integers(1,5)),(q_,q_*.9,q_*.8),-1,cv2.LINE_AA);c_=cc
    al=np.maximum(np.maximum(bord,cr*.9*(1-ss(dd,.7,.98))),pous*(.35+.6*f3));AL.append(np.dstack([c_,al*(1-ss(np.maximum(abs(xx),abs(yy)),.93,.99))]))
    hb=cv2.GaussianBlur(h,(0,0),1.2);dx=(np.roll(hb,-1,1)-np.roll(hb,1,1))*6;dy=(np.roll(hb,-1,0)-np.roll(hb,1,0))*6;HT.append(np.dstack([h,np.clip(dx*.5+.5,0,1),np.clip(dy*.5+.5,0,1)]))
save('trou.png',np.hstack(AL));save('trou_h.png',np.hstack(HT).astype(np.float32))
# ciel panoramique
H,W=512,1024;v=np.linspace(0,1,H)[:,None]*np.ones((1,W));el=(0.5-v)*2
im=mix(col(.93,.80,.64),col(.60,.72,.83),ss(el,.0,.17));im=mix(im,col(.22,.44,.72)[None,None]*np.ones((H,W,1)),ss(el,.10,.62))
cl=noise(H,W,5,7,.58,81);cl2=noise(H,W,9,6,.6,82);cv=cl*.7+cl2*.3;m=ss(cv,.50,.70)*ss(el,.03,.10)*(1-ss(el,.7,.98));sh=ss(np.roll(cv,-9,0)-cv,-.06,.10)
im=mix(im,mix(col(.74,.70,.70),col(1.,.965,.91),1-sh*.8),m*.92)
gr=col(.45,.32,.23)[None,None]*np.ones((H,W,1));im=mix(im,gr,ss(-el,0,.05));save('ciel.jpg',im)
