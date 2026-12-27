"""Modela a coruja destruída, em três versões. Só a A está no jogo; a B e a C ficam guardadas aqui.
  A "A que conta histórias": gorro de dormir, rosto pela metade, um olho morto, asa sem casca
  B "Cabeça virada": sem rosto, dentes de gente, feita para usar a cabeça de ponta-cabeça
  C "O ninho": pescoço comprido, bico partido, vários olhos
As peças ficam em volta da própria junta, na mesma unidade de modelar.py. Para trocar a versão do jogo:
  python modelar_coruja.py && python exportar_personagens.py coruja_b      (python modelar_coruja.py a: só a do jogo)
e aponte jogo/personagens/coruja.tscn para o modelo novo.
Saída: saida/coruja_a.pkl, coruja_b.pkl e coruja_c.pkl. As três saem sempre juntas porque dividem o sorteio."""
import os
from modelar import *
PARTS.clear();TAU=np.pi*2
BRN=(124,96,74);ESC=(58,46,42);CRE=(190,166,126);MET=(96,92,92);FER=(104,66,44)
def esc(u,v,w,h):
    """escamas de pena: devolve distância à borda (0 centro, 1 ponta) e um número por pena"""
    best=np.full(u.shape,.0,F);idn=np.zeros(u.shape,F);done=np.zeros(u.shape,bool);r0=np.floor(v/h)
    for k in(3,2,1,0,-1):
        r=r0+k;off=.5*np.mod(r,2);i=np.round(u/w-off);cx=(i+off)*w;cy=r*h
        d=np.sqrt(((u-cx)/(w*.60))**2+((v-cy)/(h*1.65))**2);m=(d<1)&(v<=cy+h*.2)&~done;best=np.where(m,d,best);idn=np.where(m,np.mod(i*7.3+r*3.1,1.),idn);done|=m
    return best.astype(F),idn
def barbas(u,v,w,h,e):
    """desenho da pena: haste clara no meio e barbas inclinadas, de 0 a 1"""
    r0=np.floor(v/h);best=np.full(u.shape,9.,F);best[:]=w
    for k in(3,2,1,0,-1):
        r=r0+k;off=.5*np.mod(r,2);cx=(np.round(u/w-off)+off)*w;cy=r*h;m=(np.sqrt(((u-cx)/(w*.60))**2+((v-cy)/(h*1.65))**2)<1)&(v<=cy+h*.2)&(best==w);best=np.where(m,u-cx,best)
    a=np.abs(best);return np.clip(1-a/1.6,0,1).astype(F),(.5+.5*np.sin((v+a*.9)*1.15)).astype(F)
def penugem(o,x,y,z,u,v,w,h,e):
    q,b=barbas(u,v,w,h,e);o=o*(1-.26*b*np.clip(1-q,0,1))[...,None];return mix(o,q*.55*(e<.9),CRE)
def P(j,mat,f,lo,hi,step,cf):add(WHO,j,mat,f,lo,hi,step,cf)
def fio(p,q,cai,r,j,cor,n=9,mat='fosco'):
    p=np.array(p,F);q=np.array(q,F);t=np.linspace(0,1,n);L=p+(q-p)*t[:,None];L[:,2]-=cai*4*t*(1-t);L[1:-1]+=rng.normal(0,abs(cai)*.05+1,(n-2,3))
    lo=L.min(0)-r-2;hi=L.max(0)+r+2
    def f(x,y,z):
        d=1e3
        for a,b in zip(L[:-1],L[1:]):d=np.minimum(d,cap(x,y,z,a,b,r))
        return d
    P(j,mat,f,lo,hi,max(1.1,r*.5),cor)
