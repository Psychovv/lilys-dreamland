"""Modela os 5 personagens por SDF (unidade = pixel do desenho original). Frente = -y, z para cima.
uso: python modelar.py [nome,nome]      saída: saida/<nome>.pkl, lida por exportar_personagens.py
Cada personagem sai em um arquivo, então dá para rodar vários ao mesmo tempo:  python modelar.py lily & python modelar.py ed &"""
import numpy as np, pickle, sys, time, os
from skimage.measure import marching_cubes
from scipy.ndimage import gaussian_filter, map_coordinates, spline_filter
F=np.float32
rng=np.random.default_rng(5)
_N=[gaussian_filter(rng.standard_normal((48,48,48)).astype(F),1.1,mode='wrap') for _ in range(3)];_N=[spline_filter(n/n.std(),order=2,mode='grid-wrap').astype(F) for n in _N]
def noise(x,y,z,s,i=0):
    x,y,z=np.broadcast_arrays(x,y,z);c=np.stack([np.mod(v/s*4+i*7,48).ravel() for v in(x,y,z)]);return map_coordinates(_N[i%3],c,order=2,mode='grid-wrap',prefilter=False).reshape(x.shape).astype(F)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
def sup(x,y,z,c,r,n=2.4):
    f=(np.abs((x-c[0])/r[0])**n+np.abs((y-c[1])/r[1])**n+np.abs((z-c[2])/r[2])**n)**(1/n)
    return (f-1)*min(r)
def perfil(t,rs):
    """raio ao longo do membro, em curva suave (reta entre os pontos deixava faixas marcadas)"""
    from scipy.interpolate import PchipInterpolator
    q=np.linspace(0,1,129);return np.interp(t,q,PchipInterpolator(np.linspace(0,1,len(rs)),rs)(q)).astype(F)
def limb(x,y,z,a,b,rs,ratio=1.,n=2.5,k=6):
    a=np.array(a,F);b=np.array(b,F);d=b-a;L=np.linalg.norm(d);d/=L
    u=np.cross([0,1,0],d);u/=np.linalg.norm(u);v=np.cross(d,u)
    X,Y,Z=x-a[0],y-a[1],z-a[2];s=X*d[0]+Y*d[1]+Z*d[2];p=X*u[0]+Y*u[1]+Z*u[2];q=X*v[0]+Y*v[1]+Z*v[2]
    r=perfil(np.clip(s/L,0,1),rs)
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
def chaikin(P,n=2,q=.2):
    P=np.array(P,F)
    for _ in range(n):
        Q=np.roll(P,-1,0);P=np.stack([P*(1-q)+Q*q,P*q+Q*(1-q)],1).reshape(-1,2)
    return P
def col(shape,c): o=np.empty(shape+(3,),F);o[:]=np.array(c,F)/255;return o
def mix(o,m,c): m=np.clip(m,0,1)[...,None];return o*(1-m)+np.array(c,F)/255*m
PARTS=[];JUNTAS={} # JUNTAS: posição das juntas do rosto, em coordenadas da cabeça
VIVOS={'lily'} # quem já tem o rosto articulado: sobrancelhas, duas pálpebras, bochechas e orelhas soltas
def add(who,joint,mat,f,lo,hi,step,cf):
    """transforma o SDF em malha. A 4ª coluna da cor guarda a curvatura (.5 plano, 1 quina, 0 fresta), usada no desgaste"""
    ax=[np.arange(l-2*step,h+2*step,step,dtype=F) for l,h in zip(lo,hi)]
    X,Y,Z=ax[0][:,None,None],ax[1][None,:,None],ax[2][None,None,:]
    d=np.broadcast_to(f(X,Y,Z),(len(ax[0]),len(ax[1]),len(ax[2]))).astype(F)
    if d.min()>=0: print('VAZIO',who,joint,mat);return
    d=np.pad(d,1,constant_values=5);v,fc,n,_=marching_cubes(d,0,spacing=(step,)*3,allow_degenerate=False)
    v=v-step+np.array([a[0] for a in ax]);p=[v[:,i].astype(F) for i in range(3)]
    c=cf(*p) if callable(cf) else col(p[0].shape,cf)
    h=2.;k=-6*f(*p)
    for i in range(3):
        for s in(-h,h):q=list(p);q[i]=q[i]+s;k=k+f(*q)
    k=np.clip(.5+np.broadcast_to(k,p[0].shape)/h**2,0,1).astype(F)
    PARTS.append((who,joint,mat,v.astype(F),fc.astype(np.int32)[:,::-1],np.c_[c,k].astype(F)))
# ------------------------------------------------ paletas
BR=(216,190,186);RO=(208,102,144);RX=(106,58,158);PT=(16,14,18);ACO=(92,88,94);ACO2=(58,55,62)
C=dict(
 lily=dict(cx=230,g=888,w=.9,body=BR,belly=RO,face=BR,muz=(226,200,196),luva=(204,94,138),dedo=BR,pe=(204,94,138),nariz=(208,50,104),bochecha=(218,58,96),sobr=(112,72,158),palp=(70,40,92),somb=(122,84,150),olho=(58,122,46),eye=613,roll=5,hx=1.07,rx=62),
 lola=dict(cx=485,g=895,w=.96,body=BR,belly=RO,face=BR,muz=(226,200,196),luva=RX,dedo=BR,pe=BR,nariz=(26,24,28),bochecha=(222,94,146),sobr=(48,40,60),palp=(52,38,66),somb=(120,92,136),olho=(38,126,214),eye=654,roll=0,hx=1.,rx=61),
 cao=dict(cx=763,g=893,w=1.03,body=(154,80,40),belly=(216,154,96),face=(160,82,40),muz=(222,152,94),luva=(158,80,38),dedo=(158,80,38),pe=(158,80,38),nariz=(24,22,26),bochecha=(204,42,34),sobr=(40,34,38),palp=(58,30,22),somb=(92,44,26),olho=(74,40,22),eye=645,roll=0,hx=1.,rx=59),
 kiki=dict(cx=1055,g=895,w=.96,body=(228,164,30),belly=(226,166,120),face=(232,168,38),muz=(234,170,84),luva=(228,164,30),dedo=(228,164,30),pe=(92,54,34),nariz=None,bochecha=(200,22,28),sobr=(66,40,28),palp=(74,44,26),somb=(150,92,32),olho=(38,126,214),eye=790,roll=0,hx=.92,rx=52),
 ed=dict(cx=1378,g=893,w=1.06,body=(108,70,46),belly=(116,28,26),face=(100,65,47),muz=(176,118,68),luva=(170,110,58),dedo=(170,110,58),pe=(142,90,48),nariz=(44,35,36),bochecha=(52,38,36),sobr=(44,31,30),palp=(96,48,42),somb=(60,38,34),olho=(120,44,24),eye=643,roll=-3,hx=1.03,rx=60))
OY=-27.5 # profundidade dos olhos: ficam dentro da órbita, sem saltar no perfil
SP=rng.uniform(0,1,(4000,3)).astype(F)
def paint(who,base,x,y,z):
    o=col(x.shape,base)
    if who=='kiki':   # manchas: célula de Voronoi arredondada, com vão entre as vizinhas
        G=62.;d1=np.full(x.shape,1e9,F);d2=d1.copy();rr=np.zeros(x.shape,F);wx=x+noise(x,y,z,70,1)*5;wz=z+noise(x,y,z,64,2)*5
        i=np.floor(wx/G).astype(int);j=np.floor(y/G).astype(int);k=np.floor(wz/G).astype(int)
        for a in(-1,0,1):
            for b in(-1,0,1):
                for c in(-1,0,1):
                    I,J,K=i+a,j+b,k+c;q=SP[np.abs(I*73856093^J*19349663^K*83492791)%4000]
                    dd=np.sqrt((wx-(I+.15+.7*q[:,0])*G)**2+(y-(J+.15+.7*q[:,1])*G)**2+(wz-(K+.15+.7*q[:,2])*G)**2);m=dd<d1
                    d2=np.where(m,d1,np.minimum(d2,dd));rr=np.where(m,17+15*q[:,1],rr);d1=np.where(m,dd,d1)
        t=np.maximum(d1-rr,5.5-(d2-d1)*.5)+noise(x,y,z,24,0)*1.3
        o=mix(o,-t/1.6+.5,(100,56,29));o=mix(o,(1-np.abs(t+1.4)/2.2)*.55,(66,34,20))
    if who=='ed':
        n=noise(x,y,z,95,1)+.35*noise(x,y,z,22,2);o=mix(o,(n-.15)*1.6,(152,98,54));o=mix(o,(noise(x,y,z,40,0)-1.1)*1.6,(54,38,31))
    return o
