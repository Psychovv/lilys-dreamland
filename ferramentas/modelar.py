"""Modela os 5 personagens por SDF (unidade = pixel do desenho original). Frente = -y, z para cima."""
import numpy as np, pickle, sys, time
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter, map_coordinates
F=np.float32
rng=np.random.default_rng(5)
_N=[gaussian_filter(rng.standard_normal((48,48,48)).astype(F),1.1,mode='wrap') for _ in range(3)];_N=[n/n.std() for n in _N]
def noise(x,y,z,s,i=0):
    x,y,z=np.broadcast_arrays(x,y,z);c=np.stack([np.mod(v/s*4+i*7,48).ravel() for v in(x,y,z)]);return map_coordinates(_N[i%3],c,order=1,mode='grid-wrap').reshape(x.shape).astype(F)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def sup(x,y,z,c,r,n=2.4):
    f=(np.abs((x-c[0])/r[0])**n+np.abs((y-c[1])/r[1])**n+np.abs((z-c[2])/r[2])**n)**(1/n)
    return (f-1)*min(r)
def limb(x,y,z,a,b,rs,ratio=1.,n=2.5,k=6):
    a=np.array(a,F);b=np.array(b,F);d=b-a;L=np.linalg.norm(d);d/=L
    u=np.cross([0,1,0],d);u/=np.linalg.norm(u);v=np.cross(d,u)
    X,Y,Z=x-a[0],y-a[1],z-a[2];s=X*d[0]+Y*d[1]+Z*d[2];p=X*u[0]+Y*u[1]+Z*u[2];q=X*v[0]+Y*v[1]+Z*v[2]
    r=np.interp(np.clip(s/L,0,1),np.linspace(0,1,len(rs)),rs).astype(F)
    rad=(np.abs(p)**n+np.abs(q/ratio)**n)**(1/n)-r
    return smax(rad,np.abs(s-L/2)-L/2,k)
def cap(x,y,z,a,b,ra,rb=None,sy=1.):
    rb=ra if rb is None else rb;a=np.array(a,F);b=np.array(b,F);d=b-a;h=np.clip(((x-a[0])*d[0]+(y-a[1])*d[1]+(z-a[2])*d[2])/max(d@d,1e-6),0,1)
    return np.sqrt((x-a[0]-h*d[0])**2+((y-a[1]-h*d[1])/sy)**2+(z-a[2]-h*d[2])**2)-(ra+(rb-ra)*h)
def poly2(x,z,P):
    P=np.array(P,F);d=np.full(np.broadcast(x,z).shape,1e9,F);s=np.ones(d.shape,F);n=len(P)
    for i in range(n):
        a,b=P[i],P[i-1];ex,ez=b-a;wx,wz=x-a[0],z-a[1];t=np.clip((wx*ex+wz*ez)/(ex*ex+ez*ez),0,1)
        d=np.minimum(d,(wx-ex*t)**2+(wz-ez*t)**2)
        c1=z>=a[1];c2=z<b[1];c3=ex*wz>ez*wx;m=(c1&c2&c3)|(~c1&~c2&~c3);s=np.where(m,-s,s)
    return s*np.sqrt(d)
def plate(x,y,z,P,y0,th,k=5,puff=0.):
    d=poly2(x,z,P);q=np.clip(-d/16,0,1);return smax(d,np.abs(y-y0)-th-puff*11*(q*(2-q)-.0),k)
def chaikin(P,n=2):
    P=np.array(P,F)
    for _ in range(n):
        Q=np.roll(P,-1,0);P=np.stack([P*.8+Q*.2,P*.2+Q*.8],1).reshape(-1,2)
    return P
def col(shape,c): o=np.empty(shape+(3,),F);o[:]=np.array(c,F)/255;return o
def mix(o,m,c): m=np.clip(m,0,1)[...,None];return o*(1-m)+np.array(c,F)/255*m
PARTS=[]
def add(who,joint,mat,f,lo,hi,step,cf):
    t=time.time();ax=[np.arange(l-2*step,h+2*step,step,dtype=F) for l,h in zip(lo,hi)]
    X,Y,Z=ax[0][:,None,None],ax[1][None,:,None],ax[2][None,None,:]
    d=np.broadcast_to(f(X,Y,Z),(len(ax[0]),len(ax[1]),len(ax[2]))).astype(F)
    if d.min()>=0: print('VAZIO',who,joint,mat);return
    d=np.pad(d,1,constant_values=5);v,fc,n,_=marching_cubes(d,0,spacing=(step,)*3,allow_degenerate=False)
    v=v-step+np.array([a[0] for a in ax]);p=[v[:,i].astype(F) for i in range(3)]
    c=cf(*p) if callable(cf) else col(p[0].shape,cf)
    PARTS.append((who,joint,mat,v.astype(F),fc.astype(np.int32)[:,::-1],c.astype(F)))