CORES=[(120,24,24),(28,28,30),(34,44,84),(130,100,34),(40,40,42),(86,20,22)]
def tronco(prof,alt,buraco,dano_,barriga=CRE):
    zs=np.linspace(0,alt,len(prof))
    def base(x,y,z):
        a=np.interp(z,zs,prof).astype(F);d=(((np.abs(x)/a)**2.3+(np.abs(y)/(a*.84))**2.3)**(1/2.3)-1)*a*.8;return smax(d,np.abs(z-alt/2)-alt/2,26)
    def uv(x,y):return np.arctan2(x,-y)*125
    def f(x,y,z):
        d=base(x,y,z);u=uv(x,y);u,zz=np.broadcast_arrays(u,z);e,i=esc(u,zz,40,30);d=d-(e**2.2)*5.5
        s=np.maximum(d,-(d+11))
        n=noise(x,y,z,120,1)+.45*noise(x,y,z,26,2)
        s=np.maximum(s,(n-dano_)*22)
        for c,r in buraco:
            h=sup(x,y,z,c,r,2)+noise(x,y,z,34,0)*9+noise(x,y,z,9,1)*2.5;s=np.maximum(s,-h)
        return s
    def c(x,y,z):
        d=base(x,y,z);e,i=esc(uv(x,y),z,40,30);fr=np.clip((np.cos(np.arctan2(x,-y))-.55)*5,0,1)*np.clip((alt*.86-z)/30,0,1)
        o=col(x.shape,BRN);o=mix(o,fr,barriga);o*=(.72+.5*i)[...,None];o=penugem(o,x,y,z,uv(x,y),z,40,30,e);o=mix(o,(e-.72)*2.6,ESC);o=mix(o,(noise(x,y,z,80,0)-.4)*.7,(44,36,34));o[d<-5]=np.array((.035,.028,.026));return o
    m=max(prof)+16;P('tronco','pano',f,(-m,-m,-4),(m,m,alt+4),1.8,c)
    # por dentro: coluna, costelas e fios
    def endo(x,y,z):
        d=cap(x,y,z,(0,18,10),(0,18,alt-6),11)
        for i in range(int(alt/34)):d=np.minimum(d,sup(x,y,z,(0,18,18+i*34),(21,19,9),3))
        for i in range(5):
            zi=alt*(.34+i*.12);a=np.interp(zi,zs,prof)*.70;q=np.sqrt((x/a)**2+((y)/(a*.8))**2);d=np.minimum(d,np.sqrt(((q-1)*a*.85)**2+(z-zi+np.abs(x)*.16)**2)-4.6)
        return d
    P('tronco','metal',endo,(-m*.8,-m*.8,4),(m*.8,m*.8,alt),2,MET)
    for i in range(9):
        a=rng.uniform(-60,60);fio((a,-rng.uniform(20,70),alt*rng.uniform(.5,.75)),(a+rng.uniform(-50,50),-rng.uniform(40,105),alt*rng.uniform(.12,.4)),rng.uniform(20,70),rng.uniform(2.2,4.4),'tronco',CORES[i%6])
def pena(j,o,d,L,W,cor,gr=3.2,lado=(1,0,0)):
    """pena comprida e rasgada; o=origem, d=direção"""
    o=np.array(o,F);d=np.array(d,F);d/=np.linalg.norm(d);l=np.array(lado,F);l=l-d*(l@d);l/=np.linalg.norm(l);n=np.cross(d,l);s=rng.uniform(0,99)
    pts=np.array([o,o+d*L]);lo=pts.min(0)-W-6;hi=pts.max(0)+W+6
    def f(x,y,z):
        X,Y,Z=x-o[0],y-o[1],z-o[2];t=(X*d[0]+Y*d[1]+Z*d[2])/L;p=X*l[0]+Y*l[1]+Z*l[2];q=X*n[0]+Y*n[1]+Z*n[2]+ (t**2)*10
        w=W*np.interp(t,[-.02,.08,.55,.85,1.],[.25,.7,1,.75,.12]);ra=np.maximum(0,np.sin(t*37+np.sign(p)*2+s)-.55)*W*1.3*(t>.3)
        e=np.abs(p)-w+ra*(np.abs(p)>W*.18);return smax(smax(e,np.abs(q)-gr+np.abs(p)/W*1.6,1.5),np.abs(t-.5)*L-L/2,2)
    def c(x,y,z):
        X,Y,Z=x-o[0],y-o[1],z-o[2];t=(X*d[0]+Y*d[1]+Z*d[2])/L;p=X*l[0]+Y*l[1]+Z*l[2];k=col(x.shape,cor);k=mix(k,np.sin(t*24+np.abs(p)*.12)*1.4-.3,tuple(int(v*.52) for v in cor));return mix(k,(2.2-np.abs(p))/1.5,CRE)
    P(j,'fosco',f,lo,hi,1.9,c)