def sulco(d,q,w=1.,p=1.2): return d+p*np.exp(-(q/w)**2)
def rasgo(who,f,amt=1.25,par=6.5):
    """o Ed é uma casca rasgada: devolve a casca com buracos de verdade e a pintura do avesso e das beiradas"""
    if who!='ed': return f,None
    def R(x,y,z): return (amt-noise(x*1.5,y,z*.72,52,2)-.4*noise(x,y,z,15,0)-.14*noise(x,y,z*.6,6,1))*16
    def g(x,y,z):
        d=f(x,y,z);r=R(x,y,z);d=d-1.5*np.exp(-((r-2.5)/2.6)**2);return np.maximum(np.maximum(d,-(d+par)),-r)
    def p(o,x,y,z):
        d=f(x,y,z);r=R(x,y,z);o=mix(o,(6.5-r)/5*.7,(58,38,28));o=mix(o,(1.6-r)/1.3*.55,(168,132,92));return mix(o,(-1.6-d)/1.2,(30,20,16))
    return g,p
def cor(w,base,p=None,extra=None):
    def h(x,y,z):
        o=paint(w,base,x,y,z)
        if extra is not None:o=extra(o,x,y,z)
        return o if p is None else p(o,x,y,z)
    return h
def tubo(a,b,rs,ratio=1.,n=2.6,k=8,par=5.5,fundo=16,pontas=(1,1)):
    """membro com as pontas ocas, como fantasia vestida por cima do esqueleto. Devolve forma e pintura do oco"""
    A=np.array(a,F);D=np.array(b,F)-A;L=float(np.linalg.norm(D));D=D/L
    def oco(x,y,z):
        s=(x-A[0])*D[0]+(y-A[1])*D[1]+(z-A[2])*D[2];e=np.minimum(s if pontas[0] else 1e3,L-s if pontas[1] else 1e3)
        return smax(limb(x,y,z,A-D*30,A+D*(L+30),np.interp(np.linspace(-30,L+30,24),np.linspace(0,L,len(rs)),rs),ratio,n,1)+par,e-fundo,3)
    def f(x,y,z):
        d=limb(x,y,z,a,b,rs,ratio,n,k);d=sulco(d,y-a[1],1.,.7);return smax(d,-oco(x,y,z),2.2)
    def p(o,x,y,z): return mix(o,(1.1-oco(x,y,z))/1.4,(20,15,17))
    return f,p
def tocar(f,p,n,lim=70):
    """anda de fora para dentro na direção -n até encostar na superfície"""
    n=np.array(n,F);n/=np.linalg.norm(n);t=np.arange(lim,-lim,-.4,dtype=F);q=np.array(p,F)+t[:,None]*n;v=f(q[:,0],q[:,1],q[:,2]);i=int(np.argmax(v<0));return q[i],n
def parafusos(w,j,f,L,r=3.6,cor_=(104,99,100)):
    for p,n in L:
        q,n=tocar(f,p,n);u=np.cross(n,(.2,.1,1.) if abs(n[2])<.9 else (1.,0,0));u/=np.linalg.norm(u);v=np.cross(n,u)
        def g(x,y,z):
            X,Y,Z=x-q[0],y-q[1],z-q[2];a=X*u[0]+Y*u[1]+Z*u[2];b=X*v[0]+Y*v[1]+Z*v[2];h=X*n[0]+Y*n[1]+Z*n[2]
            d=smax(np.sqrt(a*a+b*b)-r,np.abs(h)-1.5+(a*a+b*b)*.05,.7);fe=np.minimum(np.maximum(np.abs(a)-.55,np.abs(b)-r*.7),np.maximum(np.abs(b)-.55,np.abs(a)-r*.7));return np.maximum(d,-np.maximum(fe,.35-h))
        add(w,j,'metal',g,q-r-2,q+r+2,.42,cor_)