# ------------------------------------------------ paletas
BR=(214,182,178);RO=(214,96,132);RX=(104,56,140);PT=(18,16,20)
C=dict(
 lily=dict(cx=230,g=888,w=.9,body=BR,belly=RO,face=BR,muz=(222,190,184),luva=(200,84,122),dedo=BR,pe=(206,88,128),nariz=(206,52,96),bochecha=(214,66,92),sobr=(112,72,150),olho=(58,122,46),eye=613,roll=5,hx=1.07,rx=62),
 lola=dict(cx=485,g=895,w=.96,body=BR,belly=RO,face=BR,muz=(222,190,184),luva=RX,dedo=BR,pe=BR,nariz=(26,24,28),bochecha=(220,96,140),sobr=(48,40,60),olho=(38,126,214),eye=654,roll=0,hx=1.,rx=61),
 cao=dict(cx=763,g=893,w=1.03,body=(150,78,40),belly=(214,150,92),face=(158,78,38),muz=(220,146,88),luva=(158,78,38),dedo=(158,78,38),pe=(158,78,38),nariz=(24,22,26),bochecha=(206,44,38),sobr=(40,34,38),olho=(74,40,22),eye=645,roll=0,hx=1.,rx=59),
 kiki=dict(cx=1055,g=895,w=.96,body=(226,160,30),belly=(224,162,116),face=(230,164,38),muz=(232,164,84),luva=(226,160,30),dedo=(226,160,30),pe=(92,54,34),nariz=None,bochecha=(200,26,32),sobr=(66,40,28),olho=(38,126,214),eye=790,roll=0,hx=.92,rx=52),
 ed=dict(cx=1378,g=893,w=1.06,body=(104,68,46),belly=(112,28,26),face=(98,64,48),muz=(172,114,66),luva=(168,108,58),dedo=(168,108,58),pe=(140,88,46),nariz=(48,38,38),bochecha=(56,38,36),sobr=(48,34,32),olho=(120,44,24),eye=643,roll=-3,hx=1.03,rx=60))
SP=rng.uniform(0,64,(4000,3))
def paint(who,base,x,y,z):
    o=col(x.shape,base)
    if who=='kiki':   # manchas
        G=58.;best=np.full(x.shape,1e9,F);wob=noise(x,y,z,60,1)*4.5
        i=np.floor(x/G).astype(int);j=np.floor(y/G).astype(int);k=np.floor(z/G).astype(int)
        for a in(-1,0,1):
            for b in(-1,0,1):
                for c in(-1,0,1):
                    I,J,K=i+a,j+b,k+c;h=np.abs(I*73856093^J*19349663^K*83492791)%4000;q=SP[h]/64
                    r=14+q[...,0]*15 if q.ndim>1 else 20
                    dd=np.sqrt((x-(I+.2+.6*q[:,0])*G)**2+(y-(J+.2+.6*q[:,1])*G)**2+(z-(K+.2+.6*q[:,2])*G)**2)-(15+13*q[:,1]);best=np.minimum(best,dd)
        o=mix(o,(-(best+wob)/2+.5),(98,56,30))
    if who=='ed':
        n=noise(x,y,z,95,1)+.35*noise(x,y,z,22,2);o=mix(o,(n-.15)*1.6,(150,96,54));o=mix(o,(noise(x,y,z,40,0)-1.1)*2,(52,36,30))
    return o
def dano(who,f,amt=1.25,dep=13):
    if who!='ed': return f,lambda x,y,z:np.zeros(x.shape,bool)
    def g(x,y,z):
        d=f(x,y,z);n=noise(x*1.5,y,z*.72,52,2)+.4*noise(x,y,z,15,0);R=np.maximum((amt-n)*16,-dep-d);return np.maximum(d,-R)
    return g,lambda x,y,z:f(x,y,z)<-2.2