def tom(c):k=rng.uniform(.62,1.08);return tuple(int(v*k) for v in c)
def braco(S,s,Lb,La,sh=True,penas=8,cp=1.,garra=1.):
    j='braco'+S
    def e1(x,y,z):
        d=np.minimum(cap(x,y,z,(0,0,8),(0,0,-Lb),9),cap(x,y,z,(s*13,5,-16),(s*13,5,-Lb+14),4));d=np.minimum(d,cap(x,y,z,(-s*12,-6,-16),(-s*12,-6,-Lb+14),3.4))
        for t in(.2,.5,.8):d=np.minimum(d,sup(x,y,z,(0,0,-Lb*t),(21,16,5),3))
        return np.minimum(d,np.minimum(sup(x,y,z,(0,0,0),(26,26,26),2),sup(x,y,z,(0,0,-Lb),(20,22,18),2.2)))
    P(j,'metal',e1,(-30,-30,-Lb-22),(30,30,30),1.6,MET)
    def casca(a,b,rs,am):
        a=np.array(a,F);b=np.array(b,F)
        def base(x,y,z):return limb(x,y,z,a,b,rs,1.06,2.3,9)
        def f(x,y,z):
            d=base(x,y,z);u,zz=np.broadcast_arrays(np.arctan2(x,-y)*40,z);e,i=esc(u,zz,30,24);d=d-e**2.2*4.2;s_=np.maximum(d,-(d+7));n=noise(x+s*200,y,z,70,2)+.5*noise(x,y,z,17,0);return np.maximum(s_,(n-am)*18)
        def c(x,y,z):
            e,i=esc(np.arctan2(x,-y)*40,z,30,24);o=penugem(col(x.shape,BRN)*(.7+.5*i)[...,None],x,y,z,np.arctan2(x,-y)*40,z,30,24,e);o=mix(o,(e-.72)*2.6,ESC);o[base(x,y,z)<-3.5]=np.array((.03,.026,.025));return o
        return f,c
    if sh:
        f,c=casca((0,0,-Lb*.86),(0,0,36),[33,39,44,47,45,24],.75);P(j,'pano',f,(-62,-62,-Lb),(62,62,50),1.7,c)
    j='antebraco'+S
    def e2(x,y,z):
        d=np.minimum(cap(x,y,z,(9,0,0),(7,0,-La),6.5),cap(x,y,z,(-9,2,0),(-7,2,-La),5.5))
        for t in(.25,.6,.9):d=np.minimum(d,sup(x,y,z,(0,1,-La*t),(19,11,4.5),3))
        return np.minimum(d,sup(x,y,z,(0,0,-La),(15,16,13),2.2))
    P(j,'metal',e2,(-26,-24,-La-16),(26,24,16),1.6,MET)
    f,c=casca((0,0,-La*.55),(0,0,-8),[24,30,33,27],.45);P(j,'pano',f,(-46,-48,-La*.7),(46,48,8),1.6,c)
    for i in range(penas):
        t=i/max(1,penas-1);pena(j,(s*(6+22*(1-t)),16+rng.uniform(-3,8),-La*(.0+.9*t)),(s*(.52-.42*t+rng.uniform(-.05,.05)),.24-.1*t,-1),(120+150*np.sin(np.pi*(.25+.6*t))+rng.uniform(-30,30))*cp,rng.uniform(27,38),tom(BRN),lado=(1,rng.uniform(.1,.5),.3))
    j='mao'+S
    def m(x,y,z):
        d=sup(x,y,z,(0,0,-10),(17,24,16),2.6)
        for k,(yy,xx) in enumerate(((-22,-4*s),(-7,0),(9,2*s),(22,6*s))):
            L=(66,84,80,58)[k]*garra;a=(xx,yy,-18);b=(xx-s*2,yy*1.45-8,-18-L*.45);c_=(xx-s*6,yy*1.6-20,-18-L*.85);d=np.minimum(d,np.minimum(cap(x,y,z,a,b,5.6,4.8),cap(x,y,z,b,c_,4.8,4)));d=np.minimum(d,np.minimum(sup(x,y,z,b,(7,7,7),2),sup(x,y,z,c_,(6,6,6),2)))
        return d
    P(j,'metal',m,(-34,-70,-120*garra),(34,52,10),1.3,MET)
    def g(x,y,z):
        d=1e3
        for k,(yy,xx) in enumerate(((-22,-4*s),(-7,0),(9,2*s),(22,6*s))):
            L=(66,84,80,58)[k]*garra;a=(xx-s*6,yy*1.6-20,-18-L*.85);b=(xx-s*10,yy*1.6-34,-18-L*1.2);c_=(xx-s*8,yy*1.55-36,-18-L*1.62);d=np.minimum(d,np.minimum(cap(x,y,z,a,b,5.2,4),cap(x,y,z,b,c_,4,.6)))
        return d
    P(j,'brilho',g,(-36,-94,-170*garra),(36,20,-50),1.2,(26,22,22))