def anel(x,y,z,c,r,R): return np.sqrt((np.sqrt((x-c[0])**2+(y-c[1])**2)-R)**2+(z-c[2])**2)-r
def corpo(w):
    p=C[w];W=p['w'];B=p['body'];ED=w=='ed';PL='feltro' if ED else 'plastico'
    # ---------------- tronco com barriga almofadada
    top=538;bot=338;meio=(top+bot)/2
    def wid(z): return np.interp(z,[bot,bot+24,bot+64,top-45,top],[73,75,73.5,61,50]).astype(F)*W
    bw,bz0,bz1=56*W,bot+13,top-(14 if not ED else 26)
    def pan(x,z):
        k=np.interp(z,[bz0,bz1],[1,.86])
        if w=='lily':k=k*(1-.075*np.exp(-((z-meio-14)/30)**2))
        return (np.abs(x/(bw*k))**4.6+np.abs((z-(bz0+bz1)/2)/((bz1-bz0)/2))**4.6)**(1/4.6)-1
    def liso(x,y,z):
        a=wid(z);d=((np.abs(x)/a)**2.8+(np.abs(y)/(a*.72+6))**2.5)**(1/2.7);d=(d-1)*a*.75
        return smax(d,np.abs(z-meio)-(top-bot)/2,14)
    hx_,hz0,hz1=36*W,388,494 # tampa das costas
    def tampa(x,z): return np.maximum(np.abs(x)-hx_,np.abs(z-(hz0+hz1)/2)-(hz1-hz0)/2)
    def tr(x,y,z):
        d=liso(x,y,z);u=pan(x,z);q=u*50;s=np.clip(-q/7,0,1);s=s*s*(3-2*s)
        fr=d-s*(2.2+(3.4 if ED else 5.4)*(1-np.clip(u+1,0,1)**2))+1.7*np.exp(-(q/1.7)**2)
        t=tampa(x,z);tz=sulco(sulco(d,t,1.1,1.8),x,1.,np.where(t>0,.9,0))-np.where(t<0,.8,0);return np.where(y<0,fr,tz)
    t,h=rasgo(w,tr,1.42)
    if ED:
        aberto=t
        def t(x,y,z): # a barriga não rasgou
            d=tr(x,y,z);return np.where((y<0)&(pan(x,z)*50<-6),np.maximum(d,-(d+6.5)),aberto(x,y,z))
    ex=lambda o,x,y,z:mix(o,np.where(y<-5,.5-pan(x,z)*50/1.4,0),p['belly'])
    def ct(x,y,z):
        o=ex(paint(w,B,x,y,z),x,y,z)
        if h is None:return o
        b=((y<0)&(pan(x,z)*50<-6))[...,None];d=tr(x,y,z);return np.where(b,mix(o,(-1.6-d)/1.2,(30,20,16)),h(o,x,y,z))
    add(w,'tronco',PL,t,(-88,-76,bot),(88,72,top),1.3,ct)
    parafusos(w,'tronco',tr,[((a*(hx_-6),20,c),(0,1,0)) for a in(-1,1) for c in(hz0+6,hz1-6)])
    add(w,'tronco','metal',lambda x,y,z:np.minimum(np.minimum(anel(x,y,z,(0,2,top),3.2,25),anel(x,y,z,(0,2,top+4),2.4,21)),np.minimum(cap(x,y,z,(-20,0,bot),(-20,0,bot-12),5),cap(x,y,z,(20,0,bot),(20,0,bot-12),5))),(-32,-30,bot-20),(32,34,top+9),1.4,ACO2)
    if ED: # costelas e coluna, vistas pelos rasgos
        def cost(x,y,z):
            d=np.minimum(cap(x,y,z,(0,14,bot+4),(0,14,top-6),8),np.minimum(cap(x,y,z,(-22,4,bot+4),(-30,2,top-20),4),cap(x,y,z,(22,4,bot+4),(30,2,top-20),4)))
            for i in range(6):
                zi=bot+26+i*28;a=wid(zi)-16;q=np.sqrt((x/a)**2+(y/(a*.72-2))**2);d=np.minimum(d,np.sqrt(((q-1)*a*.75)**2+(z-zi+np.abs(x)*.12)**2)-3)
            return d
        add(w,'tronco','metal',cost,(-72,-56,bot+3),(72,56,top-4),1.6,lambda x,y,z:mix(col(x.shape,ACO),noise(x,y,z,30,1)*.8,(96,58,38)))
    # ---------------- quadril
    def pe(x,y,z):
        d=smax(sup(x,y,z,(0,0,306),(78*W,52,34),4),z-334,5)
        for s in(-1,1): d=smax(d,-(np.sqrt((x-s*60*W)**2+(z-226)**2)-59),5)
        d=sulco(d,np.where(y>0,x,9.),1.,.9);return smax(d,-smax(sup(x,y,z,(0,0,336),(70*W,44,12),4),322-z,2),2)
    t,h=rasgo(w,pe,1.3);add(w,'quadril',PL,t,(-84,-56,262),(84,56,342),1.3,cor(w,B,h,lambda o,x,y,z:mix(o,(1.2-smax(sup(x,y,z,(0,0,336),(70*W,44,12),4),322-z,2))/1.4,(20,15,17))))
    def qm(x,y,z):
        d=np.minimum(cap(x,y,z,(0,0,300),(0,0,350),24),np.minimum(cap(x,y,z,(-50*W,0,292),(50*W,0,292),13),cap(x,y,z,(-48*W,0,278),(48*W,0,278),8)))
        for k in range(4):d=np.minimum(d,anel(x,y,z,(0,0,328+k*6),2,25))
        return d
    add(w,'quadril','metal',qm,(-70,-32,265),(70,32,378),1.7,ACO2)
    if not ED:parafusos(w,'quadril',pe,[((s*66*W,0,316),(s,-.55,0)) for s in(-1,1)])
    # ---------------- rabos (só aparecem de costas)
    if w=='lola':add(w,'quadril','pelo',lambda x,y,z:sup(x,y,z,(0,62,308),(24,23,23),2)-noise(x,y,z,26,1)*1.1-noise(x,y,z,9,2)*.45,(-30,34,276),(30,92,338),1,(230,210,206))
    RAB=dict(lily=([(0,46,300),(2,70,288),(8,84,256),(13,82,214),(9,84,172),(-3,96,146)],[9,9.5,10,10,9.5,5]),cao=([(0,48,306),(0,66,314),(2,82,332),(4,88,356)],[11,11,9,4]),kiki=([(0,46,302),(1,60,290),(3,64,250),(4,62,212)],[6.5,5.5,4.6,4.2]),ed=([(0,44,310),(0,60,312),(0,70,300)],[14,13,6])).get(w)
    if RAB:
        from scipy.interpolate import CubicSpline
        n=len(RAB[0]);ts=np.linspace(0,n-1,18);Q=CubicSpline(range(n),RAB[0])(ts).astype(F);R=np.interp(ts,range(n),RAB[1])
        def rab(x,y,z):
            d=1e3
            for i in range(17):d=smin(d,cap(x,y,z,Q[i],Q[i+1],R[i],R[i+1]),2)
            if w=='lily': # segmentado, como as patas
                for i in(4,8,12):n_=Q[i+1]-Q[i-1];n_=n_/np.linalg.norm(n_);d=sulco(d,(x-Q[i][0])*n_[0]+(y-Q[i][1])*n_[1]+(z-Q[i][2])*n_[2],1.2,1.3)
            return d
        add(w,'quadril',PL,rab,Q.min(0)-16,Q.max(0)+16,1.1,cor(w,B,None,(lambda o,x,y,z:mix(o,(172-z)/6,p['pe'])) if w=='lily' else None))
        if w=='kiki':add(w,'quadril','pelo',lambda x,y,z:sup(x,y,z,(4,62,196),(10,10,21),2.2)-np.sin(np.arctan2(y-62,x-4)*9)*1.1,(-10,48,172),(18,76,220),.8,(84,48,30))
    for s,S in((-1,'E'),(1,'D')):
        hx=s*51*W
        # ---------------- pernas
        f,oc=tubo((hx,0,158),(hx*.99,0,292),[37,40.5,41.5,40.5,34],1.03,2.6,9,pontas=(1,0))
        cx=lambda x,y,z:smax(f(x,y,z),(z-289)+(-(x-hx)*s)*.42-3,8)
        t,h=rasgo(w,cx);add(w,'coxa'+S,PL,t,(hx-48,-48,156),(hx+48,48,296),1.3,cor(w,B,h or oc))
        def jo(x,y,z):
            d=np.minimum(sup(x,y,z,(hx,0,154),(22,18,14),2),cap(x,y,z,(hx-20,0,154),(hx+20,0,154),9));d=np.minimum(d,np.minimum(anel(x,y,z,(hx,0,164),2.4,17),anel(x,y,z,(hx,0,144),2.4,17)));return np.minimum(d,cap(x,y,z,(hx,0,126),(hx,0,190),11))
        add(w,'coxa'+S,'metal',jo,(hx-31,-22,112),(hx+31,22,204),1.2,ACO)
        g,oc2=tubo((hx,0,43),(hx,0,150),[40.5,42.5,41.5,39,35.5],1.,2.6,9)
        t,h=rasgo(w,g,1.2);add(w,'canela'+S,PL,t,(hx-48,-46,41),(hx+48,46,152),1.3,cor(w,B,h or oc2))
        if ED:
            for J,a,b in(('coxa',172,278),('canela',56,140)):
                def osso(x,y,z):
                    d=np.minimum(cap(x,y,z,(hx,0,a),(hx,0,b),9),np.minimum(cap(x,y,z,(hx-15,-10,a+6),(hx-15,-10,b-6),3.2),cap(x,y,z,(hx+14,-12,a+6),(hx+14,-12,b-6),2.6)))
                    for q in(.2,.5,.8):d=np.minimum(d,sup(x,y,z,(hx,-2,a+(b-a)*q),(21,18,4),3))
                    return d
                add(w,J+S,'metal',osso,(hx-28,-26,a-12),(hx+28,24,b+12),1.4,lambda x,y,z:mix(col(x.shape,ACO),noise(x,y,z,26,1)*.8,(96,58,38)))
        add(w,'pe'+S,'metal',lambda x,y,z:np.minimum(cap(x,y,z,(hx,0,30),(hx,0,58),22),anel(x,y,z,(hx,0,49),2.6,24)),(hx-30,-30,4),(hx+30,30,84),1.5,ACO2)
        fx=hx+s*4;tt=(-15.5,15.5) if w=='kiki' else (-27,0,27);tr_=21 if w=='kiki' else 16.5
        def pé(x,y,z):
            d=smax(sup(x,y,z,(fx,-4,10),(44,44,36),2.4),-z,3);toe=1e3
            for q in tt: toe=smin(toe,smax(sup(x,y,z,(fx+q,-47+abs(q)*.2,13),(tr_,35,30),2.15),-z,4),1.6)
            d=smin(d,toe,4);d=sulco(d,z-5.5,1.,.8);return smax(d,-smax(np.sqrt((x-hx)**2+y**2)-30,39-z,2),2.5)
        def cp(x,y,z):
            o=paint(w,p['body'],x,y,z)
            if w in('lily','kiki'):o=mix(o,(-y-24)/1.6,p['pe'])
            if ED:
                for q in tt:o=mix(o,(16-np.sqrt((x-fx-q)**2+(y+80)**2+(z-15)**2))/2,(38,30,30))
            o=mix(o,np.where((np.sqrt((x-hx)**2+y**2)<30.5)&(z<46)&(z>36),1.,0),(20,15,17));return mix(o,(4.2-z)/1.2*.75,(44,36,36))
        add(w,'pe'+S,PL,pé,(fx-48,-86,0),(fx+48,44,50),1.1,cp)
        # ---------------- braços
        sh=(s*82*W+(s*4 if ED else 0),0,516);el=(sh[0]+s*20,0,404);wr=(sh[0]+s*33,-3,312);Bb=B if not ED else (138,90,50)
        def om(x,y,z):
            d=smax(sup(x,y,z,(sh[0],0,515),(30,37,29),2.3),507-(x-sh[0])*s*.28-z,5);return smax(d,-smax(sup(x,y,z,(sh[0],0,508),(24,31,24),2.3),z-524,3),2)
        t,h=rasgo(w,om,1.7,5);add(w,'ombro'+S,PL,t,(sh[0]-33,-39,492),(sh[0]+33,39,547),1.1,cor(w,B if not ED else (152,98,54),h,lambda o,x,y,z:mix(o,(1.2-smax(sup(x,y,z,(sh[0],0,508),(24,31,24),2.3),z-524,3))/1.4,(20,15,17))))
        if not ED:parafusos(w,'ombro'+S,om,[((sh[0]+s*8,0,524),(s*.55,-1,.35))],3.2)
        add(w,'ombro'+S,'metal',lambda x,y,z:np.minimum(np.minimum(cap(x,y,z,(sh[0]-s*34,0,505),(sh[0]+s*2,0,505),12),sup(x,y,z,(sh[0]+s*3,0,500),(18,18,15),2)),cap(x,y,z,(sh[0]-s*24,-17,503),(sh[0]-s*4,-17,503),2.4)),(sh[0]-52,-24,480),(sh[0]+52,22,522),1.3,ACO2)
        if not(ED and s>0):
            f,oc=tubo((sh[0]+s*2,0,502),(el[0],0,el[2]+8),[27,30.5,30.5,27.5],1.05,2.5,8,5,14)
            t,h=rasgo(w,f);add(w,'braco'+S,PL,t,(min(sh[0],el[0])-37,-37,403),(max(sh[0],el[0])+37,37,507),1.2,cor(w,Bb,h or oc))
            add(w,'braco'+S,'metal',lambda x,y,z:np.minimum(np.minimum(sup(x,y,z,(el[0],0,el[2]),(16,16,13),2),cap(x,y,z,(el[0],-16,el[2]),(el[0],16,el[2]),6)),np.minimum(cap(x,y,z,(el[0]+s*3,0,el[2]-22),(el[0]-s*6,0,el[2]+34),8),np.minimum(anel(x,y,z,(el[0],0,el[2]+9),2,13),anel(x,y,z,(el[0],0,el[2]-9),2,13)))),(el[0]-20,-25,370),(el[0]+20,25,452),1.,ACO)
            f,oc=tubo((el[0]+s*1,0,el[2]-8),(wr[0],wr[1],wr[2]+6),[24.5,28.5,27.5,22],1.05,2.5,8,5,13)
            t,h=rasgo(w,f,.62 if ED else 1.2);add(w,'antebraco'+S,PL,t,(min(wr[0],el[0])-34,-35,313),(max(wr[0],el[0])+34,33,402),1.2,cor(w,Bb,h or oc))
            def osa(x,y,z):
                d=np.minimum(cap(x,y,z,(el[0],0,el[2]-4),wr,6.5),anel(x,y,z,(wr[0],wr[1],wr[2]+3),2,12))
                if ED:
                    for q in np.linspace(.12,.9,8):d=np.minimum(d,sup(x,y,z,tuple(np.array(el)*(1-q)+np.array(wr)*q),(10,10,2.6),2.4))
                return d
            add(w,'antebraco'+S,'metal',osa,(min(wr[0],el[0])-15,-19,298),(max(wr[0],el[0])+15,15,414),1.,ACO)
            # mão: palma de luva, dedos em gomos com pino no meio
            hc=(wr[0],wr[1]-1,wr[2]-26)
            def pal(x,y,z):
                d=sup(x,y,z,hc,(17.5,24,28),2.4);d=smin(d,cap(x,y,z,(hc[0]-s*8,hc[1]-17,hc[2]+6),(hc[0]-s*15,hc[1]-24,hc[2]-9),9,8.4),5)
                for yy in(-15,0,15):d=smin(d,cap(x,y,z,(hc[0]+s*3,hc[1]+yy,hc[2]-14),(hc[0]+s*1,hc[1]+yy,hc[2]-27),8.6,8.4),3)
                return smax(d,z-wr[2]+1,4)
            add(w,'mao'+S,PL,pal,(hc[0]-30,hc[1]-38,hc[2]-40),(hc[0]+30,hc[1]+30,wr[2]+2),.9,cor(w,p['luva']))
            G=[]
            for i,yy in enumerate((-15,0,15)):
                a=(hc[0]+s*1,yy+hc[1],hc[2]-31);b=(hc[0]-s*2,yy*1.05+hc[1],hc[2]-43);c=(hc[0]-s*8,yy*1.04+hc[1],hc[2]-52);e=(hc[0]-s*15,yy*1.0+hc[1],hc[2]-58);G+=[(a,b,7.8,7.5),(c,e,7.2,6.2)]
            G+=[((hc[0]-s*18,hc[1]-25.5,hc[2]-17),(hc[0]-s*20,hc[1]-26,hc[2]-23),7.6,7.3),((hc[0]-s*21.5,hc[1]-26,hc[2]-31),(hc[0]-s*21.5,hc[1]-25,hc[2]-37),7,6)]
            def dedos(x,y,z):
                d=1e3
                for a,b,q,r in G:d=np.minimum(d,cap(x,y,z,a,b,q,r))
                for k in range(0,8,2): # fresta entre os gomos
                    a=(np.array(G[k][1])+np.array(G[k+1][0]))/2;n=np.array(G[k+1][0])-np.array(G[k][1]);n=n/np.linalg.norm(n);r=np.sqrt((x-a[0])**2+(y-a[1])**2+(z-a[2])**2);d=d+1.5*np.exp(-(((x-a[0])*n[0]+(y-a[1])*n[1]+(z-a[2])*n[2])/.9)**2)*np.exp(-(r/8.5)**4)
                return d
            def cd(x,y,z):
                o=paint(w,p['dedo'],x,y,z)
                if w in('kiki','ed'):
                    for k in range(1,8,2):e=G[k][1];o=mix(o,(5.4-np.sqrt((x-e[0]+s*3)**2+(y-e[1])**2+(z-e[2]+3)**2))/1.2,(62,40,31) if w=='kiki' else (38,30,30))
                return o
            add(w,'mao'+S,PL,dedos,(hc[0]-40,hc[1]-38,hc[2]-68),(hc[0]+40,hc[1]+26,hc[2]-8),.8,cd)
        else: # braço só de endoesqueleto
            fer=lambda x,y,z:mix(col(x.shape,ACO),noise(x,y,z,24,1)*.8,(104,62,40))
            A=(sh[0]+4,0,500);E_=(sh[0]+30,0,398);H_=(sh[0]+58,-6,300)
            def e1(x,y,z):
                d=np.minimum(cap(x,y,z,A,E_,5.5),cap(x,y,z,(A[0]+8,6,A[2]-8),(E_[0]+9,6,E_[2]+8),2.3));d=np.minimum(d,cap(x,y,z,(A[0]-8,-5,A[2]-8),(E_[0]-8,-5,E_[2]+8),2.3))
                for t in np.linspace(.14,.86,7):d=np.minimum(d,sup(x,y,z,tuple(A[i]+(E_[i]-A[i])*t for i in range(3)),(12.5,10.5,2.8),3))
                return np.minimum(d,np.minimum(sup(x,y,z,E_,(14,13,12),2.3),cap(x,y,z,(E_[0],-16,E_[2]),(E_[0],16,E_[2]),6)))
            add(w,'bracoD','metal',e1,(sh[0]-18,-24,380),(sh[0]+50,24,510),.9,fer)
            def e2(x,y,z):
                d=np.minimum(cap(x,y,z,E_,H_,5),cap(x,y,z,(E_[0]+11,0,E_[2]-8),(H_[0]+11,-6,H_[2]+10),2.4));d=np.minimum(d,cap(x,y,z,(E_[0]-11,0,E_[2]-8),(H_[0]-9,-6,H_[2]+10),2.4))
                for t in np.linspace(.16,.9,8):d=np.minimum(d,sup(x,y,z,tuple(E_[i]+(H_[i]-E_[i])*t for i in range(3)),(14.5-t*2,10,2.4),3))
                return d
            add(w,'antebracoD','metal',e2,(E_[0]-18,-22,288),(H_[0]+20,16,405),.9,fer)
            def e3(x,y,z):
                d=sup(x,y,z,(H_[0],H_[1],H_[2]-6),(12,17,10),3)
                for yy in(-13,0,13):
                    a=(H_[0]+1,H_[1]+yy,H_[2]-12);b=(H_[0]+3,H_[1]+yy*1.2,H_[2]-38);c=(H_[0]-7,H_[1]+yy*1.2,H_[2]-60)
                    d=np.minimum(d,np.minimum(cap(x,y,z,a,b,3.6,3.2),np.minimum(cap(x,y,z,b,c,3.2,1.6),sup(x,y,z,b,(5,5,5),2))))
                return np.minimum(d,cap(x,y,z,(H_[0]-6,H_[1]-14,H_[2]-8),(H_[0]-24,H_[1]-20,H_[2]-34),3.4,2))
            add(w,'maoD','metal',e3,(H_[0]-32,-34,225),(H_[0]+20,20,310),.9,fer)
            for i,(cc,r) in enumerate((((120,24,24),2),((36,36,40),2.2),((40,52,110),1.8))): # fios soltos no ombro
                P=np.array([(A[0]-6+i*7,-8+i*5,A[2]+2),(A[0]+4+i*8,-16+i*3,A[2]-30-i*8),(E_[0]-6+i*7,-13+i*4,E_[2]+24-i*9)],F);Q=[(1-t)**2*P[0]+2*t*(1-t)*P[1]+t*t*P[2] for t in np.linspace(0,1,9)]
                add(w,'bracoD','fosco',lambda x,y,z:np.min(np.broadcast_arrays(*[cap(x,y,z,a,b,r) for a,b in zip(Q[:-1],Q[1:])]),0),np.min(Q,0)-4,np.max(Q,0)+4,.8,cc)
    # ---------------- pescoço
    ez=p['eye']
    if w=='kiki':
        def pk(x,y,z):
            d=limb(x,y,z,(-4,0,530),(-6,12,716),[37,34,32,30],1.0,2.3,6);return sulco(d,np.where(y>0,x+5,9.),1.,.8)
        add(w,'pescoco',PL,pk,(-46,-42,525),(40,50,722),1.3,cor(w,B,None,lambda o,x,y,z:mix(o,np.where((y<16)&(np.abs(x+5)<27),(z-ez+91)/3,0),(18,8,9)))) # o topo aparece no fundo da boca
    else:
        def pm(x,y,z):
            d=np.minimum(cap(x,y,z,(0,4,520),(0,4,ez-50),13),np.minimum(cap(x,y,z,(-19,-4,525),(-19,-4,ez-60),3.6),cap(x,y,z,(19,-4,525),(19,-4,ez-60),3.6)))
            for q in np.arange(540,ez-56,8.5):d=np.minimum(d,anel(x,y,z,(0,4,q),2.6,14))
            return d
        add(w,'pescoco','metal',pm,(-26,-18,515),(26,26,ez-30),1.2,ACO2)
    # ---------------- gravatas
    if w=='lola': add(w,'tronco','cetim',lambda x,y,z:laco(x,y,z,(3,-50,531),45,21,12),(-48,-72,503),(54,-28,560),.9,(98,52,172))
    if ED: add(w,'tronco','pano',lambda x,y,z:laco(x,y,z,(0,-50,520),38,18.5,10),(-44,-68,494),(44,-32,546),.9,(38,34,37))
    if w=='cao':
        add(w,'tronco','cetim',lambda x,y,z:laco(x,y,z,(0,-47,536),37,13,10),(-42,-64,516),(42,-28,556),.9,(172,26,32))
        T=[(-9,530),(9,530),(12,500),(21,412),(4,388),(-15,412),(-12,500)]
        yb=lambda z:np.interp(z,[388,410,450,490,530],[62.5,65.5,67,63.5,50]).astype(F)
        def grav(x,y,z): return plate(x,y+yb(z),z,T,0,3,2.5,.3)+.7*np.exp(-((z-506-x*.6)/1.6)**2)
        add(w,'tronco','cetim',grav,(-20,-78,384),(26,-40,534),.9,(184,28,36))