def corpo(w):
    p=C[w];W=p['w'];B=p['body']
    def cor(base,hole=None,extra=None):
        def h(x,y,z):
            o=paint(w,base,x,y,z)
            if extra is not None:o=extra(o,x,y,z)
            if hole is not None:o[hole(x,y,z)]=(.012,.01,.01)
            return o
        return h
    # tronco + barriga em relevo
    top=538;bot=338
    def wid(z): return np.interp(z,[bot,bot+60,top-45,top],[74,73,60,50]).astype(F)*W
    bw,bz0,bz1=56*W,bot+13,top-(14 if w!='ed' else 26)
    def pan(x,z):
        k=np.interp(z,[bz0,bz1],[1,.86]);return (np.abs(x/(bw*k))**5+np.abs((z-(bz0+bz1)/2)/((bz1-bz0)/2))**5)**(1/5)-1
    def tr(x,y,z):
        a=wid(z);d=((np.abs(x)/a)**3+(np.abs(y)/(a*.72+6))**2.6)**(1/2.8);d=(d-1)*a*.75
        d=smax(d,np.abs(z-(top+bot)/2)-(top-bot)/2,13)
        q=pan(x,z)*50;return np.where(y<0,d-3.2*np.clip(.5-q/3,0,1)+1.4*np.exp(-(q-1.5)**2/3),d)
    t,h=dano(w,tr,1.45)
    def ex(o,x,y,z): return mix(o,np.where(y<-5,.5-pan(x,z)*50/1.6,0),p['belly'])
    add(w,'tronco','plastico',t,(-88,-72,bot),(88,72,top),1.5,cor(B,h,ex))
    def pe(x,y,z):
        d=sup(x,y,z,(0,0,306),(78*W,52,34),4);
        for s in(-1,1): d=smax(d,-(np.sqrt((x-s*60*W)**2+(z-226)**2)-59),6)
        return d
    t,h=dano(w,pe);add(w,'quadril','plastico',t,(-84,-56,262),(84,56,342),1.5,cor(B,h))
    add(w,'quadril','metal',lambda x,y,z:np.minimum(cap(x,y,z,(0,0,320),(0,0,350),26),np.minimum(cap(x,y,z,(-48*W,0,292),(48*W,0,292),13),cap(x,y,z,(-48*W,0,280),(48*W,0,280),8))),(-70,-32,265),(70,32,378),2,(70,68,72))
    for s,S in((-1,'E'),(1,'D')):
        hx=s*51*W
        def cx(x,y,z,hx=hx,s=s): 
            d=limb(x,y,z,(hx,0,160),(hx*.99,0,292),[36,40,41,40,34],1.02,2.8,8);return smax(d,(z-289)+(-(x-hx)*s)*.42-3,7)
        t,h=dano(w,cx);add(w,'coxa'+S,'plastico',t,(hx-48,-48,158),(hx+48,48,296),1.5,cor(B,h))
        add(w,'coxa'+S,'metal',lambda x,y,z:np.minimum(sup(x,y,z,(hx,0,154),(24,19,14),2),cap(x,y,z,(hx,0,140),(hx,0,175),10)),(hx-26,-22,128),(hx+26,22,186),1.5,(92,88,92))
        def cn(x,y,z): return limb(x,y,z,(hx,0,44),(hx,0,150),[40,42,41,39,35],1.0,2.8,8)
        t,h=dano(w,cn);add(w,'canela'+S,'plastico',t,(hx-48,-46,42),(hx+48,46,152),1.5,cor(B,h))
        add(w,'pe'+S,'metal',lambda x,y,z:cap(x,y,z,(hx,0,30),(hx,0,56),24),(hx-26,-26,4),(hx+26,26,82),2,(60,58,62))
        fx=hx+s*4;tt=(-15,15) if w=='kiki' else (-26,0,26);tr_=20 if w=='kiki' else 16
        def pé(x,y,z):
            d=smax(sup(x,y,z,(fx,-4,10),(43,44,37),2.4),-z,3);toe=1e3
            for q in tt: toe=smin(toe,smax(sup(x,y,z,(fx+q*1.02,-46+abs(q)*.16,12),(tr_,34,29),2.3),-z,3),2.2)
            return smin(d,toe,5)
        def cp(x,y,z):
            o=paint(w,p['body'] if w!='lily' else BR,x,y,z);m=(-y-22-(z<8)*0)/2
            if w in('lily','kiki'):o=mix(o,m,p['pe'])
            if w=='ed':
                for q in tt:o=mix(o,(17-np.sqrt((x-fx-q)**2+(y+80)**2+(z-14)**2))/2,(44,34,34))
            return o
        add(w,'pe'+S,'plastico',pé,(fx-48,-84,0),(fx+48,44,50),1.4,cp)
        # braços
        sh=(s*82*W+ (s*4 if w=='ed' else 0),0,516);el=(sh[0]+s*20,0,404);wr=(sh[0]+s*33,-3,312)
        esq=w=='ed' and s>0
        def om(x,y,z): return smax(sup(x,y,z,(sh[0],0,515),(29,36,28),2.3),508-(x-sh[0])*s*.28-z,5)
        t,h=dano(w,om,1.7);add(w,'ombro'+S,'plastico',t,(sh[0]-32,-38,495),(sh[0]+32,38,546),1.4,cor(B if w!='ed' else (150,96,54),h))
        add(w,'ombro'+S,'metal',lambda x,y,z:np.minimum(cap(x,y,z,(sh[0]-s*34,0,505),(sh[0]+s*2,0,505),13),sup(x,y,z,(sh[0]+s*3,0,498),(19,19,15),2)),(sh[0]-50,-22,480),(sh[0]+50,22,522),1.5,(66,64,70))
        if not esq:
            def br(x,y,z): return limb(x,y,z,(sh[0]+s*2,0,500),(el[0],0,el[2]+8),[26,30,30,28],1.05,2.6,7)
            t,h=dano(w,br);add(w,'braco'+S,'plastico',t,(min(sh[0],el[0])-36,-36,405),(max(sh[0],el[0])+36,36,505),1.4,cor(B if w!='ed' else (134,86,50),h))
            add(w,'braco'+S,'metal',lambda x,y,z:np.minimum(sup(x,y,z,(el[0],0,el[2]),(17,17,13),2),cap(x,y,z,(el[0],0,el[2]-16),(el[0],0,el[2]+18),8)),(el[0]-20,-20,380),(el[0]+20,20,428),1.4,(100,96,102))
            def an(x,y,z): return limb(x,y,z,(el[0]+s*1,0,el[2]-8),(wr[0],wr[1],wr[2]+6),[24,28,27,22],1.05,2.6,7)
            t,h=dano(w,an,.35 if w=='ed' else 1.2,30);add(w,'antebraco'+S,'plastico',t,(min(wr[0],el[0])-33,-34,315),(max(wr[0],el[0])+33,32,400),1.4,cor(B if w!='ed' else (134,86,50),h))
            add(w,'antebraco'+S,'metal',lambda x,y,z:cap(x,y,z,(el[0],0,el[2]-4),wr,6.5),(min(wr[0],el[0])-12,-14,298),(max(wr[0],el[0])+12,12,414),1.2,(140,134,136))
            hc=(wr[0],wr[1]-1,wr[2]-26)
            pal=lambda x,y,z:smax(sup(x,y,z,hc,(17,23,28),2.5),z-wr[2]+1,4)
            add(w,'mao'+S,'plastico',pal,(hc[0]-22,hc[1]-28,hc[2]-32),(hc[0]+22,hc[1]+28,wr[2]+2),1.1,cor(p['luva']))
            def dedos(x,y,z):
                d=1e3
                for i,yy in enumerate((-15,0,15)):
                    a=(hc[0]+s*1,yy+hc[1],hc[2]-20);b=(hc[0]+s*0,yy*1.05+hc[1],hc[2]-41);c=(hc[0]-s*12,yy*1.02+hc[1],hc[2]-55)
                    d=np.minimum(d,np.minimum(cap(x,y,z,a,b,8,7.6),cap(x,y,z,b,c,7,6.2)))
                a=(hc[0]-s*8,hc[1]-20,hc[2]+2);b=(hc[0]-s*19,hc[1]-25,hc[2]-17);c=(hc[0]-s*22,hc[1]-25,hc[2]-34)
                return np.minimum(d,np.minimum(cap(x,y,z,a,b,8,7.2),cap(x,y,z,b,c,6.8,6)))
            def cd(x,y,z):
                o=paint(w,p['dedo'],x,y,z)
                if w in('kiki','ed'):o=mix(o,(hc[2]-52-z)/1.5,(66,42,32));
                return o
            add(w,'mao'+S,'plastico',dedos,(hc[0]-40,hc[1]-36,hc[2]-66),(hc[0]+40,hc[1]+26,hc[2]+12),1.1,cd)
        else: # braço só de endoesqueleto
            A=(sh[0]+4,0,500);E_=(sh[0]+30,0,398);H_=(sh[0]+58,-6,300)
            def e1(x,y,z):
                d=np.minimum(cap(x,y,z,A,E_,5.5),cap(x,y,z,(A[0]+8,6,A[2]-8),(E_[0]+9,6,E_[2]+8),2.3));d=np.minimum(d,cap(x,y,z,(A[0]-8,-5,A[2]-8),(E_[0]-8,-5,E_[2]+8),2.3))
                for t in(.25,.5,.75):d=np.minimum(d,sup(x,y,z,tuple(A[i]+(E_[i]-A[i])*t for i in range(3)),(12,10,3.5),3))
                return np.minimum(d,sup(x,y,z,E_,(14,13,12),2.3))
            add(w,'bracoD','metal',e1,(sh[0]-18,-18,380),(sh[0]+50,18,510),1.2,(120,114,116))
            def e2(x,y,z):
                d=np.minimum(cap(x,y,z,E_,H_,5),cap(x,y,z,(E_[0]+11,0,E_[2]-8),(H_[0]+11,-6,H_[2]+10),2.4));d=np.minimum(d,cap(x,y,z,(E_[0]-11,0,E_[2]-8),(H_[0]-9,-6,H_[2]+10),2.4))
                for t in(.3,.55,.8):d=np.minimum(d,sup(x,y,z,tuple(E_[i]+(H_[i]-E_[i])*t for i in range(3)),(14,9,3),3))
                return d
            add(w,'antebracoD','metal',e2,(E_[0]-18,-22,288),(H_[0]+20,16,405),1.2,(120,114,116))
            def e3(x,y,z):
                d=sup(x,y,z,(H_[0],H_[1],H_[2]-6),(12,16,10),3)
                for yy in(-13,0,13):
                    a=(H_[0]+1,H_[1]+yy,H_[2]-12);b=(H_[0]+3,H_[1]+yy*1.2,H_[2]-38);c=(H_[0]-7,H_[1]+yy*1.2,H_[2]-60)
                    d=np.minimum(d,np.minimum(cap(x,y,z,a,b,3.2,2.8),np.minimum(cap(x,y,z,b,c,2.8,1.8),sup(x,y,z,b,(4.6,4.6,4.6),2))))
                return np.minimum(d,cap(x,y,z,(H_[0]-6,H_[1]-14,H_[2]-8),(H_[0]-24,H_[1]-20,H_[2]-34),3,2))
            add(w,'maoD','metal',e3,(H_[0]-32,-34,225),(H_[0]+20,20,310),1.1,(120,114,116))
    # pescoço
    ez=p['eye']
    if w=='kiki':
        add(w,'pescoco','plastico',lambda x,y,z:limb(x,y,z,(-4,0,530),(-6,4,716),[36,34,32,30],1.0,2.4,6),(-46,-42,525),(40,46,722),1.5,cor(B))
    else: add(w,'pescoco','metal',lambda x,y,z:np.minimum(cap(x,y,z,(0,4,520),(0,4,ez-50),15),np.minimum(cap(x,y,z,(-19,-4,525),(-19,-4,ez-60),4),cap(x,y,z,(19,-4,525),(19,-4,ez-60),4))),(-26,-16,515),(26,24,ez-30),1.5,(60,58,64))
    # gravatas
    def laco(x,y,z,c,R,H,T=9,rot=0):
        ca,sa=np.cos(rot),np.sin(rot);X=(x-c[0])*ca+(z-c[2])*sa;Z=-(x-c[0])*sa+(z-c[2])*ca;Y=y-c[1];a=np.abs(X)
        h=np.interp(a,[0,6,R*.8,R],[H*.3,H*.38,H,H*.9]).astype(F);th=np.interp(a,[0,R*.55,R],[T*.45,T,T*.7]).astype(F)
        wing=smax((np.abs(Z/h)**3+np.abs(Y/th)**2.2)**(1/2.6)*6-6,a-R,4)+np.cos(Z*.42)*.6*(a>8)
        return smin(wing,sup(X,Y,Z,(0,-1,0),(H*.38,T*.95,H*.44),2.6),1.5)
    if w=='lola': add(w,'tronco','pano',lambda x,y,z:laco(x,y,z,(3,-46,531),44,20,11),(-48,-64,505),(52,-28,558),1.1,(108,60,176))
    if w=='ed': add(w,'tronco','pano',lambda x,y,z:laco(x,y,z,(0,-48,520),37,18,9),(-42,-64,496),(42,-32,544),1.1,(40,36,38))
    if w=='cao':
        add(w,'tronco','pano',lambda x,y,z:laco(x,y,z,(0,-43,536),37,12,9),(-42,-60,518),(42,-28,554),1.1,(170,28,34))
        T=[(-9,530),(9,530),(12,500),(21,412),(4,388),(-15,412),(-12,500)]
        add(w,'tronco','pano',lambda x,y,z:plate(x,y+np.interp(z,[388,450,530],[60.5,59,47]).astype(F),z,T,0,3.2,3,.25),(-20,-72,384),(26,-38,534),1.1,(186,30,38))
    return laco