def perna(S,s,Lc,Ln):
    j='coxa'+S
    def b(x,y,z):return limb(x,y,z,(0,0,-Lc*.95),(0,0,20),[34,52,62,54],1.1,2.3,10)
    def f(x,y,z):
        d=b(x,y,z);u,zz=np.broadcast_arrays(np.arctan2(x,-y)*55,z);e,i=esc(u,zz,34,26);d=d-e**2.2*4.6;s_=np.maximum(d,-(d+8));return np.maximum(s_,(noise(x+s*90,y,z,80,1)+.5*noise(x,y,z,19,2)-.85)*18)
    def c(x,y,z):
        e,i=esc(np.arctan2(x,-y)*55,z,34,26);o=penugem(col(x.shape,BRN)*(.68+.5*i)[...,None],x,y,z,np.arctan2(x,-y)*55,z,34,26,e);o=mix(o,(e-.72)*2.6,ESC);o[b(x,y,z)<-4]=np.array((.03,.026,.025));return o
    P(j,'pano',f,(-74,-80,-Lc),(74,80,34),1.8,c)
    P(j,'metal',lambda x,y,z:np.minimum(cap(x,y,z,(0,0,0),(0,0,-Lc),11),sup(x,y,z,(0,0,-Lc),(21,20,18),2.2)),(-24,-24,-Lc-20),(24,24,14),1.8,MET)
    j='canela'+S
    def t(x,y,z):
        d=np.minimum(cap(x,y,z,(10,0,0),(8,0,-Ln),7),cap(x,y,z,(-10,4,0),(-8,4,-Ln),6));d=np.minimum(d,cap(x,y,z,(0,-13,-10),(0,-9,-Ln+16),4))
        for k in(.3,.62):d=np.minimum(d,sup(x,y,z,(0,0,-Ln*k),(20,15,5),3))
        return np.minimum(d,sup(x,y,z,(0,0,-Ln),(18,17,14),2.2))
    P(j,'metal',t,(-26,-26,-Ln-18),(26,24,14),1.7,MET)
    j='pe'+S;D=((-34,-66),(0,-84),(34,-66),(0,58))
    def p(x,y,z):
        d=sup(x,y,z,(0,0,-6),(24,28,15),2.4)
        for a,b in D:d=np.minimum(d,np.minimum(cap(x,y,z,(a*.3,b*.2,-4),(a*.8,b*.62,2),12,10),cap(x,y,z,(a*.8,b*.62,2),(a*1.15,b,-10),10,8)))
        return d
    P(j,'plastico',p,(-56,-102,-24),(56,76,22),1.6,lambda x,y,z:mix(col(x.shape,(120,96,54)),noise(x,y,z,30,1)*.8,(50,40,34)))
    def g(x,y,z):
        d=1e3
        for a,b in D:sg=np.sign(b);d=np.minimum(d,np.minimum(cap(x,y,z,(a*1.15,b,-8),(a*1.3,b+sg*26,-4),7.4,5.4),cap(x,y,z,(a*1.3,b+sg*26,-4),(a*1.36,b+sg*46,-20),5.4,.8)))
        return d
    P(j,'brilho',g,(-60,-140,-26),(60,112,8),1.3,(26,22,22))
# ------------------------------------------------ cabeça
def disco(x,z,cx,cz):return np.sqrt((x-cx)**2+((z-cz)*.94)**2),np.arctan2(z-cz,x-cx)
def endocranio(dentes=True):
    def f(x,y,z):
        d=sup(x,y,z,(0,14,8),(74,64,70),2.6);d=smax(d,-sup(x,y,z,(0,-70,-52),(52,60,40),3),4)
        for s in(-1,1):
            r,_=disco(x,z,s*46,10);d=smax(d,-sup(x,y,z,(s*46,-52,10),(35,44,35),2),3);d=np.minimum(d,np.sqrt((r-36)**2+(y+58)**2)-5.4);d=np.minimum(d,cap(x,y,z,(s*62,8,-20),(s*56,-24,-66),6));d=np.minimum(d,cap(x,y,z,(s*20,-40,50),(s*30,-64,38),4))
        d=np.minimum(d,cap(x,y,z,(-46,-66,-32),(46,-66,-32),6));return d
    P('cabeca','metal',f,(-86,-84,-84),(86,84,86),1.7,lambda x,y,z:mix(col(x.shape,MET),noise(x,y,z,40,2)*.8,FER))
def dentes(j,z0,n,y0,larg,h,sobe,torto=.12,cor=(196,182,146),prof=34):
    """dentes grandes, de gente"""
    T=[]
    for i in range(n):
        a=(i-(n-1)/2)/((n-1)/2);T.append((a*larg,y0+prof*a*a,z0+rng.uniform(-2,2),larg/n*.92*(1-.25*abs(a)),h*(1-.22*abs(a))*rng.uniform(.85,1.12),rng.normal(0,torto)))
    def f(x,y,z):
        d=1e3
        for a,b,c,w,hh,t in T:X=x-a+(z-c)*t;d=np.minimum(d,smax(sup(X,y,z,(0,b,c+(hh if sobe else -hh)*.45),(w,6.5,hh),3.4),0*x-50,1))
        return d
    lo=min(z0,z0+(h*1.6 if sobe else -h*1.6))-4;hi=max(z0,z0+(h*1.6 if sobe else -h*1.6))+4
    P(j,'dente',f,(-larg-12,y0-12,lo),(larg+12,y0+prof+14,hi),1,lambda x,y,z:mix(mix(col(x.shape,cor),(( z-z0) if not sobe else (z0-z))/h*1.4+.9,(96,58,34)),noise(x,y,z,12,0)*.6-.2,(84,64,40)))