def laco(x,y,z,c,R,H,T=9,rot=0):
    """laço com nó apertado e pregas saindo do centro"""
    ca,sa=np.cos(rot),np.sin(rot);X=(x-c[0])*ca+(z-c[2])*sa;Z=-(x-c[0])*sa+(z-c[2])*ca;Y=y-c[1];a=np.abs(X);u=np.clip(a/R,0,1.05)
    h=H*np.interp(u,[0,.16,.45,.82,1.],[.30,.36,.72,1.,.95]).astype(F);th=T*np.interp(u,[0,.3,.65,1.],[.45,.8,1.,.72]).astype(F)
    d=((np.abs(Z)/h)**2.8+(np.abs(Y)/th)**2.2)**(1/2.5);d=(d-1)*th*.8;an=Z/h
    d=d+(np.exp(-((an-.34)/.13)**2)+np.exp(-((an+.30)/.13)**2)+.6*np.exp(-((an-.02)/.1)**2))*1.9*np.clip(1-u*.95,0,1)*np.clip(u*5-.4,0,1);d=d-1.1*np.exp(-((a-R+2.5)/1.8)**2)
    d=smax(d,a-R-np.abs(an)*2.5,3.5)
    return smin(d,sup(X,Y,Z,(0,-T*.35,0),(H*.36,T*.9,H*.42),2.5)+.5*np.cos(X*1.1)*np.exp(-(X/7)**2),1.)