def cabeca(w,laco):
    p=C[w];rx=p['rx'];G=w=='kiki';ex=25;mw=31 if G else 36;dark=lambda *a:None
    lower=-60 if G else -53
    def crania(x,y,z):
        d=sup(x,y,z,(0,12,-6),(rx,55,58),2.55)
        if not G: d=smin(d,sup(x,y,z,(0,16,-42),(rx+(5 if w=='lily' else 3),47,32),2.5),12)
        else: d=smin(d,sup(x,y,z,(-1,14,-34),(rx+5,46,34),2.4),12)
        return d
    def muz(x,y,z):
        if G: m=sup(x,y,z,(1,-48,-36),(36,40,27),2.7)
        else:
            m=smin(sup(x,y,z,(-21,-48,-33),(24,33,23),2.7),sup(x,y,z,(21,-48,-33),(24,33,23),2.7),2.)
        return smax(m,lower-z,4)
    OC=[(-ex,0),(ex,0)]
    def cab(x,y,z):
        d=smin(crania(x,y,z),muz(x,y,z),4)
        cav=smax(sup(x,y,z,(0,-34,-78),(mw+3,48,40),3),z-lower,1.5);d=smax(d,-cav,2)
        for q,k in OC:
            d=smax(d,-sup(x,y,z,(q,-46,k),(19.5,24,20.5),2),2.2)
        if w=='ed': d=d+np.clip(noise(x,y,z,16,0)-.9,0,1)*2.2
        return d
    H='cabeca';f=cab
    def cc(x,y,z):
        o=paint(w,p['face'],x,y,z);mm=muz(x,y,z)
        o=mix(o,(1.4-mm)/1.6,p['muz'])
        if w=='lily': o=mix(o,np.where((y<20)&(z>12),(1-np.abs(x-2))*1.,0)*.8,(90,66,72))
        for q,k in OC:  # sombra dos olhos
            soc=sup(x,y,z,(q,-46,k),(19.5,24,20.5),2);r=np.sqrt((x-q)**2+((z-k-3)/1.06)**2)
            o=mix(o,np.where(y<-8,(33-r)/9*np.clip((z-k)/14,0,1),0)*.5,(96,66,104) if w in('lily','lola') else (70,38,26));o=mix(o,np.where(y<-4,(np.interp(z-k,[-20,-10,2,10],[.5,.9,1.5,2.7])-soc)/1.4,0),PT)
        if w=='cao': o=mix(o,np.where((y<0)&(mm>-3),(1-np.maximum(np.abs(x)/(6.2+np.clip(z-14,0,20)*.12),np.abs(z-6)/29))*7,0),(224,152,94))
        if not G:o=mix(o,np.where((mm<2.5)&(y<-50),(1.7-np.abs(x))*1.2,0),PT)
        dentro=(z<lower+1.2)&(np.abs(x)<mw+2.6)&(y<12);o[dentro]=(.008,.006,.007)
        return o
    add(w,H,'plastico',cab,(-rx-8,-94,-80),(rx+8,72,60),.9,cc)
    def sy(x,z,fun=cab):
        ys=np.arange(-110,40,.5,dtype=F);v=fun(np.full_like(ys,x),ys,np.full_like(ys,z));i=np.argmax(v<0);return float(ys[i])
    # mandíbula
    jx=1 if G else 0
    def jaw(x,y,z):
        o=sup(x,y,z,(jx,-22,-68),(mw+1,55 if G else 52,27),2.9);i=sup(x,y,z,(jx,-20,-62),(mw-5,47 if G else 45,25),2.9)
        rim=z-np.interp(y,[-78,-60,0,30],[-79,-78,-64,-60]).astype(F);return smax(smax(o,-i,2),rim,2.5)
    def cj(x,y,z):
        o=paint(w,p['muz'],x,y,z) if w!='ed' else paint(w,(120,78,54),x,y,z)
        i=sup(x,y,z,(jx,-20,-62),(mw-5,47 if G else 45,25),2.9)<1.;o[i]=(.03,.008,.008);return o
    add(w,'boca','plastico',jaw,(-mw-4,-82,-98),(mw+6,36,-56),.9,cj)
    add(w,'boca','lingua',lambda x,y,z:sup(x,y,z,(jx,-32,-80),(17,34,7),2.3)+np.exp(-(x-jx)**2/8)*1.2,(-20,-70,-90),(22,4,-70),1,(150,30,34))
    add(w,H,'preto',lambda x,y,z:sup(x,y,z,(0,10,-68),(mw-1,13,20),3),(-mw-2,-6,-90),(mw+2,26,-46),1.5,(5,4,5))
    add(w,'boca','preto',lambda x,y,z:sup(x,y,z,(jx,9,-60),(mw-4,9,30),3.5),(-mw-2,-4,-94),(mw+3,22,-26),1.5,(5,4,5))
    def den(L,up):
        def f(x,y,z):
            d=1e3
            for a,b,c,hh in L:d=np.minimum(d,sup(x,y,z,(a,b,c),(3.2,2.8,hh),2.5))
            return d
        return f
    U=[(-20,-66,lower-1,4.6),(-8,-74,lower,3.4),(8,-74,lower,3.4),(20,-66,lower-1,4.6),(-30,-46,lower-1,4.4),(30,-46,lower-1,4.4)]
    if G:U=[(-19,-70,lower-1,4),(21,-70,lower-1,4),(-7,-77,lower+.5,3),(9,-77,lower+.5,3)]
    if w=='ed':U=U[1:4]+U[5:]
    Dn=[(-22+jx,-55,-77,6),(-12+jx,-63,-79,5),(12+jx,-63,-79,5),(22+jx,-55,-77,6),(-29+jx,-38,-71,5),(29+jx,-38,-71,5)]
    if w=='cao':Dn.append((3,-65,-79,3.6))
    if w=='ed':Dn=Dn[:1]+Dn[2:]
    dc=(226,214,196) if w!='ed' else (190,164,120)
    add(w,H,'dente',den(U,1),(-36,-86,lower-12),(36,-42,lower+8),.7,dc);add(w,'boca','dente',den(Dn,0),(-36,-78,-88),(36,-36,-58),.7,dc)
    # olhos (esferas à parte), pálpebras
    for n,(q,k) in zip('ED',OC):
        if w=='ed' and n=='D':
            add(w,H,'preto',lambda x,y,z:sup(x,y,z,(q,-24,k),(21,14,21),2),(q-22,-40,k-22),(q+22,-8,k+22),1,(6,5,6));continue
        PARTS.append((w,'olho'+n,'olho',np.array([q,-29.5,k],F),18.2,np.array(p['olho'],F)/255))
        cut=12.5 if w!='ed' else 0
        add(w,'palp'+n,'plastico' if w=='ed' else 'preto',lambda x,y,z:smax(smax(np.sqrt((x-q)**2+(y+29.5)**2+(z-k)**2)-20,-(np.sqrt((x-q)**2+(y+29.5)**2+(z-k)**2)-18.6),.6),(k+cut-z)+ (y+44)*-.12,.8),(q-22,-52,k-6),(q+22,-6,k+22),.7,(92,50,42) if w=='ed' else (20,16,22))
        if w in('lily','lola','cao','kiki'):
            s=-1 if q<0 else 1
            def cil(x,y,z,m=3 if w=='lily' else 1):
                d=1e3
                for i in range(m):
                    a=(q+s*(16+i*1.3),-43+i,k+9-i*4.4);d=np.minimum(d,cap(x,y,z,a,(a[0]+s*(9-i),a[1]+1,a[2]+7-i*2.2),1.25,.35))
                return d
            add(w,H,'preto',cil,(min(q,q+s*30)-2,-50,k-6),(max(q,q+s*30)+2,-34,k+22),.5,(20,16,22))
        s=-1 if q<0 else 1
        pts=[(q-s*13,29.5),(q-s*4,32.5),(q+s*7,31.5),(q+s*18,24.5)];Y=[sy(a,b,crania)-1.2 for a,b in pts]
        def sob(x,y,z):
            d=1e3
            for i in range(3):d=smin(d,cap(x,y,z,(pts[i][0],Y[i],pts[i][1]),(pts[i+1][0],Y[i+1],pts[i+1][1]),3.4-(i*.35),3.1-i*.55),1.5)
            return d
        add(w,H,'fosco',sob,(min(q,q+s*24)-18,min(Y)-6,16),(max(q,q+s*24)+18,max(Y)+6,40),.7,p['sobr'])
        cxk=s*(rx-(1 if not G else 2));add(w,H,'brilho' if w!='ed' else 'plastico',lambda x,y,z:sup(x,y,z,(cxk,-21,-34 if not G else -36),(12.5,15,16.5),2.1),(cxk-14,-37,-54),(cxk+14,-5,-16),.9,p['bochecha'])
    if G:
        add(w,H,'preto',lambda x,y,z:np.minimum(sup(x,y,z,(-10,sy(-10,-26)+1,-26),(4,2.4,3),2),sup(x,y,z,(11,sy(11,-27)+1,-27),(4,2.4,3),2)),(-16,-96,-32),(17,-60,-20),.6,(14,8,8))
    else:
        k=.78 if w=='lily' else 1;ny=sy(0,-20)-1
        add(w,H,'brilho',lambda x,y,z:smin(sup(x,y,z,(0,ny,-15),(17*k,11,8.5*k),2.6),sup(x,y,z,(0,ny+1,-21),(9*k,8,7*k),2.2),4),(-18,ny-13,-31),(18,ny+13,-5),.7,p['nariz'])
        P=[(-31,-24),(-24,-31),(-33,-34),(-21,-21),(-27,-39),(27,-22),(33,-29),(24,-32),(31,-37),(20,-24)];Q=[(a,sy(a,b),b) for a,b in P]
        add(w,H,'fosco',lambda x,y,z:np.min([sup(x,y,z,q,(1.35,1.2,1.35),2) for q in Q],0),(-37,-90,-44),(37,-50,-16),.45,(64,36,34))
    # ---- orelhas etc.
    X0,Y0={'lily':(240,275),'lola':(480,241),'kiki':(1043,105),'ed':(1353,250)}.get(w,(0,0))
    im=lambda L:[(a-X0,Y0-b) for a,b in L]
    def chapa(P,y0,th,cor_,inner=None,ins=6,mat='plastico',dep=5,puff=.35,jo=H):
        P=chaikin(P);lo=P.min(0);hi=P.max(0)
        def f(x,y,z):
            d=plate(x,y,z,P,y0,th,5,puff)
            if inner is not None:d=smax(d,-smax(poly2(x,z,P)+ins,(y-(y0-th+dep-4)),2.5),2)
            return d
        def c(x,y,z):
            o=paint(w,cor_,x,y,z)
            if inner is not None:o=mix(o,np.where(y<y0,(-poly2(x,z,P)-ins+.6)/1.2,0),inner)
            return o
        add(w,jo,mat,f,(lo[0]-6,y0-th-7,lo[1]-6),(hi[0]+6,y0+th+7,hi[1]+6),.95,c)
    if w=='cao':
        for s in(-1,1):
            from scipy.interpolate import CubicSpline;ts=np.linspace(0,5,16);pts=CubicSpline(range(6),[(s*46,14,44),(s*63,10,55),(s*81,6,44),(s*93,2,16),(s*101,-2,-14),(s*104,-4,-36)])(ts);R=np.interp(ts,range(6),[7,9,12,14.5,16,14.5])
            def o_(x,y,z):
                d=1e3
                for i in range(15):d=smin(d,cap(x,y,z,pts[i],pts[i+1],R[i],R[i+1],1.35),4)
                return d
            add(w,'orelha'+('E' if s<0 else 'D'),'plastico',o_,(min(s*30,s*120),-28,-54),(max(s*30,s*120),38,70),1.1,lambda x,y,z:mix(col(x.shape,p['body']),((95-np.abs(x)-np.clip(-z,0,40)*-.12)/9)*(z<44),(112,44,40)))
        def ch(x,y,z):
            r=np.sqrt((x/1.)**2+(y-8)**2);zz=z-np.where(np.abs(x)>20,(np.abs(x)-20)**2*.012,0)
            br=smax(r-37,np.abs(zz-54)-3.2,2.5);cr=smax(r-np.interp(z,[52,98],[22.5,24.5]).astype(F),np.abs(z-76)-23,2.5);return smin(br,cr,4)
        add(w,H,'brilho',ch,(-40,-32,46),(40,48,102),1,lambda x,y,z:mix(col(x.shape,(26,24,30)),(z>55)*(z<64)*(np.sqrt(x**2+(y-8)**2)<27)*1.,(70,24,40)))
    if w=='lola':
        def seg(c,r,a,inn,J):
            ca,sa=np.cos(a),np.sin(a)
            def loc(x,z):X=x-c[0];Z=z-c[1];return X*ca+Z*sa,-X*sa+Z*ca
            def f(x,y,z):
                X,Z=loc(x,z);d=sup(X,y,Z,(0,10,0),(r[0],11,r[1]),4);return smax(d,-smax((np.maximum(np.abs(X)/(r[0]-6.5),np.abs(Z)/(r[1]-7))-1)*15,y-3.6,2.5),2)
            def g(x,y,z):
                X,Z=loc(x,z);return mix(col(x.shape,BR),np.where(y<9,(1-np.maximum(np.abs(X)/(r[0]-6.5),np.abs(Z)/(r[1]-7)))*14+.4,0),inn)
            m=max(r)+14;add(w,J,'plastico',f,(c[0]-m,-3,c[1]-m),(c[0]+m,23,c[1]+m),1.1,g)
        seg((-49,81),(22,33),.30,RO,'orelhaE');seg((-74,143),(24,33),.36,(206,168,160),'orelhaE2');seg((29,88),(24.5,32),-.04,RO,'orelhaD');seg((34,149),(26,32),-.02,(206,168,160),'orelhaD2')
        add(w,H,'metal',lambda x,y,z:np.min([cap(x,y,z,(-32,10,40),(-41,10,62),3),cap(x,y,z,(-42,10,36),(-50,10,58),3),cap(x,y,z,(24,10,44),(25,10,66),3),cap(x,y,z,(34,10,42),(34,10,66),3)],0),(-56,4,34),(40,16,70),1,(120,116,120))
    if w=='lily':
        chapa([(-70,104),(-76,28),(-14,52),(-36,86)],10,8,BR,RO,7,puff=.3);chapa([(86,92),(68,16),(22,50),(52,84)],10,8,BR,RO,7,puff=.3)
        for P in([(-55,2),(-88,2),(-60,-24)],[(-56,-18),(-82,-36),(-52,-44)],[(-54,30),(-80,24),(-62,-2)],[(56,2),(88,2),(62,-24)],[(56,-18),(84,-34),(52,-44)],[(54,28),(80,18),(62,-2)]):chapa(P,14,5,BR,puff=.5)
        add(w,H,'pano',lambda x,y,z:laco(x,y,z,(30,-6,62),36,22,12,-.38),(-12,-24,28),(72,14,98),1.1,(214,34,104))
        def big(x,y,z):
            d=1e3
            for s in(-1,1):
                for a,b in((-26,-20),(-31,-33),(-37,-46)):d=np.minimum(d,cap(x,y,z,(s*38,-62,a),(s*92,-52,b),.7,.3))
            return d
        add(w,H,'fosco',big,(-94,-66,-50),(94,-48,-16),.55,(170,150,160))
    if G:
        L1=[(-96,69),(-78,73),(-60,64),(-40,42),(-45,28),(-70,32),(-88,46)];L2=[(40,36),(60,52),(80,58),(99,54),(92,38),(75,24),(46,22)]
        chapa(L1,16,6,p['face'],(196,110,62),7,puff=.4);chapa(L2,16,6,p['face'],(196,110,62),7,puff=.4)
        add(w,H,'plastico',lambda x,y,z:np.min([cap(x,y,z,(-26,10,40),(-28,10,74),7.5,6.5),sup(x,y,z,(-29,10,84),(12.5,12.5,12.5),2),cap(x,y,z,(27,10,40),(31,10,72),7.5,6.5),sup(x,y,z,(32,10,81),(12.5,12.5,12.5),2)],0),(-44,-6,38),(47,26,99),1,(100,60,44))
    if w=='ed':
        q=lambda L:im([(1145+a/4,85+b/4) for a,b in L]);TA=(158,100,58)
        chapa(q([(35,250),(40,220),(60,165),(95,135),(140,133),(155,170),(165,250),(190,300),(235,305),(250,270),(262,200),(290,178),(325,185),(340,230),(335,310),(355,365),(400,370),(425,340),(435,285),(465,275),(490,300),(500,380),(560,395),(640,430),(690,465),(660,540),(610,545),(560,520),(470,510),(400,540),(310,545),(210,525),(140,480),(80,410),(45,330)]),14,6,TA,puff=.55)
        chapa(q([(905,450),(960,375),(1010,345),(1060,335),(1070,290),(1058,225),(1075,203),(1105,205),(1125,235),(1125,270),(1165,285),(1205,270),(1212,225),(1195,130),(1215,102),(1250,98),(1275,130),(1290,190),(1315,210),(1355,205),(1365,150),(1358,60),(1385,30),(1420,40),(1460,90),(1500,170),(1512,250),(1500,330),(1450,395),(1370,440),(1300,460),(1100,455),(1030,490),(960,500)]),14,6,TA,puff=.55)
        chapa(q([(388,580),(430,550),(490,535),(560,550),(640,570),(620,630),(540,660),(490,668),(440,645),(410,610)]),10,5,TA,(84,48,36),6,puff=.4);chapa(q([(990,540),(1075,495),(1140,472),(1200,475),(1238,495),(1220,550),(1180,585),(1130,595),(1085,585),(1010,590)]),10,5,TA,(84,48,36),6,puff=.4)
if __name__=='__main__':
    for w in(sys.argv[1].split(',') if len(sys.argv)>1 else list(C)):
        t=time.time();cabeca(w,corpo(w));print(w,round(time.time()-t,1),'s',flush=True)
    J={w:dict(eye=p['eye'],roll=p['roll'],hx=p['hx'],w=p['w']) for w,p in C.items()}
    pickle.dump((PARTS,J),open(__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'saida','partes.pkl'),'wb'));print(sum(len(q[4]) for q in PARTS if not np.isscalar(q[4])),'tris')