def mandibula(cor=(110,86,52),larg=50):
    def f(x,y,z):
        o=sup(x,y,z,(0,-40,-10),(larg,56,22),2.7);i=sup(x,y,z,(0,-38,-2),(larg-7,48,21),2.7);return smax(smax(o,-i,2),z-np.interp(y,[-100,-60,10],[-6,-3,6]).astype(F),2)
    P('boca','plastico',f,(-larg-4,-100,-36),(larg+4,20,10),1.3,lambda x,y,z:mix(col(x.shape,cor),noise(x,y,z,30,1)*.9,(48,36,30)))
    P('boca','preto',lambda x,y,z:sup(x,y,z,(0,-34,-12),(larg-8,46,8),2.6),(-larg,-84,-22),(larg,16,0),2,(6,4,4))
    P('boca','metal',lambda x,y,z:np.minimum(cap(x,y,z,(larg-6,6,4),(larg+6,26,30),6),cap(x,y,z,(-larg+6,6,4),(-larg-6,26,30),6)),(-larg-16,-4,-6),(larg+16,36,40),1.6,MET)
ROSTO={} # juntas do rosto, em coordenadas da cabeça (as versões que têm sobrancelha usam a mesma posição)
def palpebras_coruja(S,p,r,mt,cor):
    ROSTO['palp'+S]=ROSTO['palp2'+S]=p;f,c=casca(p,r+3.6,1.3,35,1,cor,(20,15,14));m=r+8
    P('palp'+S,mt,f,(p[0]-m,p[1]-m,p[2]-m),(p[0]+m,p[1]+m,p[2]+m),.9,c);f,c=casca(p,r+1.4,.8,44,-1,cor,(20,15,14));P('palp2'+S,mt,f,(p[0]-m,p[1]-m,p[2]-m),(p[0]+m,p[1]+m,p[2]+m),.9,c)
def olho(j,p,r,cor):PARTS.append((WHO,j,'olho',np.array(p,F),r,np.array(cor,F)/255))
def carcaca(rasgo,am,cor=BRN,disc=CRE,orelhas=(1,1),bico=True,olhos_r=33):
    """cabeça de coruja oca, com discos de penas em volta dos olhos"""
    def base(x,y,z):
        d=sup(x,y,z,(0,12,4),(126,98,106),2.35);return smin(d,sup(x,y,z,(0,-46,-30),(78,50,56),2.3),24)
    def f(x,y,z):
        d=base(x,y,z)
        for s in(-1,1):
            r,a=disco(x,z,s*52,10);fr=y<-20
            d=np.where(fr,d+9*np.exp(-((r-24)/34)**2)-6.5*np.exp(-((r-64)/6.5)**2)-np.clip((62-r)/20,0,1)*np.clip((r-34)/6,0,1)*np.cos(a*30)*1.7,d)
        u,zz=np.broadcast_arrays(np.arctan2(x,-y)*112,z);e,i=esc(u,zz,30,24);r1=np.minimum(disco(x,z,-52,10)[0],disco(x,z,52,10)[0]);d=d-np.where((y>-30)|(r1>74),e**2.2*4.2,0)
        s_=np.maximum(d,-(d+10))
        for s in(-1,1):s_=smax(s_,-sup(x,y,z,(s*50,-86,10),(olhos_r+3,60,olhos_r+3),2),2)
        s_=smax(s_,-sup(x,y,z,(0,-90,-62),(56,70,25),2.6),3)
        n=noise(x,y,z,90,0)+.45*noise(x,y,z,20,1);s_=np.maximum(s_,(n-am)*20)
        for c,r in rasgo:s_=np.maximum(s_,-(sup(x,y,z,c,r,2)+noise(x,y,z,30,2)*10+noise(x,y,z,8,0)*2.5))
        return s_
    def c(x,y,z):
        e,i=esc(np.arctan2(x,-y)*112,z,30,24);o=penugem(col(x.shape,cor)*(.7+.5*i)[...,None],x,y,z,np.arctan2(x,-y)*112,z,30,24,e);o=mix(o,(e-.72)*2.4,ESC)
        for s in(-1,1):
            r,a=disco(x,z,s*52,10);m=np.where(y<-18,np.clip((70-r)/5,0,1),0);t=col(x.shape,disc);t=mix(t,np.cos(a*30)*.5+.1,tuple(int(v*.55) for v in disc));t=mix(t,1-(r-olhos_r)/13,(26,20,20));t=mix(t,1-np.abs(r-66)/5,(40,30,28));o=o*(1-m[...,None])+t*m[...,None]
        o=mix(o,noise(x,y,z,60,1)*.8-.25,(40,32,30));o[base(x,y,z)<-5.5]=np.array((.03,.025,.024));return o
    P('cabeca','pano',f,(-138,-116,-112),(138,122,122),1.6,c)
    # sobrancelhas em V e tufos, parecendo chifres
    for s,on in zip((-1,1),orelhas):
        if not on:continue
        js='sobr'+('E' if s<0 else 'D');ROSTO[js]=(s*36,-96,46)
        L=[(s*8,-103,30),(s*40,-99,54),(s*78,-74,82)];R_=[6,10,8]
        def tu(x,y,z):
            d=1e3
            for a,b,ra,rb in zip(L[:-1],L[1:],R_[:-1],R_[1:]):d=smin(d,cap(x,y,z,a,b,ra,rb,.7),6)
            return d+noise(x,y,z,14,1)*2
        A=np.array(L);P(js,'pano',tu,A.min(0)-18,A.max(0)+18,1.4,lambda x,y,z:mix(col(x.shape,ESC),noise(x,y,z,16,1)*.6,cor))
        for k_ in range(9):
            t=k_/8;o=(s*(14+74*t),-101+38*t**2,34+50*t);pena(js,o,(s*(.95-.45*t),.10+.35*t,.42+.85*t),(58+128*t**1.4)*rng.uniform(.88,1.1),10+7*t,tom(cor),2.6,lado=(-.6,-.35,.8))
    if bico:
        B=curva([(0,-88,14),(0,-112,2),(0,-131,-18),(0,-136,-42),(0,-124,-68)],16);R_=np.interp(np.linspace(0,1,16),[0,.3,.6,.85,1],[11,16.5,14.5,7,1.2])
        def bi(x,y,z):
            d=fita(x*1.1,y,z,B,R_,5)-1.6*np.exp(-(x/3.)**2)*(y<-100)
            for s in(-1,1):d=smax(d,-sup(x,y,z,(s*11,-113,3),(4,7,3.6),2),1.6)
            return d
        P('cabeca','brilho',bi,(-24,-156,-74),(24,-68,34),1.,lambda x,y,z:mix(mix(col(x.shape,(142,104,44)),(-z-26+noise(x,y,z,18,1)*5)/22,(48,34,26)),noise(x,y,z,24,0)*.7-.35,(74,52,30)))