def curva(P,n=14):
    from scipy.interpolate import CubicSpline
    P=np.array(P,F);return CubicSpline(range(len(P)),P)(np.linspace(0,len(P)-1,n)).astype(F)
def fita(x,y,z,Q,R,k=1.5,sy=1.):
    d=1e3
    for i in range(len(Q)-1):d=smin(d,cap(x,y,z,Q[i],Q[i+1],R[i],R[i+1],sy),k)
    return d
def palpebras(w,n,s,q,k,p):
    """duas meias cascas que giram no centro do olho. Deitadas para trás, somem dentro do crânio; girando, fecham o olho de verdade"""
    def casca(r0,th,ang,sg):
        a=np.radians(ang);sn,cs=np.sin(a),np.cos(a)
        def f(x,y,z):
            r=np.sqrt((x-q)**2+(y-OY)**2+(z-k)**2);b=-((y-OY)*sn+(z-k)*cs*sg+1.);return smax(np.abs(r-r0)-th-.6*np.exp(-(b/1.7)**2),b,1.5)
        def c(x,y,z):return mix(col(x.shape,p['palp']),(1.6-((y-OY)*sn+(z-k)*cs*sg+1.))/1.6,PT)
        return f,c
    f,c=casca(21.9,.95,35,1);add(w,'palp'+n,'palpebra',f,(q-24,OY-24,k-18),(q+24,OY+24,k+24),.6,c)
    f,c=casca(20.2,.6,40,-1);add(w,'palp2'+n,'palpebra',f,(q-22,OY-22,k-22),(q+22,OY+22,k+18),.6,c);JUNTAS['palp2'+n]=(q,OY,k)
    m=dict(lily=4,lola=3,kiki=2,cao=2)[w];L=[] # cílios presos na beirada da pálpebra de cima: descem junto na piscada
    for i in range(m):
        dx=9.5+i*3.3;h=np.sqrt(22.6**2-dx**2);y,z=OY-h*np.cos(np.radians(33)),k+h*np.sin(np.radians(33));l=1-.1*i
        L.append(curva([(q+s*dx,y+1,z+.5),(q+s*(dx+4.5*l),y-6.5,z+1.5-i*.4),(q+s*(dx+11.5*l),y-9.5+i*.8,z+7.5*l-i*1.2)],8))
    A=np.concatenate(L);add(w,'palp'+n,'preto',lambda x,y,z:np.min(np.broadcast_arrays(*[fita(x,y,z,Q,np.linspace(1.6,.35,8),.4) for Q in L]),0),A.min(0)-3,A.max(0)+3,.45,(20,14,20))