def gorro(j='cabeca',cor=(56,64,122),dob=1):
    L=[(4,14,78),(14,18,128),(46*dob,24,176),(98*dob,18,196),(140*dob,4,168),(154*dob,-8,118)];R_=[97,74,50,30,18,9]
    def b(x,y,z):
        d=1e3
        for a,c,ra,rb in zip(L[:-1],L[1:],R_[:-1],R_[1:]):d=smin(d,cap(x,y,z,a,c,ra,rb),12)
        return smax(d+np.sin(z*.13+x*.09)*2.2+noise(x,y,z,26,1)*1.6,70+x*.10-z,5)
    f=lambda x,y,z:np.maximum(b(x,y,z),(noise(x,y,z,44,2)+.4*noise(x,y,z,12,0)-1.35)*16)
    def c(x,y,z):
        o=col(x.shape,cor);q=np.sin(z*.115+x*.05);o=mix(o,q*3,tuple(int(v*.62) for v in cor))
        return mix(o,noise(x,y,z,50,0)*.8-.2,(34,30,36))
    P(j,'pano',f,(min(-110,dob*180),-100,60),(max(110,dob*180),130,240),1.8,c)
    P(j,'pelo',lambda x,y,z:np.sqrt((np.sqrt((x/1.12)**2+((y-12))**2)-96)**2+(z-76-x*.1)**2)-14+noise(x,y,z,26,1)*2.4+noise(x,y,z,9,2)*.3,(-130,-104,46),(130,130,106),1.8,lambda x,y,z:mix(col(x.shape,(186,176,162)),noise(x,y,z,24,0)*.8,(98,84,76)))
    P(j,'brilho',lambda x,y,z:plate(x,y,z,[(154*dob+q*np.sin(k*np.pi/5),104+q*np.cos(k*np.pi/5)) for k in range(10) for q in[(30 if k%2==0 else 13)]],-12,6,5,.4),(154*dob-34,-28,66),(154*dob+34,6,140),1.2,(168,126,48))
def pescoco_reto(h):
    def f(x,y,z):
        d=1e3
        for i in range(int(h/22)+1):d=np.minimum(d,sup(x,y,z,(0,10,i*22),(25,24,8),3))
        return np.minimum(d,np.minimum(cap(x,y,z,(0,10,-20),(0,10,h),12),np.minimum(cap(x,y,z,(28,-6,-16),(24,-2,h),4),cap(x,y,z,(-28,-6,-16),(-24,-2,h),4))))
    P('pescoco','metal',f,(-38,-30,-24),(38,40,h+10),1.8,MET)
# ------------------------------------------------ montagem
ESCALA=1.13;CABECA=1.24
#            quadril  altura  pescoço->cabeça    ombro    braço   antebraço  coxa   canela
MEDIDAS=dict(A=(298,430,(0,4,132),122,190,200,150,150),B=(318,520,(0,4,174),104,230,250,150,170),C=(328,440,(0,-220,310),118,250,280,160,170))
def salvar(v):
    """posição de cada junta com o boneco em pé, e as peças já no tamanho final"""
    hz,alt,cab,om,Lb,La,Lc,Ln=MEDIDAS[v];J=dict(quadril=(0,0,hz),tronco=(0,0,hz),pescoco=(0,8,hz+alt-14));J['cabeca']=tuple(a+b for a,b in zip(J['pescoco'],cab));h=J['cabeca']
    J['boca']=(h[0],h[1]-2*CABECA,h[2]-62*CABECA)
    for S,s in(('E',-1),('D',1)):
        J['braco'+S]=(s*om,0,hz+alt-88);J['antebraco'+S]=(s*om,0,hz+alt-88-Lb);J['mao'+S]=(s*om,0,hz+alt-88-Lb-La)
        J['coxa'+S]=(s*64,0,hz+26);J['canela'+S]=(s*64,0,hz+26-Lc);J['pe'+S]=(s*64,0,hz+26-Lc-Ln)
    P_=[];n=0
    for w,j,mt,a,b,c in PARTS:
        if w!=v:continue
        if mt=='olho':
            nome='olho'+('ED'[n] if n<2 else str(n-1));n+=1;J[nome]=tuple(h[i]+a[i]*CABECA for i in range(3));P_.append((nome,'olho',None,b*CABECA*ESCALA,c));continue
        if j in ROSTO:J[j]=tuple(h[i]+ROSTO[j][i]*CABECA for i in range(3));a=(a-np.array(ROSTO[j],F))*CABECA
        P_.append((j,mt,a*ESCALA*(CABECA if j in('cabeca','boca') else 1),b,c))
    os.makedirs('saida',exist_ok=True);pickle.dump(dict(partes=P_,juntas={k:tuple(float(q)*ESCALA for q in p) for k,p in J.items()}),open(f'saida/coruja_{v.lower()}.pkl','wb'))