def cabeca(w):
    p=C[w];rx=p['rx'];G=w=='kiki';ED=w=='ed';ex=25;mw=31 if G else 36;lower=-60 if G else -53;H='cabeca';PL='feltro' if ED else 'plastico';OC=[(-ex,0),(ex,0)];jx=1 if G else 0
    # ---------------- crânio: testa, máscara dos olhos, bochechas
    def crania(x,y,z):
        d=sup(x,y,z,(0,12,-6),(rx,55,58),2.5)
        d=smin(d,sup(x,y,z,(0,-23,4),(rx-14,23,28),2.4),14)
        if not G:
            d=smin(d,sup(x,y,z,(0,16,-42),(rx+(5 if w=='lily' else 3),47,32),2.4),12)
            for s in(-1,1):d=smin(d,sup(x,y,z,(s*42,-12,-36),(24,26,23),2),12)
        else: d=smin(d,sup(x,y,z,(-1,14,-34),(rx+5,46,34),2.3),12)
        for s in(-1,1):d=smin(d,cap(x,y,z,(s*12,-36,27),(s*37,-29,25),5.5,4.5),10) # arcada
        return d
    def muz(x,y,z):
        if G: m=sup(x,y,z,(1,-48,-36),(36,40,27),2.25)
        else: m=smin(sup(x,y,z,(-20.5,-47,-33),(24.5,33,23),2.12),sup(x,y,z,(20.5,-47,-33),(24.5,33,23),2.12),2.4)
        return smax(m,lower-z,5)
    def cavidade(x,y,z): return smax(sup(x,y,z,(0,-30,-78),(mw+3.5,48,40),3),z-lower,1.5)
    def soc(x,y,z,q,k): return sup(x,y,z,(q,-46,k),(21,25,21.6),2)
    def cab(x,y,z):
        d=smin(crania(x,y,z),muz(x,y,z),10);d=smax(d,-cavidade(x,y,z),2.5)
        for q,k in OC:
            r=np.sqrt((x-q)**2+(z-k)**2);d=d-np.where(y<-10,1.5*np.exp(-((r-24)/3.)**2),0)*np.clip((z-k+12)/14,0,1);d=smax(d,-soc(x,y,z,q,k),2.4) # beirada da órbita
        m=np.where(z>16,sulco(0,x-(2 if w=='lily' else 0),.9,1.5),0) if w!='cao' else 0
        d=d+np.where(y>12,sulco(0,x,1.,1.3),m)+(sulco(0,y-14,.9,.9) if not ED else 0)
        if ED: d=d+np.clip(noise(x,y,z,16,0)-.9,0,1)*2.6
        return d
    furo=lambda x,y,z:1.75-noise(x*1.3,y,z,40,2)-.4*noise(x,y,z,11,0)
    def cabF(x,y,z):
        d=cab(x,y,z)
        if ED:d=np.maximum(d,-np.where((y>-4)|(z>30),np.maximum(furo(x,y,z)*14,-6-d),1e3))
        return d
    def cc(x,y,z):
        o=paint(w,p['face'],x,y,z);mm=muz(x,y,z);o=mix(o,(2.6-mm)/2.2,p['muz'])
        if w=='cao': o=mix(o,np.where((y<0)&(mm>1),(1-np.maximum(np.abs(x)/(6.4+np.clip(z-14,0,20)*.14),np.abs(z-6)/30))*6,0),(228,160,102))
        if w=='kiki': o=mix(o,np.where(y<-14,(1-np.sqrt((x/44)**2+((z-2)/30)**2))*2.4,0),p['face'])
        for q,k in OC:
            sc=soc(x,y,z,q,k);r=np.sqrt((x-q)**2+((z-k-5)/1.12)**2)
            o=mix(o,np.where(y<-8,np.clip((36-r)/12,0,1)*np.clip((z-k+3)/12,0,1),0)*(.8 if w in('lily','lola') else .62),p['somb'])
            o=mix(o,np.where(y<-4,(np.interp(z-k,[-20,-8,4,14],[.7,.9,1.7,2.9])-sc)/1.3,0),PT)
        m=np.where((mm<3)&(y<-46),1.,0)
        if not G:o=mix(o,m*(1.6-np.abs(x))*1.2,PT)
        o=mix(o,(1.3-cavidade(x,y,z))/1.2,(12,8,9))
        if ED:o=mix(o,np.where((y>-4)|(z>30),(.16-furo(x,y,z))*9,0),(20,14,13))
        return o
    add(w,H,PL,cabF,(-rx-10,-94,-82),(rx+10,72,62),.85,cc)
    def sy(x,z,fun=cab):
        ys=np.arange(-110,40,.5,dtype=F);v=fun(np.full_like(ys,x),ys,np.full_like(ys,z));return float(ys[int(np.argmax(v<0))])
    if not ED:parafusos(w,H,cab,[((s*30,20,z_),(0,1,0)) for s in(-1,1) for z_ in(24,-34)]+[((s*rx,26,-20),(s,0,0)) for s in(-1,1)])
    else: # pontos na testa, costurados à mão
        def pts_(x,y,z):
            d=1e3
            for i,zz in enumerate((20,27,34,41)):a=sy(-6,zz+1.5)-.3;b=sy(6,zz-1)-.3;d=np.minimum(d,cap(x,y,z,(-6,a,zz+1.5),(6,b,zz-1),1.15))
            return d
        add(w,H,'fosco',pts_,(-9,-60,16),(9,-10,46),.45,(26,20,20))
    # ---------------- mandíbula: queixo fundo, com os lados subindo até a dobradiça
    bk=56 if G else 53
    def jin(x,y,z): return sup(x,y,z,(jx,-19,-56),(mw-5.5,bk-6.5,31.5),2.7)
    def jaw(x,y,z):
        o=sup(x,y,z,(jx,-21,-60),(mw+1.5,bk,36),2.7);rim=z-np.interp(y,[-78,-58,-34,-8,10,30],[-79,-78,-74,-62,-50,-47]).astype(F)
        d=smax(smax(o,-jin(x,y,z),2.5),rim,3.);d=smax(d,y-22,3);return d-1.2*np.exp(-((rim+3)/2.2)**2)*np.where(o>-3,1.,0)
    def cj(x,y,z):
        o=paint(w,p['muz'] if not ED else (128,84,56),x,y,z);return mix(o,(1.6-jin(x,y,z))/1.5,(58,14,20))
    add(w,'boca',PL,jaw,(-mw-5,-82,-100),(mw+7,28,-40),.8,cj)
    add(w,'boca','metal',lambda x,y,z:np.minimum(cap(x,y,z,(-mw+3,14,-56),(mw-3,14,-56),4.5),np.minimum(cap(x,y,z,(-mw+7,-10,-66),(-mw+7,16,-52),2.6),cap(x,y,z,(mw-7,-10,-66),(mw-7,16,-52),2.6))),(-mw-2,-16,-72),(mw+3,22,-46),1.,ACO)
    add(w,'boca','lingua',lambda x,y,z:sup(x,y,z,(jx,-31,-84),(20,34,7.5),2.3)+np.exp(-((x-jx)/2.2)**2)*1.8+noise(x,y,z,7,1)*.18,(jx-22,-68,-94),(jx+22,6,-74),.8,lambda x,y,z:mix(col(x.shape,(168,38,46)),(-y-44)/30,(196,66,70)))
    add(w,H,'preto',lambda x,y,z:sup(x,y,z,(0,14,-70),(mw,13,24),3),(-mw-2,-2,-96),(mw+2,30,-44),1.5,(5,4,5))
    # ---------------- gengiva e dentes
    ua,ub,ur=(25,40,29) if G else (30,31,29);la,lb,lr=(mw-6.5,28,bk-13)
    sup_=lambda t:(jx+ua*np.sin(t),-ub-ur*np.cos(t));inf_=lambda t:(jx+la*np.sin(t),-lb-(lr-6)*np.cos(t))
    lz=lambda y:float(np.interp(y,[-78,-58,-34,-8],[-81,-80,-76.5,-67]))
    def arco(fun,zf,r):
        Q=[(*fun(t),zf(fun(t)[1])) for t in np.linspace(-1.62,1.62,17)];return Q,lambda x,y,z:fita(x,y,z,Q,[r]*17,1.)
    gen=(118,38,46) if not ED else (62,32,30)
    Qa,fa=arco(sup_,lambda y:lower+3.4,4.4);add(w,H,'lingua',fa,np.min(Qa,0)-6,np.max(Qa,0)+6,.8,gen)
    Qb,fb=arco(inf_,lambda y:lz(y)-1.5,4.6);add(w,'boca','lingua',fb,np.min(Qb,0)-6,np.max(Qb,0)+6,.8,gen)
    dc=(236,226,206) if not ED else (196,170,124);dr=np.random.default_rng(len(w)+ord(w[1]))
    def dentes_(j,fun,zf,L,sg):
        D=[]
        for t,h,r in L:x,y=fun(t);D.append((x,y,zf(y),h*dr.uniform(.92,1.08),r,dr.normal(0,.08),t))
        def f(x,y,z):
            d=1e3
            for a,b,c,h,r,ro,t in D:
                Z=(z-c)*sg;X=x-a+Z*ro;q=np.interp(Z,[0,h*.6,h],[1.,.97,.74]).astype(F)
                ca,sa=np.cos(t),np.sin(t);u=X*ca-(y-b)*sa;v=X*sa+(y-b)*ca;d=np.minimum(d,sup(u/q,v/q,Z,(0,0,h*.42),(r,r*.82,h*.62),2.5)*.9)
            return d
        A=np.array([q[:3] for q in D]);add(w,j,'dente',f,A.min(0)-13,A.max(0)+13,.55,lambda x,y,z:mix(col(x.shape,dc),1-np.min([np.abs(z-q[2])+np.maximum(np.hypot(x-q[0],y-q[1])-7,0) for q in D],0)/5.5,(150,104,66)))
    U=[(-1.42,7,3.8),(-1.02,8.5,4.1),(-.64,7,3.9),(-.25,6,3.6),(.25,6,3.6),(.64,7,3.9),(1.02,8.5,4.1),(1.42,7,3.8)];Lo=[(-1.4,7.5,3.8),(-.98,8.5,4.1),(-.6,7,3.8),(-.2,6,3.5),(.2,6,3.5),(.6,7,3.8),(.98,8.5,4.1),(1.4,7.5,3.8)]
    if ED:U=[U[i] for i in(0,1,2,4,5,7)];Lo=[Lo[i] for i in(0,1,3,4,5,6)]
    dentes_(H,sup_,lambda y:lower-1,U,-1);dentes_('boca',inf_,lz,Lo,1)
    # ---------------- olhos, pálpebras, cílios, sobrancelhas, bochechas
    for n,(q,k) in zip('ED',OC):
        s=-1 if q<0 else 1
        if ED and s>0: # olho perdido: só a lente escura e o aro do esqueleto
            add(w,H,'lente',lambda x,y,z:np.sqrt((x-q)**2+(y+23)**2+(z-k)**2)-17.2,(q-19,-42,k-19),(q+19,-4,k+19),.9,(13,12,14))
            add(w,H,'metal',lambda x,y,z:np.minimum(np.sqrt((np.sqrt((x-q)**2+(z-k)**2)-8)**2+(y+38.6)**2)-1.1,sup(x,y,z,(q,-40.,k),(2.6,1.6,2.6),2)),(q-11,-44,k-11),(q+11,-34,k+11),.5,(44,37,36))
        else:
            PARTS.append((w,'olho'+n,'olho',np.array([q,OY,k],F),19.2,np.array(p['olho'],F)/255))
            if w in VIVOS:palpebras(w,n,s,q,k,p)
            cut=13. if not ED else 1.
            def pl(x,y,z): # pálpebra grossa, com a beirada arredondada
                r=np.sqrt((x-q)**2+(y-OY)**2+(z-k)**2);b=k+cut-(x-q)*s*(.10 if not ED else -.06)-z+(y-OY+15)*-.12;return smax(np.abs(r-20.9)-1.3-.55*np.exp(-(b/1.6)**2),b,1.5)
            if w not in VIVOS:add(w,'palp'+n,'fosco' if ED else 'palpebra',pl,(q-24,OY-24,k-10),(q+24,OY+24,k+24),.6,lambda x,y,z:mix(col(x.shape,p['palp']),(k+cut-(x-q)*s*.1-z+(y-OY+15)*-.12+2.6)/1.4,PT))
        if not ED and w not in VIVOS: # cílios curvos, saindo do canto de fora
            m=dict(lily=4,lola=3,kiki=2,cao=2)[w];L=[]
            for i in range(m):
                a=(q+s*(12.5+i*2.),0,k+13.5-i*3.4);ya=sy(a[0],a[2],crania)-.8;l=1-.12*i;L.append(curva([(a[0],ya+1,a[2]),(a[0]+s*5.5*l,ya-1.6,a[2]+1.5-i*.5),(a[0]+s*11*l,ya-.5,a[2]+6.5-i*1.7)],7))
            A=np.concatenate(L);add(w,H,'preto',lambda x,y,z:np.min(np.broadcast_arrays(*[fita(x,y,z,Q,np.linspace(1.6,.35,7),.4) for Q in L]),0),A.min(0)-3,A.max(0)+3,.45,(20,14,20))
        Q=curva([(q-s*13,28.5),(q-s*3,33),(q+s*8,32),(q+s*18.5,25)] if not ED else [(q-s*12,25),(q-s*3,29),(q+s*7,30),(q+s*17,26)],15);Q=np.array([(a,sy(a,b,crania)-.6,b) for a,b in Q],F)
        if w in VIVOS: # peça grossa, com o fundo enterrado na testa: pode subir e inclinar sem abrir vão
            JUNTAS['sobr'+n]=tuple(Q[7]);Rs=np.interp(np.linspace(0,1,15),[0,.12,.45,1],[3.1,4.3,4.1,1.8]);Q2=Q+np.array((0,7,0),F)
            add(w,'sobr'+n,'sobr',lambda x,y,z:np.minimum(fita(x,y,z,Q,Rs,1.2),fita(x,y,z,Q2,Rs*.9,1.2,2.))+.16*np.sin((x*s*.8+z)*2.1),Q.min(0)-7,Q2.max(0)+9,.55,p['sobr'])
        else:
            add(w,H,'sobr',lambda x,y,z:fita(x,y,z,Q,np.interp(np.linspace(0,1,15),[0,.12,.45,1],[2.7,3.7,3.5,1.5]),1.2)+.16*np.sin((x*s*.8+z)*2.1),Q.min(0)-6,Q.max(0)+6,.55,p['sobr'])
        cx_=s*(rx-2);cz=-34 if not G else -36
        B_='boch'+n if w in VIVOS else H
        if w in VIVOS:JUNTAS[B_]=(cx_,-20,cz)
        add(w,B_,'brilho' if not ED else PL,lambda x,y,z:sup(x,y,z,(cx_,-25,cz),(14.5,15,16),2),(cx_-16,-42,cz-18),(cx_+16,-8,cz+18),.8,p['bochecha'])
        if not ED:
            u,v=.72,.69;add(w,B_,'metal',lambda x,y,z:np.sqrt((np.sqrt(((x-cx_)*v+(y+25)*u*s)**2+(z-cz)**2)-14.2)**2+((x-cx_)*s*u-(y+25)*v-3.2)**2)-1.1,(cx_-18,-44,cz-18),(cx_+18,-6,cz+18),.6,(120,112,116))
    if G:
        yn=[sy(a,-26) for a in(-10,12)];add(w,H,'preto',lambda x,y,z:np.minimum(sup(x,y,z,(-10,yn[0]+.8,-26),(4.4,2.2,3.4),2),sup(x,y,z,(12,yn[1]+.8,-26),(4.4,2.2,3.4),2)),(-16,-96,-32),(18,-60,-20),.5,(22,10,8))
    else:
        k=.78 if w=='lily' else 1;ny=sy(0,-20)-1
        def nariz(x,y,z):
            d=smin(sup(x,y,z,(0,ny,-15),(17*k,11.5,8.5*k),2.4),sup(x,y,z,(0,ny+1,-21.5),(8.5*k,8.5,7.5*k),2),5)
            for s in(-1,1):d=smax(d,-sup(x,y,z,(s*8*k,ny-9,-19.5),(3.4*k,5,2.3*k),2),1.2)
            return d
        add(w,H,'brilho' if not ED else 'fosco',nariz,(-19,ny-14,-32),(19,ny+14,-4),.55,p['nariz'])
        P=[(-30,-24),(-23,-31),(-33,-33),(-21,-22),(-27,-39),(27,-22),(32,-29),(23,-32),(30,-38),(20,-24)];Q=[(a,sy(a,b)+.3,b) for a,b in P]
        add(w,H,'fosco',lambda x,y,z:np.min(np.broadcast_arrays(*[sup(x,y,z,q,(1.7,1.2,1.7),2) for q in Q]),0),np.min(Q,0)-3,np.max(Q,0)+3,.45,(58,32,30))
    # ---------------- orelhas, chifres e enfeites
    X0,Y0={'lily':(240,275),'lola':(480,241),'kiki':(1043,105),'ed':(1353,250)}.get(w,(0,0));im=lambda L:[(a-X0,Y0-b) for a,b in L]
    def chapa(P,y0,th,cor_,inner=None,ins=6,mat=PL,fundo=9,puff=.35,jo=H,curv=0.,n=3,ruim=0,q=.2):
        P=chaikin(P,n,q);lo=P.min(0);hi=P.max(0);mx=(lo[0]+hi[0])/2
        yc=lambda x:curv*((x-mx)/(hi[0]-lo[0])*2)**2
        def f(x,y,z):
            Y=y+yc(x);d=plate(x,Y,z,P,y0,th,5,puff)
            if inner is not None:d=smax(d,-smax(poly2(x,z,P)+ins,(Y-(y0-th+fundo-4)),4),2.5)
            if ruim:d=d+np.clip(noise(x,y,z,20,0)-.75,0,1)*1.1+np.clip(noise(x,y,z,9,2)-1.1,0,1)*.9
            return d
        def c(x,y,z):
            o=paint(w,cor_,x,y,z)
            if inner is not None:o=mix(o,np.where(y+yc(x)<y0,(-poly2(x,z,P)-ins+1.4)/1.8,0),inner)
            return o
        add(w,jo,mat,f,(lo[0]-6,y0-th-9-abs(curv),lo[1]-6),(hi[0]+6,y0+th+9+abs(curv),hi[1]+6),.85,c)
    if w=='cao':
        for s in(-1,1):
            pts=curva([(s*44,14,42),(s*62,10,55),(s*81,6,44),(s*93,1,16),(s*101,-4,-14),(s*104,-7,-37)],18);R=np.interp(np.linspace(0,5,18),range(6),[8,9.5,12.5,15.5,17,15])
            oj=lambda x,y,z:sulco(fita(x,y,z,pts,R,4,.8),np.where(np.abs(x)>62,y-np.interp(z,[-40,44],[-6,7]),9.),1.,.9)
            add(w,'orelha'+('E' if s<0 else 'D'),PL,oj,(min(s*28,s*124),-32,-58),(max(s*28,s*124),34,72),1.,lambda x,y,z:mix(col(x.shape,p['body']),(-z-12+noise(x,y,z,20,1)*4)/22,(112,56,30)))
        def ch(x,y,z):
            r=np.sqrt(x**2+(y-8)**2);zz=z-np.clip(np.abs(x)-20,0,30)**2*.012;br=smax(r-38,np.abs(zz-54)-2.6,2.2)-.9*np.exp(-((r-36.5)/2)**2)
            R=np.interp(z,[52,78,100],[23.4,23.2,26.]).astype(F);cr=smax(r-R,np.abs(z-77)-24,2.5);cr=smax(cr,-smax(r-R+4,97.5-z,1.5),1.2);cr=cr-1.2*np.exp(-((z-62)/4.6)**8);return smin(br,cr,3.5)
        add(w,H,'cetim',ch,(-42,-34,46),(42,50,104),.85,lambda x,y,z:mix(col(x.shape,(27,24,30)),np.where(np.sqrt(x**2+(y-8)**2)<28,(5-np.abs(z-62))/1.2,0),(150,26,36)))
    if w=='lola':
        def seg(c,r,a,inn,J,borda):
            ca,sa=np.cos(a),np.sin(a)
            def loc(x,z):X=x-c[0];Z=z-c[1];return X*ca+Z*sa,-X*sa+Z*ca
            def den(X,Z):return smax(np.abs(X)-(r[0]*(1-.05*Z/r[1])-6.5),np.abs(Z)-r[1]+7,5)
            def f(x,y,z):
                X,Z=loc(x,z);Y=y-10;d=sup(X/(1-.05*Z/r[1]),Y,Z,(0,0,0),(r[0],11,r[1]),3.6);q=den(X,Z);d=smax(d,-smax(q,Y+5.2,3),2.5)
                d=smin(d,smax(q+2.2,np.abs(Y+4.2)-2.6-2.6*np.clip(-q/12,0,1),2),1.2);return sulco(d,np.where(q>1.5,Y-1,9.),1.,.8)
            def g(x,y,z):
                X,Z=loc(x,z);return mix(col(x.shape,BR),np.where(y<9,(-den(X,Z)-.6)/1.2,0),inn)
            m=max(r)+12;add(w,J,PL,f,(c[0]-m,-5,c[1]-m),(c[0]+m,24,c[1]+m),1.,g)
        LI=(212,184,176);seg((-49,81),(22,33),.30,RO,'orelhaE',1);seg((-74,143),(24,33),.36,LI,'orelhaE2',1);seg((29,88),(24.5,32),-.04,RO,'orelhaD',1);seg((34,149),(26,32),-.02,LI,'orelhaD2',1)
        def pino(L): return lambda x,y,z:np.min(np.broadcast_arrays(*[cap(x,y,z,a,b,3) for a,b in L]+[sup(x,y,z,tuple((np.array(a)+np.array(b))/2),(4.6,4.6,1.8),3) for a,b in L]),0)
        add(w,H,'metal',pino([((-32,10,38),(-42,10,64)),((-42,10,34),(-52,10,60)),((24,10,42),(25,10,68)),((34,10,40),(34,10,68))]),(-60,2,30),(42,18,72),.8,ACO)
        add(w,'orelhaE','metal',pino([((-55,10,106),(-61,10,118)),((-65,10,104),(-71,10,116))]),(-78,2,98),(-48,18,124),.8,ACO);add(w,'orelhaD','metal',pino([((26,10,112),(27,10,124)),((37,10,112),(38,10,124))]),(18,2,106),(46,18,130),.8,ACO)
    if w=='lily':
        chapa([(-71,108),(-78,30),(-46,40),(-12,53),(-34,86)],10,8,BR,RO,7,puff=.3,curv=5,n=4,q=.17,jo='orelhaE');chapa([(87,96),(69,16),(48,32),(20,52),(50,84)],10,8,BR,RO,7,puff=.3,curv=5,n=4,q=.17,jo='orelhaD')
        JUNTAS.update(orelhaE=(-43,12,40),orelhaD=(44,12,40))
        for P in([(-55,2),(-90,3),(-60,-24)],[(-56,-18),(-84,-37),(-52,-44)],[(-54,30),(-82,25),(-62,-2)],[(56,2),(90,2),(62,-24)],[(56,-18),(86,-35),(52,-44)],[(54,28),(82,18),(62,-2)]):chapa(P,14,6,BR,puff=.8,n=4,q=.17)
        add(w,H,'cetim',lambda x,y,z:laco(x,y,z,(30,-10,62),37,23,13,-.38),(-14,-32,26),(74,14,100),.85,(214,40,116))
        L=[curva([(s*36,-66,a),(s*62,-64,a+(b-a)*.35+2.5),(s*94,-50,b)],8) for s in(-1,1) for a,b in((-26,-19),(-31,-33),(-37,-47))]
        add(w,H,'fosco',lambda x,y,z:np.min(np.broadcast_arrays(*[fita(x,y,z,Q,np.linspace(.8,.35,8),.2) for Q in L]),0),(-96,-70,-52),(96,-46,-14),.5,(196,180,190))
    if G:
        L1=[(-98,71),(-78,74),(-60,65),(-38,42),(-45,27),(-70,31),(-89,47)];L2=[(38,36),(60,53),(80,59),(101,55),(92,38),(75,23),(46,21)]
        for L in(L1,L2):chapa(L,16,7,p['face'],(202,118,72),7,puff=.45,curv=4)
        def oss(x,y,z):
            d=1e3
            for a,b,c in(((-26,10,38),(-28,10,74),(-29,10,84)),((27,10,38),(31,10,72),(32,10,81))):d=np.minimum(d,smin(smin(cap(x,y,z,a,b,8.5,6.4),sup(x,y,z,c,(12.8,12.8,12.2),2),4),anel(x,y,z,(a[0],a[1],46),2.2,8.),2))
            return d
        add(w,H,PL,oss,(-46,-8,36),(49,28,100),.9,lambda x,y,z:mix(col(x.shape,(104,60,42)),(z-72)/8,(84,46,32)))
        add(w,'pescoco','pelo',lambda x,y,z:fita(x,y,z,curva([(-3,36,545),(-4,37,600),(-5,37,660),(-6,37,712)],14),[4.2]*14,2,2.)+np.sin(z*.9)*1.3+noise(x,y,z,8,1)*.5,(-14,22,536),(6,56,722),1.,(92,52,32)) # crina
    if ED:
        q=lambda L:im([(1145+a/4,85+b/4) for a,b in L]);TA=(164,106,62)
        chapa(q([(35,250),(40,220),(60,165),(95,135),(140,133),(155,170),(165,250),(190,300),(235,305),(250,270),(262,200),(290,178),(325,185),(340,230),(335,310),(355,365),(400,370),(425,340),(435,285),(465,275),(490,300),(500,380),(560,395),(640,430),(690,465),(660,540),(610,545),(560,520),(470,510),(400,540),(310,545),(210,525),(140,480),(80,410),(45,330)]),14,7,TA,puff=.6,curv=7,n=2,ruim=1)
        chapa(q([(905,450),(960,375),(1010,345),(1060,335),(1070,290),(1058,225),(1075,203),(1105,205),(1125,235),(1125,270),(1165,285),(1205,270),(1212,225),(1195,130),(1215,102),(1250,98),(1275,130),(1290,190),(1315,210),(1355,205),(1365,150),(1358,60),(1385,30),(1420,40),(1460,90),(1500,170),(1512,250),(1500,330),(1450,395),(1370,440),(1300,460),(1100,455),(1030,490),(960,500)]),14,7,TA,puff=.6,curv=7,n=2,ruim=1)
        chapa(q([(388,580),(430,550),(490,535),(560,550),(640,570),(620,630),(540,660),(490,668),(440,645),(410,610)]),10,6,TA,(84,48,36),6,puff=.4,curv=3);chapa(q([(990,540),(1075,495),(1140,472),(1200,475),(1238,495),(1220,550),(1180,585),(1130,595),(1085,585),(1010,590)]),10,6,TA,(84,48,36),6,puff=.4,curv=3)
if __name__=='__main__':
    SAI=os.path.join(os.path.dirname(os.path.abspath(__file__)),'saida');os.makedirs(SAI,exist_ok=True)
    for w in(sys.argv[1].split(',') if len(sys.argv)>1 else list(C)):
        t=time.time();PARTS.clear();JUNTAS.clear();cabeca(w);corpo(w);p=C[w]
        pickle.dump((PARTS,dict(eye=p['eye'],roll=p['roll'],hx=p['hx'],w=p['w'],oy=OY,juntas=dict(JUNTAS))),open(os.path.join(SAI,w+'.pkl'),'wb'));print(w,len(PARTS),'peças',sum(len(q[4]) for q in PARTS if not np.isscalar(q[4])),'tris',round(time.time()-t,1),'s',flush=True)