if __name__=='__main__':
    os.chdir(os.path.dirname(os.path.abspath(__file__)));t0=time.time()
    # ===== A: "A que conta histórias" — a clássica destruída, com gorro de dormir
    WHO='A';tronco([96,134,152,150,134,112,72],430,[((18,-120,170),(74,60,84)),((-96,-40,330),(40,60,46))],1.25)
    pescoco_reto(66);endocranio();carcaca([((78,-84,26),(60,70,58)),((-60,-60,-84),(34,60,30))],1.35,orelhas=(1,1));gorro(dob=-1)
    dentes('cabeca',-36,9,-72,44,17,False);mandibula();dentes('boca',2,8,-88,38,15,True)
    olho('cabeca',(-50,-60,10),32,(196,120,18));olho('cabeca',(46,-52,10),27,(92,84,70))
    palpebras_coruja('E',(-50,-60,10),32,'palpebra',(74,52,40));palpebras_coruja('D',(46,-52,10),27,'metal',MET)
    for i in range(6):fio((rng.uniform(50,90),-70,rng.uniform(0,60)),(rng.uniform(40,110),-rng.uniform(60,90),-rng.uniform(60,150)),rng.uniform(6,30),rng.uniform(1.8,3.4),'cabeca',CORES[i])
    braco('E',-1,190,200,True,9);braco('D',1,190,200,False,3,.6);perna('E',-1,150,150);perna('D',1,150,150)
    if sys.argv[1:]==['a']:salvar('A');sys.exit() # só a do jogo
    # ===== B: "Cabeça virada" — sem rosto, cabeça de cabeça para baixo
    WHO='B';tronco([80,112,122,116,112,104,66],520,[((0,-104,350),(40,60,120)),((60,-90,140),(44,60,60))],1.05,(120,108,92))
    pescoco_reto(90);endocranio();carcaca([((0,-108,-6),(104,64,84))],1.2,(104,88,76),orelhas=(0,0),bico=False)
    dentes('cabeca',-34,11,-76,54,24,False,.08);mandibula((60,50,46),54);dentes('boca',2,11,-90,46,22,True,.08)
    olho('cabeca',(-46,-60,10),33,(206,206,190));olho('cabeca',(46,-60,10),33,(206,206,190))
    for i in range(10):a=i/10*TAU;fio((82*np.cos(a),-70,78*np.sin(a)),(rng.uniform(70,120)*np.cos(a),-rng.uniform(84,112),78*np.sin(a)+rng.uniform(26,80)),rng.uniform(-18,4),rng.uniform(1.8,3.4),'cabeca',CORES[i%6])
    braco('E',-1,230,250,True,11,1.25,1.15);braco('D',1,230,250,True,11,1.25,1.15);perna('E',-1,150,170);perna('D',1,150,170)
    # ===== C: "O ninho" — pescoço comprido, bico partido, olhos demais
    WHO='C';tronco([86,118,136,140,130,110,64],440,[((-20,-116,250),(70,60,96)),((80,-60,90),(50,60,50)),((-70,60,330),(50,60,60))],.95,(104,90,78))
    endocranio();carcaca([((-94,-50,64),(46,60,46))],1.3,(96,78,64),(170,142,106),orelhas=(1,1),bico=False,olhos_r=30)
    # bico de cima com gancho, mandíbula aberta ao meio para os lados
    def petala(B,R_,lg,j='cabeca'):
        A=np.array(B,F);lat=np.cross(A[-1]-A[0],A[1]-A[0]);lat/=np.linalg.norm(lat)
        def f(x,y,z):
            q=((x-A[0][0])*lat[0]+(y-A[0][1])*lat[1]+(z-A[0][2])*lat[2])*(1-1/lg);X,Y,Z=x-lat[0]*q,y-lat[1]*q,z-lat[2]*q;d=1e3
            for a,b,ra,rb in zip(A[:-1],A[1:],R_[:-1],R_[1:]):d=smin(d,cap(X,Y,Z,a,b,ra,rb),5)
            return d+np.clip(noise(x,y,z,16,1)-.6,0,1)*2.5
        e=max(R_)*lg+6;P(j,'plastico',f,A.min(0)-e,A.max(0)+e,1.2,lambda x,y,z:mix(col(x.shape,(132,98,48)),noise(x,y,z,26,0)*.9+.15,(40,30,26)))
    petala([(0,-88,2),(0,-118,-4),(0,-142,-22),(0,-148,-50),(0,-138,-76)],[8,11,10,6,1],1.8)
    for sx in(-1,1):
        petala([(sx*30,-66,-74),(sx*52,-98,-94),(sx*66,-132,-100),(sx*58,-164,-88)],[9,10,7,1],1.8)
        G=[(sx*(34+15*np.sin(k/6*2.2)),-74-k*11.5,-72-6*np.sin(k/6*3)) for k in range(7)]
        def dq(x,y,z,G=G,sx=sx):
            d=1e3
            for k,(a,b,c_) in enumerate(G):d=np.minimum(d,cap(x,y,z,(a,b,c_-4),(a-sx*8,b,c_+20-k*1.6),5.4,2.6))
            return d
        P('cabeca','dente',dq,(min(sx*16,sx*60),-152,-90),(max(sx*16,sx*60),-62,-40),1,lambda x,y,z:mix(col(x.shape,(196,176,134)),noise(x,y,z,10,0)*.8,(90,50,34)))
    P('cabeca','preto',lambda x,y,z:sup(x,y,z,(0,-52,-52),(50,46,34),2.6),(-54,-102,-90),(54,-2,-14),2,(5,3,3))
    dentes('cabeca',-34,9,-84,42,24,False,.1)
    olho('cabeca',(-50,-64,10),30,(214,40,14));olho('cabeca',(50,-64,10),30,(214,40,14))
    for p_,r in(((-24,-88,52),9),((26,-88,56),11),((-88,-62,54),12),((90,-60,50),9),((0,-98,28),8),((-100,-46,8),8),((104,-42,14),10)):olho('cabeca',p_,r,(214,40,14));P('cabeca','preto',lambda x,y,z:np.sqrt((x-p_[0])**2+(z-p_[2])**2+((y-p_[1]-3)*1.5)**2)-r-3.5,(p_[0]-r-5,p_[1]-r,p_[2]-r-5),(p_[0]+r+5,p_[1]+r+6,p_[2]+r+5),1,(16,10,10))
    N=np.array([(0,16,-16),(0,60,90),(8,58,200),(2,-10,292),(-6,-110,318),(0,-196,280)],F);from scipy.interpolate import CubicSpline;Q=CubicSpline(range(6),N)(np.linspace(0,5,23)).astype(F)
    def pe_(x,y,z):
        d=1e3
        for a,b in zip(Q[:-1],Q[1:]):d=np.minimum(d,cap(x,y,z,a,b,10))
        for i,a in enumerate(Q):d=np.minimum(d,sup(x,y,z,a,(23,16,14),2.6));
        return d
    P('pescoco','metal',pe_,Q.min(0)-28,Q.max(0)+28,1.8,lambda x,y,z:mix(col(x.shape,MET),noise(x,y,z,40,2)*.8,FER))
    for i in range(7):a=rng.integers(0,8);b=rng.integers(13,22);o=rng.uniform(-26,26,3);fio(Q[a]+o,Q[b]+o*.8,rng.uniform(20,80),rng.uniform(2.4,4.6),'pescoco',CORES[i%6],14)
    braco('E',-1,250,280,True,8,1.1,1.35);braco('D',1,250,280,False,6,1.1,1.35);perna('E',-1,160,170);perna('D',1,160,170)
    for v in 'ABC':salvar(v)
    print(len(PARTS),'peças',round(time.time()-t0),'s')
